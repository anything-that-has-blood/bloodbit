# A land of cells that falls and flows

The optional package `grit` keeps a land seen from the side as cells. Somebody digs, and what hangs on nothing falls. Water is made of drops: it shoots out of a hole, splashes, fills a cave and comes to rest. Crates and logs float on it. All of it runs on all threads, and no drop and no grain is lost.

[`silt`](../examples/silt/silt.blood) is a small program with all of it: dig a hole into the bed of the lake.

![A lake runs out through a hole in its bed into a cave, and three crates float on it](pictures/silt.png)

```blood
fn stuffs() -> Vec<grit.Stuff> { [grit.Stuff {}, grit.Stuff {}, grit.Stuff { falls: true }, grit.Stuff { holds: true }] }     // the air, earth, sand, rock

let land = grit.land(1920, 640, stuffs(), { x, y => cell(x, y) })          // for each place the number of its ground, and whether water is there
land.window = grit.Window { left: 400, top: 100, wide: 480, high: 270 }    // the cells of which each turn makes pictures

for one in land.dig(at, 6.0, { _ => 0.3 }) { land.crumb(one.x, one.y, one.what) }   // takes ground away; the closure says how likely a cell goes in this turn
land.hew(at, 6.0, { cell => if is_marked(cell.x, cell.y) { 0.3 } else { -1.0 } })   // the same for a shape that somebody drew: below 0 a cell stays
land.put(at, 5.0, EARTH)                                                   // water there goes up
land.pour(at, 20, geo.vec2(0.0, 40.0))                                     // drops with a speed; four of them fill a cell
land.add_float(grit.Float { at, half: geo.vec2(6.0, 6.0), weight: 0.56 })  // 2.0 sinks
land.body = grit.Body { left, top, right, low, u, v }                      // the figure: water flows round it, and nothing buries it
```

Places are in cells, `y` goes down, and speeds are in cells a second. A turn is 1/60 s.

## Ground

- **`Stuff { falls: true }`** is sand: it always falls, and slides to a side that is lower.
- **Other ground stays until it hangs on nothing.** `dig` and `put` follow each lump round the place. A lump that touches nothing breaks into grains, falls, and is firm again where it comes to rest. A lump of more than 7,000 cells holds itself, so the roof of a large cave stays. `land.most_lump` is this number: a mine seen from the side takes a smaller one, or the rock between two tunnels and two shafts falls. A save of the cells also keeps `land.is_loose(at)`, and `land.let_loose(at)` lets the same cells fall after loading.
- **`Stuff { holds: true }`** is rock: it never falls, nobody digs it, and what touches it stays too.
- A grain that falls into water changes places with it.
- `land.reached(from, way, far)` is where a tool hits, `land.is_hard(x, y)` is a wall for a figure, and `land.is_loose(at)` is ground that falls now.

## Water

- `land.current(at)` is its speed at a place, and nothing where none is. `land.is_wet(land.spot(x, y))` asks one cell, and `land.amount()` counts all of it in drops.
- `land.splashes` says where water hit something in the last turn and how hard: for mist and sounds.
- `land.drain(at, wide, most)` takes at most so many drops away round a place and tells how many it got. Water behind a wall stays. With `pour` at another place it is a pump: `pour` tells how many drops found room, so a pump can give the rest back and no water is lost.
- `land.water()` is all water as two lists of numbers for a save: runs of calm cells, and each moving drop with its speed. `land.fill(water)` brings it back into a land that was made without water.
- Water deep below the surface is whole cells, and only the surface and streams are drops. A game sees no difference.

## Things that float

`land.floats` has them, each with `at`, `turn`, `speed`, `spin` and a `kind` for the game. They roll, push each other, sink by their `weight` and go along with a stream. `most_floats` is 16: the oldest one goes when another comes.
A figure stands on one with `land.deck_under(feet, low)`, and its weight goes into `load` and `load_at`, so that a crate tilts. `push(arm, push)` moves one.

## A turn on all threads

The turn is [one job on all threads](jobs.md#one-job-on-all-threads). The game names it, and gives the land away for the time of a picture:

```blood
fn rounds(step: bloodbit.RoundStep) -> bool { bloodbit.rounds_on<grit.Land, grit.Deed>(step) }

if me.away is .Some(away) { if move app.back(away) is .Some(back) { let (land, _) = move back; me.land = move land; me.away = .None } }     // at the begin of `turn`
// dig, pour, paint
if me.beat.steps(app.seconds) > 0 { me.away = .Some(app.beside(std.mem.replace(mut me.land, grit.no_land()), next: true)) }                  // at its end
```

- `land.turn()` does a turn on one thread, for `start` and for tests. The result is the same on each number of threads, to the last bit.
- A game with more work for each turn, such as its own light or plants, puts the land into a job of its own: `split` and `join` call those of the land, and `land.paints()` is true before the last round. Its own parts go into that round.

## To paint it

A turn makes two pictures of the cells in `window`, with four bytes for each cell. Give them to a shader as textures, or read them as `silt` does.

| | red | green | blue | alpha |
| --- | --- | --- | --- | --- |
| `ground_bytes` | number of the ground | 255 when it falls | number of a crumb, 255 (`grit.SPRAY`) for spray | speed of the water |
| `water_bytes` | how much water | foam | depth below the surface | a pattern that flows along |

- `land.crumb(x, y, what)` lets a crumb fly, only for the eye.
- Water goes on for two cells inside of the ground, so a smooth shader shows no gap at a bank. Paint the ground over it.
- `Window { ground: false }` leaves the first picture out, for a game that makes its own.

## What it costs

- **What rests costs nothing.** The land is in pieces of 32 x 32 cells, and a piece in which nothing moves sleeps. `land.rests()` says whether all of them do.
- A land of 1920 x 640 cells whose whole lake runs out: 3.8 to 4.2 ms a turn with 16 threads and 5.3 to 6.4 with one (Ryzen 7 5700X). About 1.2 ms of it is the search for the pressure, which stays on one thread. With [`app.beside`](jobs.md) the turn goes beside the picture.
- **Water is counted in drops**: in those 8 seconds the sum changed by less than a hundredth of one drop, from rounding.
- The two cells at each rim of the land take no water, and nobody digs there.

## Limits

- It knows no bodies of `flat` or `bump`, and they do not know it. For water round the bodies of `bump` take [`matter`](matter.md#water-that-flows), and for calm water in a map of tiles [`flat.water`](pixel.md#water).
- There is one kind of liquid, and no fire, no heat and no gas.
- One `body` at a time pushes the water.
