# A living town

The optional package `bustle` joins the traffic of [`roads`](roads.md) and the cars of [`rides`](rides.md). A car is one thing with more than one form, and changes it by itself:

![A street with cars that wait at a light, and the yellow car of the player behind them](pictures/crosstown.png)

| Form | When | What it costs |
| --- | --- | --- |
| a number on a lane | nobody is near | a few numbers, ten times in a second |
| the same with a box in the space | a player is nearer than `near` | a box that is carried along |
| a body with wheels and weight | something with weight is about to touch it, or a player gets in | as a car of `rides` |
| a thing that stands | it is parked, or nobody can drive it any more | nothing, or a box |

Place, speed, colour, damage, tyres and driver stay the same. After a hit the driver brakes, waits until the fright is over, and drives back to the lane. Others wait, let each other through on the free side, or turn back. A car that is a number again keeps its dents. [`examples/crosstown`](../examples/crosstown/crosstown.blood) shows it.

```blood
struct Game { town: bustle.Town, sight: bustle.Sight = bustle.Sight {}, beat: bloodbit.Steady = bloodbit.Steady {}, .. }

let town = bustle.Town.of(app.content("town.toml"))                 // in `start`
let _ = town.net.lay(0, [a, b], { x, z => 0.0 })                    // the roads, as in roads.md
town.find_ways()                                                    // gives them to the districts, again after each change
let _ = town.space.add(.Box { size }, at)                           // the ground and the houses
fn parts(...) { call.part(mut me.town, mut app) }                   // tools/bit can ask

me.town.players[0].at = me.hero.at.vec3()                           // in each turn. For a player who drives the town does it
me.town.players[0].looks = me.view.turned().apply(geo.Vec3.FORWARD) // where nobody looks, cars may come and go
for _ in 0..me.beat.steps(app.seconds) { me.town.step() }           // 60 steps in a second
me.sight.show(mut app, me.town, me.beat.between())
```

## The file

```toml
[most]
cars = 200            # so many at once, in all districts together
bodies = 10           # so many with weight. The calm one that is the farthest away gives way first

[car]
kinds = ["hatch 5", "coupe 2", "van 1"]     # names of the garage, and how often
near = 70             # metres from a player in which a car can be touched
sight = 110           # farther away nobody sees how a car comes or goes. Nearer it happens only behind the back
shock = 6             # seconds until a driver goes on after a hit
wreck = 40            # seconds until a wreck goes, when nobody looks
road = "road"         # the grounds of the garage
beside = "paving"

[district.old_town]
at = [0, 0, 0]
reach = 200
cars = ["0 10", "8 90", "20 60"]            # how many at which hour, evenly between two lines

[ways.kind.street]    # as in roads.md
[garage.ride.hatch]   # as in rides.md
[people.day.day]      # as in folk.md. The clock of the town is the one of its people: `town.folk.set_pace(0.02)`
```

When all districts together want more than `most`, each gets its part of it.

## In the game

- `town.take_car(0, id)` puts a player into a car, and `players[0].wish` is what they do with it (`rides.wish_of(app)`). `town.leave_car(0)` lets it stand.
- `town.send(from, to, kind, colour)` and `town.park(kind, colour, at, ahead)` put cars there by hand. A car with a `name` never goes by itself.
- `town.things` has more that stands on the roads, such as a fence.
- `town.weigh(i)` gives weight to a car at once, for example before a blast: `town.rides.blast(...)` then finds it. `town.push(i, speed)` also throws it.
- `town.unseen(at)` says whether something can come or go at a place.

## For agents

```sh
tools/bit crosstown "bustle all"           # how many cars have which form, and what each district wants at this hour
tools/bit crosstown "bustle near 0 40"     # who is there and why: the form, the driver, who wanted them, what they wait for
tools/bit crosstown "bustle car 12"
tools/bit crosstown "bustle gone"          # what the hour and the limit took away
tools/bit crosstown "bustle jams"          # who waits longer than a minute
```

`tools/bit GAME check` tells names and hours in the file that do not belong together.

## Good to know

- All rules run on the processor, without a picture, and give the same result on each computer.
- A car gets its weight a moment before the touch, so the first hit already bends it.
- Streets that are full, with a wreck on a crossing, can block each other: fewer cars, or `wreck` with fewer seconds, helps.
