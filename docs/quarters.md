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

## Rooms

![An inn from the street: behind the panes upstairs are painted rooms, below one looks through true rooms and out at the back](pictures/suburb-rooms.png)

A house has three forms from near by:

1. **From outside** each pane shows a room that is not there: the look of the house works out what the eye would meet in a box behind the glass. It costs no corner and no second picture.
2. **26 metres away its rooms are made** by another thread, when the player is slower than 12 metres a second. They wait hidden, and cost memory but no time.
3. **While somebody can look in**, through a door or a window at most 14 metres away, the true rooms take the place of the painted ones, with their lamps (and [the shadows of these](drawing.md#shadow-pictures-of-lamps-stay)), their sounds and whoever lives there. The change is as soft as the others.
   When nobody can look in any more, all of it hides again. 45 metres away it is gone.

**Doors** open by themselves before those whom `carry` names, and shut behind them. A door is a wall in the space until its rooms are in the picture, so nobody walks into a house that is not there. With a full memory it stays shut.

For a town of `layout` each house with furniture has rooms. In the rules, `lamp = 0xffe6c0` and `sound = "fire"` of a kind of room are its light and its sound: a file, or a name that the game gives to a sound of its own:

```blood
me.homes.sound("fire", app.sounds.make(crackle()))
for number in me.homes.rooms() { .. }                                // the houses whose rooms are in the picture now
let way = me.homes.way_in(number, host.at, kitchen)                  // through the doors of this house, for somebody who lives there
let node = me.homes.room_node(number)                                // what hangs on it hides and goes with the rooms
me.homes.house_at(me.legs.at)                                        // the house in which the player is
```

`examples/suburb/hosts.blood` has a host for each house, who is there only while somebody can see it.

## What comes first

What is needed soonest, by the place and the speed of the camera. For equal times what lies in the picture goes before what lies behind the camera, the near before the far, and a coarse form before the finer one.
Who drives at 200 km/h asks for the blocks of the next 8 seconds (`Form.ahead`), and not for a house that is behind them before it is there. A camera that jumps to another place has no speed for that moment.

## A limit for memory

`app.limit` counts the city too, beside the models, clips and sounds. When it is full:

1. models that nobody shows go,
2. then rooms into which nobody looks, and the parts of the city that are needed last,
3. then the pictures of the far blocks are made again, half as fine, up to three times,
4. and at last the houses begin nearer, down to a fifth of their distance.

With more room all of it comes back by itself. What stands in the picture is never taken away before something simpler takes its place, so after a limit became much smaller it takes some seconds until it holds:
in `suburb` two to three from 64 to 12 MB in the middle of the ride, in a trial, where the other threads are never late. A game that keeps shapes and pictures of its own for a long time can do the same: `app.weighs("name", shapes, pictures)` puts them under
the limit with a name, and `app.has_room(weight)` says whether more fits, after it let go what nobody shows.

## Far parts in files

The game makes its far parts while it loads, and that takes the longest: the first picture of `suburb` needs 12 s of processor time without files and 3 s with them (Intel Xeon at 2.1 GHz, shared with other work). All 190 files are 5.2 MB.
A page in a browser needs them most, because it has one thread.

```blood
me.homes.from_files("examples/suburb/far")          // in `start`
```

**Nobody has to make them for players.** `tools/bit web`, `tools/bit pack` and the apps start the game once without a window, and all far parts of its world go into the finished game, always new and with the `Form` of the game. This also works for a world of your own `Plots`.
A run from the sources makes them itself and says so in one line. When you start such a game often, keep the files:

    tools/bit layout suburb far          # all far parts of the world from the rules, into the folder `far` beside the rules

- **Nothing old is ever shown.** The name of a file says from which houses it was made. Run the command again after a change: it makes only the parts that changed, and takes away those that nobody needs. Several worlds in one folder keep theirs.
- A part without a file, with a damaged one, or with a picture that the limit of memory made less fine is made by the game, as before. `tools/bit GAME report` counts them.
- To keep the files of a game with its own `Plots`, or with another `Form`, call `quarters.write(plots, form, folder)` in a small program, as [the one for the ways of `pilgrim`](../examples/pilgrim/ways/main.blood).
- The files can be made again at any time, so leave them out of the repository. `suburb` does.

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
| `look` | The material of the houses near by. With a `picture`, far parts have it too, see [below](#pictures-on-the-walls) |

`me.homes.count(0)` says how many houses are in the picture, 1 the blocks, 2 the districts. `me.homes.change(mut app, town)` takes another world after somebody changed the rules: houses that are the same stay.

It is cheap enough for a town that grows each second, as [`balsa`](../examples/balsa/balsa.blood) does. A new house near by is there in the same turn. A far block, district or skyline of which something changed
stays in the picture as it was until another thread made it again, and only those that are seen are made again. The numbers of the houses may change from one world to the next: a house is known by its place, its room and its `print`, so give it another `print` when it looks different.

## Pictures on the walls

```blood
let look = bloodbit.Standard { picture: app.texture("bricks.png"), orm: app.texture("bricks_orm.png"), repeat: .{ x: 0.5, y: 0.5 } }
quarters.Quarters.new(mut app, street, quarters.Form { look })          // `shape` of your `Plots` gives the corners their `uv`
```

The colour of a corner and the picture are multiplied, near by and far away. Bricks go into the picture of a block as far as its texels show them, and farther away the wall has their mean colour. The far form takes the same smaller copies of the picture that the card shows near by, so a wall keeps its colour when a block becomes houses.
It costs no memory more, but each far part takes about three times as long to make, which a [finished game](#far-parts-in-files) does not do. `tools/bit suburb.cases open` shows a street of bricks. For files of your own, give `quarters.write` the pixels too: `quarters.write(street, form, folder, [], app.texels(look.picture))`.

## Ask it

```text
$ tools/bit suburb press G wait 8 "quarters size"
in parts   103 of 1178 houses (199 there, 25.3 MB, 243 came, 44 went), 153 of 170 blocks (170 there, 24.0 MB, 170 came, 0 went), ..
           260222 triangles, 55.4 MB on the card, 0 on their way
rooms      1 of 4 houses with their rooms are in the picture (1.4 MB, 4 came, 0 went)
$ tools/bit suburb "quarters late"
nothing came too late
```

`tools/bit suburb report` has the same lines with its times, and names `houses`, `rooms` and `far houses` among what holds the memory. A package of your own adds such lines with `Part.report`.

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
- `walls` gives the bodies for `carry`, `doors` the doors that stand in their holes, and `signs` the words outside.
- `rooms` gives the inside: a shape without doors and glass, the glass, the windows through which one looks in, lamps, sounds and a `ways.Map`. `quarters.room_pane` puts a pane with a painted room into a shape.

## Limits

- A far part has only the colours of the pictures. Bumps are gone there, and shade, roughness, metal and glow (`orm`, `glow`) are one mean for all walls.
- All houses share one `look`. The faces of `Simple.plain` get the mean colour that the picture has at their `uv`, or that of the whole picture when they have none.
- The [rules of `layout`](layout.md) give walls no `uv`, so a picture on them needs your own `Plots`.
- Without files the far parts are made from the rules while the game loads: about 1.5 ms of one thread for a house, and the rooms of one with their ways 18 ms (Intel Xeon at 2.3 GHz, `blood bench packages/layout/parts_bench.blood`). The first picture waits for what it needs.
- Without `scene.many_lamps = true` in `start` the lamps in rooms have no shadows, and only the first 64 lamps shine. With it 4 of them have one, and 8 with `scene.lamp_pictures = 48`: those that count most for the camera, the lamp of its own room first. The light of the others stays in the `room` of their `quarters.Lamp`, a box in the numbers of the house, and falls through no door ([drawing.md](drawing.md#lamps-that-know-their-room)). `layout` gives each room its box. Glass throws no shadow. `shadow: false` in a `quarters.Lamp` leaves one out.
- Bodies of the game that lie in a house, and who lives there, are the work of the game: the package `records` keeps what somebody changed.
- A saved game does not hold the city. `start` makes it again, as it does with `land.Tiles`.
- A browser has one thread. It makes the parts between its pictures, so there a fast ride shows simple forms for longer.
- The pictures above come from a program that draws on the processor. An RTX 3070 paints the same rooms, compared by eye, and needs 0.7 ms of the card for the ride through the city at 1280 x 720.
