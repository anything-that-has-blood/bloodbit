# Voxels and destruction (package `voxel`)

The package is optional: a game that does not name `voxel` in its `package.blood` has none of its code.

## A world that breaks

```blood
fn start(mut app: bloodbit.App) -> Yard {
    let land = voxel.Grid.new(voxel.spot(288, 96, 288))                                  // counted in voxels, y is up
    let brick = land.paint(voxel.Paint { colour: geo.hex(0xb5563c) })               // a number from 1 to 255; 0 is air
    let _ = land.fill(voxel.spot(20, 0, 20), voxel.spot(80, 40, 23), brick)              // a box, both corners included
    Yard { world: voxel.World.new(mut app.scene, move land, 0.1) }                       // a voxel is 0.1 m
}

fn turn(mut game: Yard, mut app: bloodbit.App) {
    if app.input.clicked(.Left) { if game.world.cast(app.scene, app.ray()) is .Some(met) {
        let _ = game.world.hit(mut app.scene, met.struck.at, 0.6, 5.0)                      // a hole of 0.6 m, and a push for what comes loose
    } }
    game.world.fall(mut app.scene, app.seconds)
    game.world.plan(app.scene, app.scene.position(app.scene.eye))
}

// The meshes come from all threads, in the same frame as the change.
fn shapes(game: Yard) -> u64 { game.world.shapes() }
fn shape(game: Yard, number: u64) -> stage.Mesh { game.world.shape(number) }
fn shaped(mut game: Yard, mut app: bloodbit.App, move meshes: Vec<stage.Mesh>) { game.world.shaped(mut app.scene, move meshes) }
```

`examples/breach` is the whole game. `world.show(mut app.scene, eye)` does the work of `plan` and the three functions on one thread.

- `world.wear(material)` gives all voxels a look of your own, for example from `scene.shader(..)`: the colour of a voxel is in `CUSTOM0.rgb`, and `UV` and `UV2` have roughness, metalness, glow and shade.
  Call it before the first mesh. End its `vertex()` with the lines of `voxel.TIGHT`, or tiny dots of light shine through where a large face meets small ones. `examples/tarn` draws tiles with it.
- What touches the floor of the ground grid (`y` = 0) stands. After a hit, what has no way to the floor falls as a part of its own.
- `world.parts` are the loose parts. `hit_part` breaks one, `drop` adds one from a grid, `remove` takes one away.
- `world.space` has the bodies of the parts and of the ground. Put your own crates into it: `fall` moves them too. For a player call
  `world.tread(app.scene, walker.at, 2.0)`, then `walk.step(mut app, world.space, mut walker)`: it climbs, falls into holes and stops at walls.
- `heavy` (kilograms of a cubic metre), `space.gravity`, `brittle` (the speed in m/s from which a part cracks), `dust` (parts with fewer voxels vanish), `most_parts` and `most_meshes` are yours to set.
- `voxel.Model` is a grid in the scene without falling parts: `Model.new`, `model.show(mut app.scene, eye, most)`, `model.cast`.
- `Grid`: `get`, `set`, `fill`, `fill_ball`, `cut`, `cut_ball`, `put` (one grid into another), `cast`, `break_off`, `split`, `save`, `Grid.load`, `hash`.
  A grid is plain data. The same calls give the same hash on all systems.

## Shapes smaller than a voxel

```blood
let steps = land.paint(voxel.Paint { colour, form: voxel.Form.steps() })           // they go up to -z; `.turned(1)` a quarter round, `.upside_down()` below a ceiling
let fence = land.paint(voxel.Paint { colour, form: voxel.Form.fence() })           // a post, and rails to each side where something stands
let bench = land.paint(voxel.Paint { colour, form: voxel.Form.box(voxel.spot(0, 3, 2), voxel.spot(7, 4, 5)).with(legs) })
```

- A form has 8 x 8 x 8 parts and belongs to a paint: steps that go up in four directions are four paints. Ready are `slab`, `steps`, `fence`, `pane` (a thin wall that joins its neighbours) and `door`;
  `box`, `with` and `without` make all others, and `joins = true` takes away the arms to sides where nothing stands.
- Lines, walkers and falling things meet the form and not the whole voxel. A walker climbs steps that are as high as its `step`: half a voxel with `steps()`, less with `steps(4)`.
- A door opens when the game writes another paint there: `Form.door()` is shut, `Form.door().turned(1)` open.
- `tools/bit breach.cases open` shows them ([cases.blood](../examples/breach/cases.blood)).

## Pictures, tops, glass and water

