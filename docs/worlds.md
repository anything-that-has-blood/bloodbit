# Large worlds

[Exact places](#places) are for every game. [Land that loads in parts](#land-that-loads-in-parts) is the optional package `land`.
[Packed files with a limit](packs.md) are for models, and [a world that remembers](records.md) is for things that change.

## Places

A place in the world is a `geo.Place`: three `f64`. It is less than a millionth of a millimetre wrong at 6,400 km from the middle, so a game can have a whole planet.
All that is relative stays `f32`: the way between two places, a size, a speed, the place of a node below another one.

```
let hut = app.scene.group(at: .{ x: 6400000.0 })                  // a literal needs no other form
app.scene.box(1.0, 1.0, 1.0, parent: hut, at: .{ y: 0.5 })        // counts from the hut
let way = app.scene.position(hut).sub(me.at)                      // Place - Place is a Vec3
me.at = me.at.add(way.normalized().scale(4.0 * app.seconds))      // Place + Vec3 is a Place
```

- **Which calls take a place**: nodes, cameras, lamps, stamps, lines, particles, sounds, the bodies, casts and joints of `bump`, the walker, `ways`, `land`, `voxel` and `wreck`. `geo.Where` is a turn, a stretch and a place, `geo.Sight` a line from a place, `geo.Room` a box at a place.
- **From one to the other**: `way.place()` is the place so far from the middle, `place.vec3()` the way from the middle to the place. The second one loses digits far away: take `place.sub(near)` with something near.
- `geo.Where.seen(place)` is a place as a thing sees it, `geo.Sight.from_place(place)` a line for somebody who counts from there.
- `roads`, `plans`, `goods`, `folk`, `retro`, `lightmap` and `flat` count in `Vec3` from a middle of their own. A town of them has one place in the world: add it at the border, `town.add(spot)`.
- **The same everywhere**: bodies move in whole steps of 4 nanometres, so the same tower falls the same way in the middle and 6,400 km away, bit for bit.

A city that loads in parts has [a page of its own](quarters.md). `tools/bit GAME survey 200` [walks over such a world](judge.md#a-whole-world-on-foot) and finds holes, closed land and what floats.

## Shaders

A shader stays `f32`. All places in it (`MODEL_MATRIX`, `INV_VIEW_MATRIX`, `world_vertex_coords`) count from the middle of the world while the camera is at most 4096 m from it on each axis.
So a world of a few kilometres needs nothing of what follows. Farther away they count from a point near the camera, which moves in whole steps of 1024 m. `app.scene.picture_middle()` is this point: give a shader a place as `place.sub(app.scene.picture_middle())`.
A pattern that repeats after 1, 2, 4 ... 1024 m does not jump when the point moves.
`app.scene.keeps_middle = true` leaves the point in the middle of the world. Use it when the shaders draw other patterns by the place, and the world is not wider than some kilometres.

In the frame in which the point moves, things have no way of their own for `.Gathered` edges.

## Land that loads in parts

`land.Tiles` is a land of any size. Other threads make square tiles of it while the player walks, and each new one takes the place of one that is far behind, so the memory stays the same.
[`examples/fells`](../examples/fells/fells.blood) is an island of 8 x 8 km with woods, grass, wind, rain and snow.

```blood
struct Hills {}                                                                    // rules of the game, a package, or files
impl land.Ground for Hills {
    fn height(me: Hills, x: f64, z: f64) -> f32 { ... }                            // metres; it must depend on nothing but the place
    fn cover(me: Hills, site: land.Site) -> [f32; 4] { [1.0, 0.0, 0.0, 0.0] }      // how much of each paint
    fn plants(me: Hills, form: land.Form, tile: land.Tile) -> Vec<land.Plant> { [] }
}

fn job(box: u64) { let _ = land.work_on<Hills>(box) }                              // the work for other threads
fn parts(mut me: Fells, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.tiles, mut app) }

let tiles = land.Tiles.new(mut app, Hills {}, land.Form { low: -60.0, high: 700.0 }, [grass, rock], [fir, tuft], start)     // in `start`
if !me.tiles.carry(mut app, mut me.space, [me.walker.at]) { return }               // in `turn`: ground for the bodies round these places
me.tiles.height(at); me.tiles.weather = land.Weather { wind: .{ x: 6.0 }, wet: 1.0, snow: 0.0 }
```

- **`land.Form`**: `cell` is the metres between two heights near the player, `levels` how often this doubles, `low` and `high` hold all ground. With 1 m and 6 levels the player sees 5 km; hide the rim with fog.
  Each level costs 7 MB on the card. `form.nearer()` has one level less: use it in a browser or on a phone. Without `first` and `last` the land has no end.
- **Tiles from the disk**: `land.Sheets { folder: "assets/fells", level: 3 }` is a ready `Ground`. It reads one file of 38 KB for each tile. `land.cut(form, 3, folder, ground)` makes these files once from rules or from a map of another program.
  With level 3 the files have a height each 8 m. A `Ground` of the game can ask it in its own `height` and add small bumps, as `fells` does.
- **Heights for a job**: `tiles.excerpt(low, high)` copies the heights of a part of the land for a job on another thread, which cannot see the tiles: `excerpt.height(at)` says the same as `tiles.height(at)`. `engadin` makes its roads with it.
- **Tiles from a package**: any type with `land.Ground` serves for the picture and for the bodies at once. `files` names what must be read first. The type goes to another thread as a clone, so keep it small.
- **Bodies**: `carry` keeps the ground round each place that you name, also far from the camera, and takes it away behind them. It is false while a file for the ground below is not read: move nothing until then.
- **Plants**: `land.Flora { geometry, level, sway }` is a kind, and `plants` says where they stand. Trees belong to level 2 or 3, because a level is seen only as far as its squares reach. Grass belongs to level 0 with a `reach` of its own. They bend in [the wind of the scene](sky.md#wind), or in that of `tiles.weather` when it has one, get wet and carry snow, as the ground does.
  Rain and snow that fall are [particles](drawing.md) round the camera.
- **Houses and people**: `tiles.arrived(1)` and `tiles.left(1)` name the tiles of a level that came and went in this turn. [`records`](records.md) keeps what the player changed there.
- `tools/bit fells "tiles size"` tells how many tiles, plants and bodies are there, and `"tiles height 2000 4096"` how high the ground is.

### Dig in it

![A trench and a mound in the meadow of fells, with grass that went down with the ground](pictures/digging.png)

The player raises, digs, levels and smooths a land of tiles with the same `land.Edits` as a [`land.Land`](land.md#ground-that-the-player-changes), and an undo is exact.

```blood
ground: land.Edits = land.Edits.new(form.bounds())                                  // plain data, for the saved game and for a world of `orders`
let change = me.ground.work(work, { x, z => me.tiles.first(x, z) })
let back = me.ground.put(change)
for room in me.tiles.follow(mut app, mut me.space, me.ground) { ... }               // in each turn, before `carry`
```

- The bodies and `tiles.height` have the change in the same turn. The other threads make the picture again, the finest tile first and one tile in each frame, so the picture of a large change comes some frames later, and no frame waits for it.
- A tile that goes away and comes back has its changes, also in the coarse levels. In a loaded game give the edits to the first `follow`: then the tiles are born with them.
- Trees and grass go up and down with the ground below them, and `cover` gets the new height and slope, so rock comes out on a steep side. `Ground.height` still gives the first heights; what a building stands on is up to `plants` and the game.
- `tiles.first` is the height before all changes. When the heights come from files it is right only near the player, where the finest tiles are.
- The rooms that come back are for the [ways](ways.md): `map.refresh(space, room)`, or make the tiles of an `Atlas` again that touch them.
- `tools/bit GAME "tiles changed"` tells how much of the ground is changed and whether the picture has all of it.

**How it works.** Each level has 5 x 5 tiles of 128 x 128 squares round the player, in one picture on the card. Near the player lies level 0, and each next one is twice as wide.
Before a level ends, its corners, slopes and paints change softly to those of the next one, so there is no gap and no jump. A tile that comes late makes only the reach of its level shorter for a moment.
The picture waits for tiles only at the start and after a jump to a far place.

At most one tile goes to the card in a frame, and the other threads make the numbers of its plants too, so the player does not feel it.

Measured with `fells` in a window (1280x720, RTX 3070, 4 km in 200 seconds, down to the snow), while other programs used the computer too: 60 frames a second in the middle of all seconds, and no frame longer than 81 ms after the start. In 95 of 100 seconds no frame is longer than 46 ms, on a quiet computer 23 ms.
In the woods at the end, with 275,000 plants, a frame takes the processor 3.9 ms and the card 2.1 ms. The card holds 224 MB at the start and 301 MB from the first thick wood to the end; the game itself never holds more than 315 MB.

**What it cannot do**: caves, a round planet (take [`globe`](globe.md)), and saves of the tiles: a loaded game makes them again in `start`, and only `land.Edits` stands in the file.
