# Large lands (package `land`)

The package is optional: a game that does not name `land` in its `package.blood` has none of its code. `examples/alps` uses all of it.

```blood
fn start(mut app: bloodbit.App) -> Alps {
    let field = land.Field.new(1025, 1025, 2.5, { x, z => height(x, z) })                 // counts, metres between two heights, places in metres from the middle
    let hills = land.Land.new(mut app.scene, move field, [                                // up to four paints
        land.Paint { material: .Some(app.material("grass")), metres: 3.0 }                // the pictures of `assets/grass.material`
        land.Paint { picture, normal, metres: 9.0, roughness: 0.85 }, land.Paint { colour: 0xcfc4ac }
    ])
    hills.cover(mut app.scene, { spot => if spot.slope > 0.8 { [0.0, 1.0, 0.0, 0.0] } else { [1.0, 0.0, 0.0, 0.0] } })   // how much of each paint
    let _ = hills.body(mut space)                                                         // walkers, lines and bodies with weight meet the ground
    ...
}

fn turn(mut me: Alps, mut app: bloodbit.App) { ...; me.hills.show(mut app.scene) }        // in each turn, after the camera moved

hills.field.height(x, z); hills.field.normal(x, z); hills.field.spot(x, z); hills.field.on(at)     // for trees, houses, tracks
hills.form(mut app.scene, mut me.space, at, 8.0, { spot => spot.height - 1.0 })           // digs or fills, also for the body
hills.cover_near(mut app.scene, at, 8.0, { _ => [0.0, 0.0, 1.0, 0.0] })                   // a path, a burnt circle
```

- `land.Field.read(bytes, 1025, 2.5, 0.0, 600.0)` takes a map from another program: whole numbers of 16 bits, the lower byte first (`.r16`), 0 is the first height and 65535 the second.
- `form` can go 50 metres below and above the first heights; the last value of `Land.new` changes that. Only the changed part goes to the card, with the squares round it that the far view needs.
- The map can have up to 8192 heights on a side on most cards. Each height costs 12 bytes on the card and about 20 in memory.
- For a body without a picture: `space.land(heights, across, cell)` in [`bump`](bump.md) is the shape alone, and `space.form` changes a part of it.

## Ground that the player changes

![A house on ground that a brush made level, and the plan to raise a hill beside it, with its price](pictures/terraforming.png)

`land.Edits` is what somebody changed of a ground, as plain data. It needs no picture, so it can stand in a world of [`orders`](orders.md) on another thread, in a saved game and in a test.

```blood
ground: land.Edits = land.Edits.new(first.bounds())                                   // `first: land.Field` before anything changed; `form.bounds()` for `land.Tiles`

let work: land.Work = .Level { line: [a, b], brush: .{ radius: 12.0, soft: 0.5 } }    // plain data too, for an order
let change = me.ground.work(work, { x, z => first(x, z) })                            // nothing is changed yet
let moved = me.ground.moved(change, { x, z => first(x, z) })                          // for the price and for the words why not
let back = me.ground.put(change)                                                      // `put(back)` is the undo, to the last digit

for room in me.hills.follow(mut app.scene, mut me.space, ground) { ... }              // in each turn: the picture and the body
```

| `Work` | What it does along its line |
| --- | --- |
| `Raise` | lifts the ground by so many metres, or digs with `by` below 0 |
| `Level` | brings the ground to the height of the line: one height is level, two are a slope between them |
| `Smooth` | takes away bumps that are smaller than the brush |
| `Floor` | level ground inside of some corners, for a building, with a soft rim of so many metres |