```blood
let turf = land.paint(voxel.Paint { picture: voxel.Faces { side: 2, top: 1, bottom: 3 } })                  // the numbers of pictures, from 1
let sand = land.paint(voxel.Paint { colour: geo.hex(0x9a8f7c), top: .Some(geo.hex(0xe8d3a2)) })             // another colour above
let glass = land.paint(voxel.Paint { colour: geo.hex(0xd8f0f4), roughness: 0.05, clear: 0.75 })             // three quarters of the light go through
let water = land.paint(voxel.Paint { colour: geo.hex(0x2f7f9f), clear: 0.55, soft: true })                  // one walks, falls and shoots through it
world.pictures(mut app.scene, [app.pixels("turf.png") ?? return, app.pixels("bank.png") ?? return, app.pixels("loam.png") ?? return])   // in `start`
```

- A picture covers one side of a voxel and gets the colour of its paint, so white shows it as it is. All pictures have one size. Those up to 64 pixels wide keep sharp pixels near by.
- Clear voxels have a mesh of their own in each chunk and throw no shadow. Faces between two voxels of the same clear paint are left out, so a lake has only a surface.
- `soft` voxels stop nothing and hold nothing up. Water does not flow by itself.
- `world.wear(material, clear)` takes a second material for the clear ones, where `COLOR.a` says how solid a voxel is. With pictures in a look of your own, see `Model.pictures`.
- `tools/bit breach.cases level looks` shows them. In `tarn` the mod [Workshop](../examples/tarn/mods/workshop/add/blocks.toml) adds glass, steps and fences.

## What breaks under its load

```blood
let wood = land.paint(voxel.Paint { colour: geo.hex(0xb98552), strong: 5.0 })   // a beam of it, a metre high, reaches out 5 metres
world.strain(app.scene, built, 1.0)                                          // after the player built something; `hit` does it alone
```

- Each step breaks at most one crack at the place with the most load, and looks again, so a bridge falls in a row of cracks. Then the pieces are loose parts as ever.
- A beam four times as high reaches out twice as far, and one with a support at both ends twice as far as one with a support at one end. Thin legs below a heavy tower are crushed.
- Rock with `strong` 0 never breaks, and it holds all that touches it. Give `strong` only to what is built: the search goes through all breakable voxels that hang together, at most 20,000 lumps of about 40 cm.
- It is a rule for a game and no statics: each lump gives its whole weight to one neighbour, all voxels weigh the same, and loose parts do not break under what lies on them.
- `tools/bit breach.cases level strain` is a bridge to shoot at.

## Light that walls stop

```blood
let lamp = land.paint(voxel.Paint { colour: geo.hex(0xffc27a), glow: 3.0, lamp: 14 })   // it lights 14 voxels far, in its colour
world.light_up()                                                                      // in `start`
if world.bright(app.scene, walker.at).sky < 0.15 { }                                  // deep in a cave; `.lamp` is the light of lamps there
```

- The sky shines down into each column, and from there and from lamps the light goes from voxel to voxel, one of 15 steps darker each time. So it goes round corners, and not through rock. A change of the voxels changes the light in the same turn.
- It is made for blocks of about a metre, because 15 voxels are the farthest. Caves get no light from the sky of the scene, and `Paint.lamp` needs no lamps of the scene. The sun has its shadow as before.
- Glass and forms let the light through, and each voxel of water takes one step more.
- Things that are no voxels know nothing of it: tint them by `world.bright`, as `tarn` does in `shade`. A loose part keeps the light of the place that it came from.
- A look of your own gets the lamps in `COLOR.rgb`, and the part of the sky is in the shade that goes to `AO`. `tools/bit breach.cases level light` shows three rooms.

## A land that is made while the player walks

`examples/tarn` is a game of blocks, a metre each. Its grid has 4096 x 96 x 4096 voxels and is empty at the start: a chunk of air costs almost nothing. `raise` in
`land.blood` fills 32 x 32 columns when they come near, and `cut` empties those that are far. What the player changed is kept beside it and comes back.
`world.hit(mut app.scene, middle, 0.45, 0.0)` takes out exactly one block of a metre, and what hung on it falls.

**Without an end**: a grid has at most 4096 voxels on a side, but it can be a window that goes with the player.

```blood
if world.follow(mut app.scene, walker.at) { fill_new_columns(mut world) }   // each turn
let far = struck.spot.add(world.first)                                       // the voxel of the endless land, for rules and saves
```

`follow` moves the grid on by whole chunks when the player leaves its middle half. All that stays keeps its place, mesh, light and body. What leaves is gone, so keep the changes of
the player by `world.first`, as `tarn` keeps them by region. What enters is air. `world.slide` does the same by a number of chunks that you choose. `tools/bit breach.cases level endless` flies over such a land.

## Files of MagicaVoxel and meshes

```blood
if app.bytes("town.vox") is .Some(bytes) {                                      // in `start`: there at once
    try { land.put(voxel.Vox.read("town.vox", bytes)?.whole()?.grid, voxel.spot(10, 8, 10)) } catch { trouble => app.scene.trouble("$trouble") }
}
let .Some(ring) = voxel.Grid.of_mesh(bloodbit.torus(0.75, 0.22), 0.1, voxel.Paint { colour: geo.hex(0xd8d2c4) }) else { return }
land.put(ring.grid, voxel.spot(188, 25, 176).add(ring.corner))
```

