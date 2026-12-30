# A living town

The optional package `bustle` joins the people of [`folk`](folk.md), the traffic of [`roads`](roads.md) and the cars of [`rides`](rides.md). A car or a person is one thing with more than one form, and changes it by itself:

![Somebody crosses the street before the yellow car of the player, and others wait at the corners](pictures/crosstown.png)

| A car | When | What it costs |
| --- | --- | --- |
| a number on a lane | nobody is near | a few numbers, ten times in a second |
| the same with a box in the space | a player is nearer than `near` | a box that is carried along |
| a body with wheels and weight | something with weight is about to touch it, or a player gets in | as a car of `rides` |
| a thing that stands | it is parked, or nobody can drive it any more | nothing, or a box |

| A person | When | What it costs |
| --- | --- | --- |
| an entry in the list of `folk` | nobody is near | almost nothing |
| somebody who walks, waits at the kerb and is afraid | a player is nearer than `near` of `[person]` | a walker of `folk` |
| a body that falls | a car or a push hits them | a body in the space, in the picture a doll that tries to keep its balance |
| somebody in a car | they got in | nothing: the car has them as its driver |

Place, speed, colour, damage, tyres and driver stay the same. After a hit the driver brakes, waits until the fright is over, and drives back to the lane. Others wait, let each other through on the free side, or turn back. A car that is a number again keeps its dents. Who was thrown down gets up again, or lies there with more than half of `hurt`. [`examples/crosstown`](../examples/crosstown/crosstown.blood) shows it.

```blood
struct Game { town: bustle.Town, sight: bustle.Sight = bustle.Sight {}, beat: bloodbit.Steady = bloodbit.Steady {}, .. }

let town = bustle.Town.of(app.content("town.toml"))                 // in `start`
let _ = town.net.lay(0, [a, b], { x, z => 0.0 })                    // the roads, as in roads.md
town.find_ways()                                                    // gives them to the districts, again after each change
let _ = town.space.add(.Box { size }, at)                           // the ground and the houses
me.sight.cast = .Some(bustle.Cast { model: "people.model", looks })  // the figures of its people
fn parts(...) { call.part(mut me.town, mut app) }                   // tools/bit can ask

me.town.players[0].at = me.hero.at.vec3()                           // in each turn. For a player who drives the town does it
me.town.players[0].looks = me.view.turned().apply(geo.Vec3.FORWARD) // where nobody looks, cars may come and go
for _ in 0..me.beat.steps(app.seconds) { me.town.step() }           // 60 steps in a second
me.sight.show(mut app, me.town, me.beat.between())
me.town.remember(mut me.world)                                      // when some of them shall be remembered: see below
```

## The file

```toml
[most]
cars = 200            # so many at once, in all districts together, with those at the kerbs
people = 320
bodies = 12           # so many cars with weight and people who fall. The calm one that is the farthest away gives way first
walkers = 90          # so many people on their feet near the players. With more, `near` gets less by itself
known = 20            # so many who matter to a player stay in the streets for it

[car]
kinds = ["hatch 5", "coupe 2", "van 1"]     # names of the garage, and how often
near = 70             # metres from a player in which a car can be touched
sight = 110           # farther away nobody sees how a car comes or goes. Nearer it happens only behind the back
shock = 6             # seconds until a driver goes on after a hit
wreck = 40            # seconds until a wreck goes, when nobody looks
road = "road"         # the grounds of the garage
beside = "paving"
loud = 4              # a hit faster than this is heard as a crash
crime = "theft"       # what `folk` calls it when a player takes the car of somebody

[person]
near = 80
falls = 2.5           # a push faster than this throws somebody down
hurt = 0.06           # and hurts so much for each metre a second, of 1
runs = 3.8

[district.old_town]
at = [0, 0, 0]
reach = 200
cars = ["0 10", "8 90", "20 60"]            # how many at which hour, evenly between two lines
people = ["0 10", "7 300", "23 40"]
parked = ["0 90", "8 40"]                     # at the kerbs, where `edge` of the way has 2 metres or more
group = ""                                  # and `day`: names of folk.md, for people with deeds and hours. Without them they stroll

[alarm.shot]          # also blast, fire, crash, hurt and theft, which the town knows without a word here
reach = 60
runs = 8              # of 10 people who hear it 8 run, one stops and one calls for help
stops = 1
calls = 1             # also `looks` and `films`
cars = "turn"         # cars that come nearer `turn` back, or `wait`
seconds = 25

[ways.kind.street]    # as in roads.md
[garage.ride.hatch]   # as in rides.md
[people.day.day]      # as in folk.md. The clock of the town is the one of its people: `town.folk.set_pace(0.02)`
```

When all districts together want more than `most`, each gets its part of it. Cars that the game puts there by hand count too, but are never refused.