- Each call gets the first heights, before all changes: a function of the game, `field.nearest(x, z)` of a map, or `hills.first(x, z)` of a `Land`. `Edits` keeps only squares of 16 x 16 heights in which something changed, so a save stays small.
- A `line` is what the player drew, as places of the world. The same work gives the same ground on each computer, however fast somebody drew it.
- `Moved` has the cubic metres up and down, the area, how `steep` the new ground is, and `cut` when it reached the lowest or the highest height that the land allows. `ground.each(change, first) { x, z, old, new => ... }` goes through the places: a game finds out who stands there.
- `ground.form(room, first, { x, z, height => ... })` is for other shapes, such as a crater. `ground.height(x, z, first)` is the ground now.
- **A preview**: put the change into a clone, `let seen = ground.clone(); let _ = seen.put(change)`, and let the land `follow` the clone. When the player drops the plan, it follows `ground` again.
- **A whole example is [`knoll`](../examples/knoll/village.blood)**: the order `Shape` has a price for each cubic metre and says why not (a road, a house, too steep), a house brings its own level ground, and an undo gives back the ground and the money.
- After an order went out, show its ground until the world has done it, or the picture jumps back for a few frames: see `Given` in [`knoll`](../examples/knoll/knoll.blood).
- `follow` gives the rooms that changed: `hills.cover_room(mut app.scene, room, paint)` for the paints, `map.refresh(space, room)` for [`ways`](ways.md). Use it or `form` for a land, not both: each square belongs to the edits as soon as they have it.
- **A land that loads in parts** follows the same edits: [dig in it](worlds.md#dig-in-it).
- For agents: `tools/bit GAME "land moved"` tells how much ground was moved, and `ground.tell(words, first)` gives the same from `tell` of a world.
- Measured with `blood bench packages/land/edits_bench.blood` (1025 x 1025 heights, a brush of 32 m, one thread of a Xeon at 2.3 GHz): one picture of a drag takes 3 ms, at the end of a line of 1,200 m 6 ms, and a picture without a change 0.2 ms on a land that is changed everywhere.

## Mountains that water wore

```blood
let worn = geo.wear(field.across, field.cell, rock, first, hard)      // needs `std.tasks.Tasks`; `rock`: where mountains stand, `first`: rough heights such as noise, `hard`: 1.0 or some more
field.numbers[place] = worn.heights[place]                            // `worn.beds[place]` is 1 where water comes together: gravel, scree, a stream
```

From each place the water runs to the lowest neighbour, and the more water comes together, the flatter it cuts its bed. So valleys reach far into the rock, and sharp ridges stay where two of them meet.
`geo.Wear` holds the steepest slope (`talus`), the rounds and the height that stays (`lower`). The ground round a mountain has the height 0, so add your hills after it. It does this once, before the land is shown.

Where there are no threads, for example in a browser, `geo.Wearing` does the same in steps, so that the game can show how far it is:

```blood
let wearing = geo.Wearing.new(field.across, field.cell, rock, move first, move hard)
if !wearing.step() { worn = wearing.worn() }                          // in each turn, as long as it has time; `wearing.part()` is the part that is done
```

`geo.Wear {}.coarser(2.0)` gives the rules for a grid with places twice as far apart: nearly the same mountains for a quarter of the work.

## A look of your own

```blood
hills.look(mut app.scene, "
uniform float water;
void ground(vec3 spot, float far, vec4 much, inout vec3 colour, inout vec3 normal, inout float rough) {
    float wet = 1.0 - smoothstep(0.1, 0.9, spot.y - water);
    colour *= mix(1.0, 0.42, wet);
    rough = mix(rough, 0.25, wet);
}
")
app.scene.give(hills.material, "water", [1.5])          // numbers and pictures of your own; `give_texture` for a picture
```

`ground` is asked for each pixel after the paints, and changes what they gave. The levels of detail, the heights and the paints stay the work of the engine, so nothing of its shader is copied into the game.

| What it gets | Meaning |
| --- | --- |
| `spot` | the place, in metres from the middle of the land |
| `far` | metres to the eye. Take small things such as ripples away with it before they flicker |
| `much` | how much of each paint `cover` gave to the place |
| `colour` | the colour of the paints, as light and not as on the screen: mix it with your own `uniform vec4 ... : source_color` |
| `normal` | the way up of the ground, in the world. Tilt it and call `normalize` |
| `rough` | from 0 (wet) to 1 (dry) |

It works for `land.Land`; the tiles of `land.Tiles` have their own look with rain and snow.
The text can have more functions and uniforms. Call `look` once in `start`, because a web page has only the shaders that are known then, and switch parts with a uniform. The example
[`dunes`](../examples/dunes/dunes.blood) makes ripples and a wet rim with it.

## Tracks that stay

```blood
hills.tracks(mut app.scene, .{ colour: .Some(0x9db9d8) })                     // in `start`
hills.press(mut app.scene, last, here, .{ wide: 0.18, deep: 0.8, rim: 0.7 })  // in a turn: a piece of a runner, a tyre or a ski
hills.press(mut app.scene, foot, foot, .{ wide: 0.3 })                        // twice the same place: a footprint
```

Every piece stays, on the whole land, until `hills.smooth()` takes all away as fresh snow does. `hills.pressed()` gives them as plain data for `app.save`, and `press_again` lays them again after a load.

- `deep` and `rim` go from 0 to 1: how dark and steep the groove is, and how much snow or mud stands beside it. `colour` of `tracks` is that of the bottom; without it the ground gets darker.
- It is for `land.Land`, not for the tiles of `land.Tiles`.
- It is the look alone. The heights do not change, so nothing falls into a track; `form` makes real holes.
- The tracks are seen round the eye, as far as 800 dots of `dot` metres: 50 m with 0.0625. A mark thinner than two dots gets weak. For tyres of a car seen from above take `dot: 0.125` and see 100 m.
- Press a piece when the thing went on by some centimetres, and not in each turn while it stands: the pieces are kept, 28 bytes each.
- Without `tracks` nothing of it is there, not in the shader either. With it the picture takes 16 MB, and about 21 MB on the card, and at most two squares of 256 x 256 dots are painted in a turn while the eye goes on.
- A [look of your own](#a-look-of-your-own) gets the colour and the slope with the tracks in them.

Marks that fade, on any ground, are the ribbons of `scene.trail`. The example [`sled`](../examples/sled/sled.blood) leaves tracks with two runners.

## How it works

- One flat square of 32 x 32 is drawn many times (a "CDLOD" of Filip Strugar): small near the eye, and twice as wide with each step away. The card reads the heights from a picture and lifts the corners.
  Before a square becomes the next larger one, each second corner moves to its neighbour, so there are no gaps and no jumps.
- The light comes from the slopes of the whole map, not from the triangles, so a far mountain looks the same with fewer triangles.
- Paints lie on the ground from above, and on steep sides from the side, so nothing is drawn out. Bright grains of a paint come through first where two meet. Far away a picture gets larger, so that its repeats do not show.
- The body makes only the triangles that somebody asks for, so it needs no tree. Near the eye they are the ones in the picture.
- Measured with `alps` (1025 x 1025 heights, 2,700 trees, 1280x720, RTX 3070): the picture takes the card 0.8 ms, of which 0.25 ms are the shadows of the sun.

## What it cannot do

- No caves and no overhangs: one height for each place. Put a mesh there, or use [`voxel`](voxel.md).
- All of the map is in memory. For a larger land, or one without an end, take `land.Tiles`: [land that loads in parts](worlds.md#land-that-loads-in-parts).
- Of a material only the colours and the normals count, with one roughness for each paint.
- It makes no rivers and no grass; it has the heights for them.