- `Vox.read(file, bytes)` gives `models` (each a `Grid`) and `stands` (name, model, place and turn in the scene). `vox.piece(i)` is one part, turned as in the
  scene; `vox.whole()` is the scene in one grid. The up of the file (`z`) is `y` here, and its front looks to `+z`.
- It knows models, scenes with groups, turns and hidden parts, colours, and the materials metal, emission and glass.
  Of an animation it takes the first picture.
- A broken file fails with `voxel.Broken`: `town.vox: a voxel lies outside its model`. The tests read 10,000 broken files.
- `Grid.of_mesh(mesh, metres, paint, hollow, picture)` fills a closed mesh, or makes only its shell. The colours of the corners and the pixels of the picture go over the paint.
- `Grid.of_model(bytes, metres)` makes one grid of a whole `.model`, as it stands without a clip: `voxel.Grid.of_model(app.bytes("assets/knight.model") ?? return, 0.04)`. A voxel gets the mean of the pixels that it covers.
  A picture with more colours than a grid has paints gets coarser steps of colour. `tools/bit breach.cases level casts` shows models beside their voxels.

## How it works

- A grid has chunks of 32 x 32 x 32 voxels, one byte each. A chunk with only one paint has no bytes.
- `weave.blood` joins equal faces to large rectangles, with a soft shade in the corners. Chunks with many triangles have two coarser levels.
  Only changed chunks get a new mesh, the nearest ones first.
- `loose.blood` finds what came loose. It looks at upright runs of voxels, the lowest first, so it can stop early when a piece still stands.
- Weight comes from the bodies of [`bump`](bump.md). A part is a group of at most ten boxes with coarser cells for a rough shape (`boxes.blood`), and the ground gets
  exact boxes for each chunk, but only near something that moves. They are made on one thread: the step that needs them would have to wait for the others anyway, and a place with 1 to 8 chunks takes 0.4 ms (it was 1.1 ms) on an Intel Xeon with 2.3 GHz that was busy with six programs for each thread. A hit faster than `brittle` cracks a part in two.

## Limits

- A loose part with more than ten boxes, and all weight, count a form as a full voxel. Far away a chunk keeps the triangles of its forms, so many thousand fences in one view cost more than walls.
- A part holds as long as one voxel joins it to the floor: there is no strain in the voxels. Rough parts can lie a voxel or two in each other.
- Clear faces are sorted by chunk and not one by one: of two panes in one chunk, the far one can be drawn over the near one. Clear voxels do not bend light.
- A side of a grid has at most 4096 voxels, a grid at most 255 paints.
- In a browser there is one thread, so a `World` makes at most 16 meshes in a frame there. The rest follows in the next frames.

## What it costs

Measured on a Ryzen 7 5700X (16 threads) and an RTX 3070 while other programs kept all threads busy: `blood build valley.measure.main --release -o dist/measure`.

The first number comes from a quieter run, the second from one with three programs on each thread.

| Work | Mean | Best |
| --- | --- | --- |
| Mesh of a chunk, with its coarse levels | 0.4 to 0.9 ms | 0.06 ms |
| A hit of 12 voxels across in a land of 512 x 128 x 512, with the search for loose parts | 0.1 to 0.3 ms | 0.04 ms |
| Light after a lamp was put down in that land, on an Intel Xeon with 2.3 GHz and four times as many programs as threads | 0.5 ms | 0.14 ms |
| Light after a hit of 12 voxels across, on the same busy Xeon | 2.2 ms | 0.5 ms |
| Light of the whole land, 32 MB, on the same busy Xeon | 1,100 ms | |
| A look for what carries too much, in a breakable house of 20 x 10 x 20 m in voxels of 10 cm, on the same busy Xeon | 3.9 ms, at worst 14 ms | |
| That land slides on by a chunk, without the filling, on the same busy Xeon | 0.07 ms | 0.04 ms |
| Its new meshes (at most 9 chunks), on one thread | 1.7 to 3.4 ms | 0.4 ms |
| A step of 200 loose parts that all roll on hills (up to 1,200 contacts), on one thread | 4.6 to 12 ms | 0.4 ms |
| A line across the whole land | 0.006 to 0.03 ms | |
| Save of the land, 17 million voxels in 17 MB | 31 to 62 ms | 30 ms |
| Load of the land | 20 to 48 ms | 18 ms |

The first step of so many parts can take 50 ms, because the ground below them gets its bodies. Parts that lie still cost nothing.

`examples/valley` draws its 512 x 128 x 512 voxels with 103 to 206 frames a second at 1280 x 720, with 1.1 million triangles in 890 draws. The card needs
0.7 ms for that. `examples/breach` has 215 to 269 frames a second. During 700 shots in 23 seconds it kept at least 68, and its memory stayed at 487 MB.
