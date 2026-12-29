# Things to drive, fly and sail

The optional package `rides` moves cars, lorries with trailers, bikes, tanks, aeroplanes, helicopters and boats. A ride is a body with weight in a space of [`bump`](bump.md), so it hits, pushes and falls as all else there. What a kind is like stands as a few numbers in a text file. [`examples/rally`](../examples/rally/rally.blood) is a race on a round track in the hills.

```blood
struct Race { space: bump.Space, rides: rides.Rides, sight: rides.Sight = rides.Sight {}, beat: bloodbit.Steady = bloodbit.Steady {}, .. }

for name in ["steer", "gas", "brake", "handbrake"] { app.lever(name) }          // in `start`: keys, gamepads, wheels, fingers
let all = rides.Rides.of(app.content("rides"))                                  // assets/rides.toml, a copy of examples/rally/rides.toml
let car = all.add(mut space, "hatch", at, turn)                                 // `at` is the ground below it

fn parts(mut me: Race, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.rides, mut app) }

me.rides.all[car].wish = rides.wish_of(app)                                     // in `turn`: what the player wants
for _ in 0..me.beat.steps(app.seconds) {
    me.rides.step(mut me.space, me.beat.each, { at => ground_under(at) })       // springs, motor, tyres, wings, water
    me.space.step(me.beat.each)
}
me.sight.show(mut app, me.rides, me.space, me.beat.between())                   // bodies, wheels, dust, marks and sounds
```

- **The front looks along -z**, as all fronts of the engine, and a steering of more than 0 goes to the right. `at` is on the ground.
- **Step both with the same seconds**, 60 times in a second. The same wishes give the same drive on all systems.
- `{ at => number }` says which ground is there: `rides.ground("grass")` gives the number for a name. With one ground everywhere it is `{ _ => road }`.
- `rides.between(space, car, part)` gives the place and the turn for a camera, `rides.speed` of `all[car]` is in metres a second.
- `rides.right(mut space, car, at, ahead)` stands it on its wheels somewhere, and `rides.remove(mut space, car)` takes it out.

## The numbers of a kind

`tools/bit api Kind` lists all fields with their first values. These change most:

| Field | What it does |
| --- | --- |
| `weight`, `size`, `low` | kilograms, the box of the body, and how far it is above the ground |
| `middle`, `ahead` | how high the middle of the weight is, and how far before the middle. High and narrow turns over |
| `axle` | a list from front to rear: `at`, `wide` (0 is one wheel in the middle), `radius`, `steers`, `drives`, `hand`, `grip` |
| `spring`, `damper`, `travel`, `stiff` | how often it swings in a second, how fast that ends, how far a wheel goes up, and how much an axle holds it level |
| `motor` | `power` in kilowatts, `idle` and `most` turns, `gears`, `back`, `last`, `shift` |
| `lock`, `quick` | how far the front wheels turn, in degrees, and how fast |
| `grip`, `slide`, `brake` | what the tyres hold as a part of the weight, what is left while they slide, and how hard it brakes |
| `drag`, `wing` | what the air takes, and how hard it presses the ride down |
| `look` | `style`, `colour`, `trim`, or `model` for a file of your own |

Ready kinds: `hatch`, `coupe`, `racer`, `kart`, `lorry`, `bike`, `trailer`, `wagon`, `tank`, `plane`, `copter`, `boat`. Ready grounds: `road`, `grass`, `dirt`, `sand`, `ice`. Measured on a flat road, with all helps:

| Kind | 0 to 100 km/h | Fastest | From 100 km/h to 0 | Hardest bend |
| --- | --- | --- | --- | --- |
| `hatch` | 9.8 s | 177 km/h | 40 m | 0.97 of its weight |
| `lorry` | 22.9 s | 120 km/h | 54 m | 0.79 |
| `racer` | 2.5 s | 270 km/h | 23 m | 1.76 |
| `kart` | | 87 km/h | 14 m from 72 km/h | 1.44 |
| `bike` | 4.0 s | 202 km/h | 46 m | 0.8, it leans 45 degrees |

- **Lorry with a trailer**: `rides.hang(mut space, lorry, wagon)` puts the wagon behind it and gives the link. `space.cut(link)` takes it off, and with `strong` in newtons it breaks by itself.
- **Bike**: it leans as far as the bend asks. A hard hit throws it down (`down`), and `right` stands it up again.
- **Tank**: gas and brake drive it ahead and back, and the steering turns it where it stands.
- **Aeroplane**: gas, and the levers `pitch`, `roll` and `yaw`. It needs its `stall` speed to rise.
- **Helicopter**: gas is up and the brake is down. With neither it stays at its height. `pitch` and `roll` lean it, and it flies there.
- **Boat**: the game says how high the water is: `rides.water = .Some(0.0)`.

## Helps for the player

`all[car].helps` has a switch for each. All are on at first, and `Helps.NONE` has none.

| Help | With it | Without it |
| --- | --- | --- |
| `gears` | the gears change by themselves, and the brake drives back when it stands | `wish.gear` is 1 or -1 for a gear up or down |
| `soft` | the wheels turn less far at high speed | full steering makes it slide |
| `grip` | no wheel spins or locks, and it goes where it is steered | gas and brake take grip from the bend |
| `lands` | it is level in the air, lands on its wheels, and stands up when it lies on its roof. An aeroplane does not fall from the sky | it lies until `right` |

The line to drive on is `me.sight.line(me.rides, course, car, along)` before `show`: green is gas, yellow is wait, red is brake. Give each help to the player as a check box: `app.option("grip", "Help: no wheel spins or slides")`, and ask `app.chosen("grip")`.

## Drivers of the computer

```blood
let course = rides.course(curve, 5.0)                          // a closed `build.curve`, and half of the road
let drivers = [rides.Driver { ride: other, skill: 0.85 }]      // 0.7 is careful, 0.95 is hard to beat
me.rides.drive(me.space, me.course, mut me.drivers, seconds)   // in each step, before `rides.step`
```

`course` finds the fast line: wide into a bend, near its inside, and wide out of it. A driver brakes in time for the bends that come, goes past a slower one on the side with room, keeps behind it when there is none, and drives back when it stands before a wall. `driver.place` and `driver.rounds` tell where it is.

## What an agent can ask

    tools/bit rally hold Up 5 "rides 0"          # each wheel: what it carries, how much of its grip it needs, how it slides, on which ground
    tools/bit rally "rides why 0"                # why it turned over: speed, push aside, what tips it, a hit or a step
    tools/bit rally "rides list"                 # one line for each ride
    tools/bit rally feel hold Up 3               # how the picture and the car go

`asks` beyond 1 means that a wheel slides. A ride turns over when the push aside is more than half of its width through the height of its weight: lower `middle`, a wider axle or less `grip` helps.

## What it costs and what it does not do

- Rides that rest sleep and cost nothing.
- `show` draws the ready bodies from code. They have no pictures and no files. `look = { model = "assets/van.model" }` takes a model whose front looks along -z and that stands on y = 0; its wheels still come from `axle`.
- Dust, marks and sounds are only for rides within `sight.near` metres of the camera. `dust`, `marks`, `sounds` and `lamps` of the sight are switches.
- **To keep a drive**: `rides.Rides` and `bump.Space` are plain data with `papers.Kept`, and go on in the same way after they are read. Give `rides.garage` again after that.
- There is no water that flows, no wind and no clutch.
