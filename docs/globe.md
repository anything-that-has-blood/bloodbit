# A round world

The optional package `globe` shows a whole planet, from space down to the grain of the sand, without a stop. It is a ball of tiles: wide ones for all that lies above the horizon, and finer ones towards the eye. The rules of a game say how high each place is and how it looks; the tiles come from the other threads. Each place has a latitude, a longitude and a height, for the true shape of the Earth and for a simple ball.

![A planet from space, with seas, deserts and the rim of its air](pictures/globe.png)

[`examples/landfall`](../examples/landfall/landfall.blood) is a whole program: it falls from 14,000 km to a beach in a minute. `tools/bit landfall.cases open` has the moments to judge. No true card compared these pictures yet.

For a land that ends somewhere take [`land`](land.md), for a walk without an end `land.World` ([worlds.md](worlds.md)): both are flat, and cheaper. For a small round world that is one mesh, `moonlet` needs no tiles ([bump.md](bump.md#gravity-of-a-place)).

```blood
struct Rules { seed: u32 }

impl globe.Ground for Rules {
    fn height(me: Rules, site: globe.Site) -> f32 { (globe.Swell { seed: me.seed, metres: 7000000.0, layers: 18 }.at(site.place(), site.step) * 9000.0).to_f32() }
    fn look(me: Rules, site: globe.Site, height: f32, slope: f32) -> globe.Look { globe.Look { colour: if height < 3.0 { 0xc9b283 } else { 0x4f6b32 } } }
}

struct Planet { globe: globe.Globe<Rules>, space: bump.Space, .. }

fn job(box: u64) { let _ = globe.work_on<Rules>(box) }                                                     // the tiles are made on other threads
fn parts(mut me: Planet, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.globe, mut app) }

let shape = globe.Shape.EARTH.standing(.{ lat: 47.26, lon: 11.35 })                                        // in `start`
app.scene.camera(near: 0.2, far: 100000000.0)
let planet = globe.Globe.new(mut app, Rules { seed: 7 }, shape, at: shape.place(.{ lat: 47.26, lon: 11.35, high: 600.0 }))

app.scene.air = .Some(me.globe.shape.air(eye))                                                             // in `turn`, and once in `start`
me.space.pulls = [me.globe.shape.pull(eye)]
if me.globe.carry(mut app, mut me.space, [eye]) { me.space.step(app.seconds) }                             // bodies stand on it here
```

## Where something is

`globe.Shape` knows no picture and no game, so rules and tests can use it alone.

| Call | Is |
| --- | --- |
| `Shape.EARTH` | the true shape of the Earth (WGS84), 21 km flatter at its poles |
| `Shape.ball(1737400.0)` | a simple ball, such as the Moon |
| `shape.standing(spot)` | the same planet, moved and turned so that this spot is the middle of the world, with y up, x east and -z north. Take it: the numbers near the player are small, and all that looks for `y` works there |
| `shape.place(.{ lat, lon, high })` | latitude, longitude and metres over the sea as a place of the world |
| `shape.spot(place)` | and back |
| `shape.high(place)`, `shape.at_height(place, 100.0)` | metres over the sea, and the place above or below with that height |
| `shape.up(place)`, `north`, `east` | the ways there, each one metre long |
| `shape.frame(place, turn)`, `shape.stand(place, turn)` | to put something upright: a place with its turn, or only the turn. `turn` 0 looks north, and 1.57 looks east |
| `shape.pull(place)` | the gravity for `space.pulls` |
| `shape.air(eye)` | the air of the planet for `scene.air`, with the horizon at the right place also where the Earth is flatter |

Heights are over the ellipsoid. Maps count from the mean sea, which lies up to 107 m away from it; `globe` does not know that difference.

The tests compare `EARTH` with the published example of the IOGP (guidance note 7-2, method 9602) to a millimetre.

## Sky and shadows

- `heavens` ([sky.md](sky.md#sun-moon-and-stars)) turns with the middle of the world: give `show` the spot of `standing`, and `shape.up(eye)` as its last value.
- The shadows of the sun reach as far as its `reach`. On the ground 400 m keep those of small things sharp; from an aeroplane those of mountains count. So let it grow with the height, as `Landfall.light` does: `me.heavens.sun.reach = geo.clamp(over_the_ground * 3.0, 400.0, 100000.0)`.
- The sun does not have `pages: true` here ([pages.md](pages.md)): the corners of the ground slide with the eye, so the pages would be painted anew in each picture.
- Set `scene.air` once in `start` too, or a page in a browser does not have its shader.

## The ground

A type with the trait `globe.Ground` says it all. It runs on other threads, and the same place must always give the same answer.

| Function | Says |
| --- | --- |
| `height(site)` | metres over the sea |
| `water(site)` | the height of the water there: 0 for the sea, another number for a lake, `globe.DRY` for none. Water shows where it is higher than the ground, and is as round as the planet |
| `look(site, height, slope)` | `globe.Look`: colour, roughness, how much small grain the ground has near the eye, and `flow`: where the water over it runs |
| `plant(kind, stand)` | whether a tree, a stone or a tuft of grass stands at a place, see [Plants](#plants) |
| `files(tile)`, `read(bytes)` | the files that a tile needs, see [Tiles from files](#tiles-from-files) |

- `site.way` is the way out of the planet, `site.place()` the same in metres for noise, `site.spot()` in degrees. `site.step` is how far the corners of this tile lie apart.
- **Give `site.step` to each noise.** `globe.Swell { seed, metres, layers, gain }.at(place, step)` leaves out the waves that are too small for the tile. So far tiles do not flicker and cost less. `ridges` makes mountains with sharp edges.
- A lake: raise the ground round it and answer its height in `water`, a bit over its shore too. `World.bowl` in [rules.blood](../examples/landfall/rules.blood) does it.

`globe.Form` is the last choice of `Globe.new`:

- `cell`: about so many metres between two corners of the finest ground, 1 at first. 4 needs two levels less.
- `low` and `high`: between them lies all ground. They say how far mountains look over the horizon, so do not make them larger than needed.
- `room`: the most tiles, 1800 at first. A walker needs 1500 to 1700 of them, at eight places of a planet (such as 35.26 N 45 E) 2400. With less only the finest ground ends nearer to the eye, and a body can then stand a bit over or in the ground that is seen. A tile takes about 250 KB in both memories together.

### Tiles from files

`files(tile)` names what a tile needs, in the words of `app.bytes`: files of the game, of a [pack](packs.md) or a [mod](mods.md). The tile waits until they are read, and `read(tile, files)` gets their bytes on the other thread, before `height` is asked. One that is not there comes empty. `tile.degrees(rim)` is the box in degrees round a tile, with so much more at each side.

The corners of a tile also slide to the heights of the tile above it, so name the files for a box with a rim, and let `height` depend on the place and the step alone.

**`globe.Sheets` is a ready ground from files**, for a true place or for land that another program made:

```blood
let sheets = globe.Sheets.of("assets/alps", app.bytes("assets/alps/sheets.txt") ?? [])   // in `start`
```

A sheet is one square of the planet with 129 x 129 heights, their water and what covers the ground. Give `sheets` to `Globe.new` alone, or put it into a ground of your own that also has rules:

```blood
struct Mixed { sheets: globe.Sheets }

impl globe.Ground for Mixed {
    fn files(me: Mixed, tile: globe.Tile) -> Vec<str> { globe.Ground.files<globe.Sheets>(me.sheets, tile) }
    fn read(mut me: Mixed, tile: globe.Tile, move files: Vec<Vec<u8>>) { globe.Ground.read<globe.Sheets>(mut me.sheets, tile, move files) }
    fn height(me: Mixed, site: globe.Site) -> f32 {
        let point = me.sheets.at(site)
        std.f32.lerp(hills(site), point.height, point.share)
    }
}
```

- **`sheets.at(site)`** tells `height`, `water`, `covers` (a `land.Use`) and `share`: 1 inside the land, 0 where no file is, and soft between them. `sheets.shares(site)` tells how much of each use lies there, for the colours.
- **From map data**: `kind = "Globe"` in `place.toml`, then [`tools/bit maps GAME`](maps.md). Each height lies at its true latitude and longitude.
- **From your own code**: `globe.cut(tiles, { spot, step => globe.Point { height: ... } })` gives the files with their names. `globe.sheets_round(spot, metres, cell)` names the sheets round a place, `globe.sheets_of_all(5)` those of a whole planet with a height each 2.4 km.
- **From packs and from a server**: `tools/bit pack` puts `.sheet` files into the [packs](packs.md), and with `packs` in `Window` they come [from a server](packs.md#from-a-server) when a tile needs them. Nothing changes in the code. `sheets.txt` stays a file of the game.
- A file that is missing or broken counts nothing: the coarser sheets or your rules take its place.

### Roads and rivers

`globe.Ways` cuts them into the ground: a road gets an even bed with banks, and a river a valley with water that runs along it. The picture and the bodies have them alike, because both come from `height`.

```blood
struct Rules { seed: u32, ways: globe.Ways }                                                               // `globe.Ways.new(shape)`, filled once before `Globe.new`

let bed = globe.run_down(shape, spring, { site => rock(site) }, { site, height => height < 0.0 })          // the way of the water, down to the sea
ways.river(bed, { site => rock(site) }, half: 14.0, deep: 2.5, mouth: .Some(0.0), bends: 90.0)
ways.road(towns, { site => rock(site) }, half: 3.5, climb: 0.08)
for gap in ways.bridges() { .. }                                                                           // where the road goes over a river: put a bridge there

fn read(mut me: Rules, tile: globe.Tile, move files: Vec<Vec<u8>>) { me.ways = me.ways.near(tile) }        // in the ground
fn height(me: Rules, site: globe.Site) -> f32 { me.ways.height(site, rock(site)) }
fn water(me: Rules, site: globe.Site) -> f32 { me.ways.water(site) ?? 0.0 }
```

| Call | Does |
| --- | --- |
| `globe.run_down(shape, spot, ground, ends, search)` | the way of water from a spring: down where it can, and out of a hollow over its lowest rim |
| `ways.river(spots, ground, river)` | `globe.River`: `half` of its width, `deep`, `mouth` (the height of the sea or the lake at its end) and `bends`. The water never runs up; a hill in its way gets a valley |
| `ways.road(spots, ground, road)` | `globe.Road`: `half`, `climb` and `lane`. It climbs evenly, through hills and over hollows. Add the rivers first: it stays 2.5 m over their water |
| `ways.bridges()` | each `globe.Gap`: both ends with their heights, and half of the width. `lay_bridge` in [landfall](../examples/landfall/landfall.blood) puts boxes there |
| `ways.add(lane, spots)` | a way with heights of your own |
| `ways.height`, `ways.water` | for the functions of the ground, as above |
| `ways.much(site, .Water)`, `ways.flow(site)` | for `look`: how much of this place is a way, for its colour, and where its water runs |
| `ways.lane(site)` | the nearest way and how far its edge is, so that no tree and no house stands on it |
| `ways.near(tile)` | only those that a tile needs. Without this line in `read` each place looks through all of them |

Tiles whose corners lie farther apart than half of the width of a way (at least 5 m) show only its colour. The ends of a bridge, tunnels and a road that crosses another at a different height are the work of the game. Water does not push a body.

### Plants

Trees, stones and grass come and go with the tiles, thousands of them, and each one stands upright at its place of the ball. Say in `start` what there is, and in the ground where it stands:

```blood
planet.grow(mut app.scene, [                                                                               // after `Globe.new`
    globe.Flora { geometry: tree, far: .Some(simple_tree), apart: 9.0, near: 110.0, reach: 1500.0, sway: 0.006, soft: 0.35 }
    globe.Flora { geometry: tuft, apart: 1.1, reach: 55.0, sway: 0.4, soft: 1.0, shadow: false }
])

fn plant(me: Rules, kind: u32, stand: globe.Stand) -> Option<globe.Plant> {                                // in the ground. `kind` counts in that list
    if stand.dry < 0.5 || stand.slope > 0.8 || stand.site.changed != 0.0 || me.ways.lane(stand.site).is_some() { return .None }
    if stand.chance[0] > 0.4 { return .None }                                                              // on four of ten places
    .Some(globe.Plant { size: 7.0 + stand.chance[1] * 6.0, turn: stand.chance[2] * std.f32.TAU })
}
```

- **The engine offers the places**, about `apart` metres from each other, and the ground answers. A `Stand` has the height, how far it is over the water (`dry`), how steep it is (`slope`) and three numbers by chance that always belong to this place. So a tree that you saw is there again when you come back, on every computer.
- Kinds with the same `apart` share their places: let `stand.chance` or the climate choose one of them, and no two trees stand in each other.
- **A forest needs `far`**: a shape of about 20 triangles and the same size, for all that is farther away than `near`. The engine changes them one by one. Beyond `reach` nothing stands, so give the ground below a forest a dark colour in `look`: `World.forest` in [landfall](../examples/landfall/plants.blood) says both.
- `sway` lets the wind of the scene bend them, and `soft` gives grass and leaves the light of the ground they stand on.
- They come with the fine tiles, so after a jump to a far place they stand there a moment later than the ground. A forest cannot be seen from farther than `reach`, also not from an aeroplane.
- They go up and down with ground that players change. `stand.site.changed` says where that is.
- `me.globe.plants_near(mut app, kind, place, radius)` gives the same plants to the rules: for bodies of their stems, or for wood to cut. The plants themselves have no body. One that a player cut stays away when your ground knows it and `plant` answers `.None` there.
- Each place costs the work of three heights. 5,600 places of a tile, half of them with a tree, took 12 ms on another thread (Intel Xeon at 2.3 GHz, 18 layers of noise). Grass that has no `far` and is seen less than about 100 m takes the heights of its tile, which cost nothing.
- `tools/bit GAME "globe plants"` tells how many of each there are.

## Bodies

`me.globe.carry(mut app, mut space, places)` puts the finest tiles below these places into the space, and answers whether all are there. Name the player and each thing that moves, and step the space only when it says yes. The triangles are those of the picture, to the bit.
A body gets its gravity from `space.pulls`, also far from the start, and `bump.Walker { up: shape.up(at) }` with `Follow.up` walks round the whole planet.

`me.globe.height(place)` is the height of the ground from the finest tile that is there. For a place that has no fine tile yet, ask the rules: `globe.Ground.height<Rules>(me.globe.ground, me.globe.site(place))`.

## Ground that players change

`globe.Edits` holds what was dug and heaped up, as plain data beside the rules. The pieces of work are those of flat land ([land.md](land.md#ground-that-the-player-changes)), with places of the world:

```blood
struct Planet { globe: globe.Globe<Rules>, edits: globe.Edits, .. }                                        // `globe.Edits.new(globe.Shape.EARTH)`

let work = land.Work.Raise { line: [hit.at], brush: .{ radius: 3.0, soft: 0.8 }, by: -0.35 }               // also Level, Smooth and Floor
let change = me.edits.work(me.globe.shape, work, { site => globe.Ground.height<Rules>(ground, site) })     // nothing changes yet
let price = me.edits.moved(change, { site => .. })                                                         // cubic metres, square metres, the steepest place
let back = me.edits.put(change)                                                                            // done. `me.edits.put(back)` is the undo, to the last bit

me.globe.follow(mut app, mut me.space, me.edits)                                                           // in each turn, before `carry`
```

- **Bodies have it in the same turn**, and those that sleep there wake up. **The picture has it some frames later**: all tiles with a changed place come in one frame, so no gap shows.
- **It stays.** A tile that went away comes back with its changes, and `edits` is `papers.Kept`: save it with the game, or alone with `app.save_copy`. After a load it is the same to the last bit.
- `edits.height(shape, place, first)` is the ground as it is now, for the rules. `globe.Limits` says how fine it is (`cell`, as in `Form`) and how many metres it can go up and down (`most`). Do not change `cell` when players have saved games.
- `site.changed` in `look` is how many metres a place is higher than it was: raw earth where it is not 0.
- Where somebody digs below the height of the water, the water of the rules comes in.
- Raise the ground under a body in small steps: one that lies wholly below it falls through.
- Tiles whose corners lie more than 64 times `cell` apart do not show it: from about 8 km away, with 1 metre. Work with a line of some hundred metres at most.

## For agents

- `tools/bit GAME "globe where"`: the eye in degrees, over the sea and over the ground.
- `tools/bit GAME "globe tiles"`: for each level how many tiles it needs, has and shows, how far it reaches, and why no farther.
- `tools/bit GAME "globe size"`: the same in one line. "Without room" above 0 means that `room` is too small here.
- `tools/bit GAME "globe changed"`: how much ground players changed, and whether the picture has it already.
- `tools/bit GAME "globe plants"`: for each shape that grows, how far it is seen, on which tiles it stands and how many there are.
- `tools/bit GAME "globe height 46.6 8.0"`: the height there, and how far apart its corners lie.

## How it works

A cube is blown up to a ball. Each side is one tile, each tile has four parts, and so on, 18 or 19 times to one metre. A tile has 32 x 32 squares and a picture of its slopes and colours.

- **No gap and no jump.** Before a level ends, its corners slide to those of the wider one, on the card. Two tiles that meet use the same numbers for the places between them, to the last bit, also over the edges of the cube. A test takes all triangles of a view and looks for an edge that only one of them has.
- **Nothing trembles.** Each tile counts from a middle of its own, and the engine takes the camera away from it before the card sees it. A test goes back from a corner one millimetre with each picture, near and far from the middle of the world: the mistake is under 0.1 mm.
- **A turn stays short.** At most 16 tiles are asked for and 4 come in one turn. A tile that is late only makes the reach of its level shorter. After a jump all come at once, coarse ones first. A jump is a step of the eye that is longer than the tiles lie ready ahead (a tenth of its height over the ground or of the reach of the finest tiles) and more than twice as long as the one before it, so a fast flight is none. `me.globe.is_whole(eye)` says when all ground is as fine as it gets: keep the picture dark until then.

A tile with 18 layers of noise took 9.4 ms on one thread of an Intel Xeon at 2.3 GHz that was busy with other work (`blood bench packages/globe/globe_bench.blood`). The test from 3,000 km to the ground holds less than 400 MB with 1400 tiles, memory and card together.

**What it cannot do**: caves and cliffs that hang over, and waves that move a ship. Plants have two shapes and no picture of a whole forest for far away, so `reach` is a question of the graphics card. They have no body, and do not get wet or white by the weather as those of `land` do. The ways of map data (`lines` in `place.toml`) do not cut into the sheets yet. The clouds and `land` stay flat.