## In the game

- `town.car_near(at)` is the car that a player can get into, `town.take_car(0, id)` puts them into it, and `players[0].wish` is what they do with it (`rides.wish_of(app)`). `town.leave_car(0)` lets it stand and gives the place beside the door.
- When somebody sits in it, they are put out, run away, and those who see it know the `crime` as in [folk.md](folk.md). The owner of a parked car remembers it too.
- `town.alarm("shot", at)` tells the town what happened there. It calls `crash`, `hurt`, `fire`, `blast` and `theft` by itself. An alarm of your own is a new `[alarm.NAME]`.
- `town.fall(who, speed)` pushes a person, who sways or falls. `town.fetch(who, id)` gives them a car and sends them to it. `town.get_in(who, id)` and `town.get_out(i)` put people into cars and out of them by hand. By themselves they park at the kerb, walk away, come back over the pavements and drive away.
- Who films or calls holds a telephone. `Cast.phones` false leaves it out, for a town of an older time. `Cast.groups = [("watch", uniform)]` gives all of a group of `folk` a look of their own.
- `town.add_spot(at, ahead)` is one more place to park, for a yard. `town.route(a, b)` is a way over pavements and crossings.
- `town.send(from, to, kind, colour)` and `town.park(kind, colour, at, ahead)` put cars there by hand. A car with a `name` never goes by itself.
- `town.lead(id, to, end)` sends the driver of a car to a place. There it goes on by chance, waits (`.Waits`) or leaves the town (`.Leaves`). `town.send_on(id)` gives it another goal by chance, when the way is shut.
- `town.ram(id, .Some(place))` in each step makes a body of a car, whose driver leaves the lane and drives at the place with all force: a car of the police behind somebody who flees. With `.None` they find back to the road. It is false when the car does not drive any more.
- `town.stand(id, at, ahead)` lets a car stand anywhere with its driver, such as across a road, and `town.take_away(id, why)` takes it out at once. [`examples/dragnet`](../examples/dragnet/dragnet.blood) does all four with the police of [`hunt`](hunt.md), by the package `patrol`.
- `town.rush(id, true)` gives a car a siren, see [roads.md](roads.md). `town.let_out(i, group, day)` lets somebody get out who sat beside the driver, and `town.let_in(who)` takes them out of the streets again.
- `town.things` has more that stands on the roads, such as a fence.
- `town.weigh(i)` gives weight to a car at once, for example before a blast: `town.rides.blast(...)` then finds it. `town.push(i, speed)` also throws it.
- `town.unseen(at)` says whether something can come or go at a place.

## Who is remembered

Somebody who was driven over by a player, or whose car a player took, matters. So does everybody for whom the game calls `town.matters(who, "gave the player a key")` or `town.car_matters(id, why)`. They do not go for the limit. With `town.remember(mut world)` in each turn they are things of [`records`](records.md), of the kinds `townsman` and `car`: they keep their look, their name, what happened and why, go home when they are hurt, and walk in the same streets again half a day later. All others may be forgotten.

A town is saved as other rules are, see [saving.md](saving.md): the roads and the text of the file come from the game of today.

## For agents

```sh
tools/bit crosstown "bustle all"           # how many cars have which form, and what each district wants at this hour
tools/bit crosstown "bustle near 0 40"     # who is there and why: the form, the driver, who wanted them, what they wait for
tools/bit crosstown "bustle car 12"
tools/bit crosstown "bustle person 40"     # their form, what they answer to, whose car they have, and why they are here
tools/bit crosstown "bustle gone"          # what the hour and the limit took away
tools/bit crosstown "bustle jams"          # who waits longer than a minute
```

`tools/bit GAME check` tells names and hours in the file that do not belong together.

## Good to know

- All rules run on the processor, without a picture, and give the same result on each computer. `bustle.Town` can be the state of a match of [`peers`](peers.md): a test of `crosstown` plays with two computers and lost messages.
- With 200 cars, 300 people and one player a second of the town, 60 steps, takes 4 to 5 ms on one thread of an Intel Xeon at 2.30 GHz, so a step less than 0.1 ms, and a copy of the whole town 0.16 ms (`blood bench packages/bustle/town_bench.blood`, on a computer that was busy).
- The rules never ask for a doll: a person who falls is one body for them, and the doll of the picture follows it.
- An RTX 3070 paints `crosstown` as in the picture above and needs 3.0 ms for a frame at 1280 x 720 with 180 cars and 300 people, 2.2 ms of it for the shadow of the sun.
- A car gets its weight a moment before the touch, so the first hit already bends it.
- Streets that are full, with a wreck on a crossing, can block each other: fewer cars, or `wreck` with fewer seconds, helps.
