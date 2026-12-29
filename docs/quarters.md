# A city in parts

A city does not fit into the memory as houses, and nobody sees that a house half a kilometre away is one. The optional package `quarters` shows what is near as houses, and what is far as blocks of houses: one
simple mesh with one picture each. Farther away sixteen blocks are one district, and sixteen districts one part of the skyline. [`examples/suburb`](../examples/suburb/suburb.blood) has a thousand houses and
rides through them at 200 km/h with 64 MB on the card.

![An avenue between a thousand houses from above. All of them are blocks and districts here, each one mesh with one picture](pictures/suburb.png)

```blood
struct City { homes: quarters.Quarters<layout.Town>, streets: layout.Sight = layout.Sight {}, space: bump.Space = bump.Space {}, .. }

impl bloodbit.Game for City {
    fn start(mut app: bloodbit.App) -> City {
        app.limit(0, 64)                                             // megabytes: of main memory (0 is no limit), and of the card
        let town = layout.load(mut app, "assets/city.toml")
        let me = City { homes: quarters.Quarters.new(mut app, town.clone()), .. }
        me.streets.ways(mut app.scene, town)                         // the streets and their signs are always there
        me
    }
    fn parts(mut me: City, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.homes, mut app) }
    fn job(box: u64) { let _ = bloodbit.work_on<quarters.Making<layout.Town>>(box) }
    fn turn(mut me: City, mut app: bloodbit.App) {
        me.homes.carry(mut me.space, [me.car.at])                    // the walls round the player, before the bodies move
        ..
    }
}
```

The camera of the scene is the one who sees. Everything else follows from it, turn by turn.

## What the player never sees

- **A hole.** A part gives way only when all that takes its place is there. When the disk or the processor is late, the simple form stays, and `tools/bit GAME report` says where and for how long.
- **The change.** For 0.4 s each pixel shows either the old form or the new one, more and more the new one. Both have the same colours, the same light and the same shadow. `Form.fade` is this time.
- **A wall that is missing.** `carry` makes the walls near the player in the same turn, and those of the next second of the way before. They wait for no picture.

## What comes first

What is needed soonest, by the place and the speed of the camera. For equal times what lies in the picture goes before what lies behind the camera, the near before the far, and a coarse form before the finer one.
Who drives at 200 km/h asks for the blocks of the next 8 seconds (`Form.ahead`), and not for a house that is behind them before it is there. A camera that jumps to another place has no speed for that moment.

## A limit for memory

`app.limit` counts the city too, beside the models, clips and sounds. When it is full:

1. models that nobody shows go,
2. then the parts of the city that are needed last,
3. then the pictures of the far blocks are made again, half as fine, up to three times,
4. and at last the houses begin nearer, down to a fifth of their distance.

With more room all of it comes back by itself. What stands in the picture is never taken away before something simpler takes its place, so after a limit became much smaller it takes some seconds until it holds:
in `suburb` two to three from 64 to 12 MB in the middle of the ride, in a trial, where the other threads are never late. A game that keeps shapes and pictures of its own for a long time can do the same: `app.weighs("name", shapes, pictures)` puts them under
the limit with a name, and `app.has_room(weight)` says whether more fits, after it let go what nobody shows.

## The numbers

```blood
quarters.Quarters.new(mut app, town, quarters.Form { near: 110.0, block: 64.0, sharp: 1.0 })
```

| Field | What it does |
| --- | --- |
| `near` | Metres to which a house has all its corners. A block goes four times as far, a district 16 times. Higher for a camera with a narrow view |
| `block` | The side of a block in metres. Larger ones cost fewer draws and change more at once |
| `sharp` | How fine the pictures of far parts are. 2 takes four times the memory |
| `fade`, `ahead` | Seconds of the soft change, and seconds that it looks ahead |
| `look` | The material of the houses near by |

`me.homes.count(0)` says how many houses are in the picture, 1 the blocks, 2 the districts. `me.homes.change(mut app, town)` takes another world after somebody changed the rules: houses that are the same stay.

## Ask it

```text
$ tools/bit suburb press G wait 8 "quarters size"
in parts   103 of 1178 houses (199 there, 25.3 MB, 243 came, 44 went), 153 of 170 blocks (170 there, 24.0 MB, 170 came, 0 went), ..
           260222 triangles, 55.4 MB on the card, 0 on their way
$ tools/bit suburb "quarters late"
nothing came too late
```

`tools/bit suburb report` has the same lines with its times, and names `houses` and `far houses` among what holds the memory. A package of your own adds such lines with `Part.report`.

## Another world than that of `layout`

`quarters.Plots` is all that it must know of a world: where the houses stand, how one looks from near by, and if you want how it looks from far away.

```blood
struct Camp { tents: Vec<Tent> }

impl quarters.Plots for Camp {
    fn lots(me: Camp) -> Vec<quarters.Lot> { [quarters.Lot { at: one.at, turn: one.turn, low: one.low(), high: one.high() } for one in me.tents] }
    fn some(me: Camp, numbers: [u32]) -> Camp { Camp { tents: [me.tents[number.to_u64()].clone() for number in numbers] } }
    fn shape(me: Camp, number: u32) -> stage.Mesh { me.tents[number.to_u64()].mesh() }
}
```

- `some` gives another thread a small world with only these houses, so that it never waits for the game.
- Without `simple` the far form is a box with the picture of each side. A roof wants its own faces there: see `House.simple` in [`packages/layout/parts.blood`](../packages/layout/parts.blood). Each face gets the picture of the house from the side to which it looks, front, back, left, right or from above.
- `Simple.plain` is for what a picture on a face does not fit, such as the crown of a tree: a few corners with their colours.
- `walls` gives the bodies for `carry`.

## Limits

- The colours of a house are those of its corners. A house with pictures on its walls does not get them into its far form yet.
- The far parts are made from the rules while the game loads: about 1.5 ms of one thread for a house (Intel Xeon at 2.3 GHz, `blood bench packages/layout/parts_bench.blood`). The first picture waits for what it needs.
- Rooms are not there yet: a door of a house in the city stays shut.
- A saved game does not hold the city. `start` makes it again, as it does with `land.Tiles`.
- A browser has one thread. It makes the parts between its pictures, so there a fast ride shows simple forms for longer.
- No true graphics card drew the picture above: it comes from a program that draws on the processor.
