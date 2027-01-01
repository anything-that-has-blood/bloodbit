# Flight from the forces on each part

The optional package `flight` cuts each wing into strips and asks the air for the force on every one of them, many times in a second. So an aircraft climbs, stalls, spins and glides because of its form and its weight, and no rule says that it should. What an aircraft is stands in a text file.

For aeroplanes that only have to look right beside cars and boats, take [`rides`](rides.md): fewer numbers, and it cannot stall in a wrong moment. Take `flight` when flying is the game.

[`airmail`](../examples/airmail/airmail.blood) is a whole game with it: letters for five islands, four aircraft, a switch for each help, and cases for the sandbox.

![A light aircraft flies low over the sea to an island with a landing strip, below a large red sun](pictures/airmail.png)

```blood
struct Post { space: bump.Space, fleet: flight.Fleet, beat: bloodbit.Steady = bloodbit.Steady {}, .. }

for name in ["throttle", "pitch", "roll", "yaw", "brake"] { app.lever(name) }          // in `start`: keys, gamepads, sticks, fingers
let fleet = flight.Fleet.of(app.content("flight"))                                     // assets/flight.toml, a copy of examples/airmail/hangar.toml
let mine = fleet.add(mut space, "trainer", at, turn: turn, speed: 40.0)                // without `speed` it stands on its wheels at `at`

fn parts(mut me: Post, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.fleet, mut app) }

me.fleet.all[mine].stick = flight.stick_of(app)                                        // in `turn`: what the player wants
for _ in 0..me.beat.steps(app.seconds) {
    me.fleet.step(mut me.space, app.scene.wind, me.beat.each, { at => flight.Ground.GRASS })
    me.space.step(me.beat.each)
}
let (place, turn) = me.fleet.between(me.space, mine, me.beat.between())                // for the camera
me.sight.show(mut app, me.fleet, me.space, me.beat.between())                           // `sight: flight.Sight`: the picture and the sound of all aircraft
```

- **Units**: metres, kilograms, newtons, and degrees in the file. The front looks along -z, and `at` is on the ground below the aircraft.
- **Step both with the same seconds**, 60 times in a second. The same stick gives the same flight on all systems, also after a save.
- `fleet.all[mine]` has what a dial shows: `speed` through the air, `dial` (what a true dial shows, less in thin air), `angle` and `slip` of the air, `climb`, `high` above the ground, `carries` (how many times its weight the wings carry), `stalled` (the part of the wing), `motors`, `feet`.
- `fleet.place(mut space, mine, at, turn: turn, speed: 40.0)` puts it somewhere else, `fleet.remove(mut space, mine)` takes it out.
- A flight that begins in the air: `app.put_lever("throttle", 0.6)` puts the gas where it shall be, or the first turn takes it away.

## What the air does

- **Wings**: each strip feels the way of the air where it is: the flight, the turning of the aircraft, the wind there, the stream behind the propeller, and what the other wings pull down. When one half stalls first, it drops, and with the pedals held that becomes a spin.
- **Flaps and rudders** are parts of a strip. They give lift, cost drag and turn the nose, as thin wings do in theory.
- **Propellers** are wings that turn: five places on each blade at four places of the round. The turning force on the aircraft, the pull to the left while the nose is high, the stream over the tail, the brake of a dead motor and the force of a gyroscope come from there.
- **Jets** need seconds from idle to full, push less when they fly fast, more so the more air goes round their fire (`bypass`), and less high up, above 11,000 m as fast as the air gets thin.
- **Near the ground** a wing carries more and pays less for it, so an aircraft that comes in too fast floats along the runway.
- **Thin air**: the standard air of ICAO, colder and thinner with the height. `fleet.air.sea` says how high the sea is in the world, `fleet.air.warmer` makes a hot day. Motors lose power in it.
- **The body** takes speed, is pushed from the side, and wants to turn across, which the tail must hold.
- **Wheels** have springs, brakes and tyres that slide on what `ground` says: `flight.Ground.ROAD`, `GRASS`, `WET`, `ICE`, or `.{ grip: 0.3, drag: 0.1 }`.
- **Floats** swim as deep as Archimedes says. With gas they climb over their own wave and glide on the step, and the water holds them back until the wings carry. `fleet.water = .Some(0.0)` says how high the water is.
- **Wind**: `app.scene.wind` goes to each strip, so a gust can lift one half of the wing, and a wind from the side turns the nose. Rising air is a `bump.Draught` with a `way` up.

## The picture and the sound

`flight.Sight` builds each aircraft from its numbers: wings with rudders and flaps that move, wheels on their springs, floats, blades that become a disc. The motor, the wind, the rumble of a stall and the chirp of the tyres come from code too.

- `[craft.NAME.look]` has the `colour` and the `trim`. `hull` and `glass` are rings from the nose to the tail, `{ at = 0.9, y = 1.2, wide = 1.1, high = 1.0, square = 0.5 }`, and `rod` is a strut that both sides get. Without rings the body is as large as its `trunk`.
- `model = "PATH"` takes a model of yours in place of all this. Its parts do not move by themselves: `sight.node(mine)` gives the node of the aircraft.
- `flight.Sight { paint: mine, glass: mine }` takes materials of the game, as [`airmail`](../examples/airmail/poster.blood) does for its flat inks. The colour comes to them as `COLOR`.
- `sight.forces = .Some(4.0)` draws the force on each part as an arrow, one metre for 4 newtons on each kilogram of the aircraft: blue for wings, yellow for motors, green for wheels and floats, red where the wing has stalled.
- After a change of the file: `if app.renew(FILE, mut me.fleet.hangar) { me.fleet.renew(); me.sight.renew(mut app) }`.

## Helps for the player

Each is a switch of `fleet.all[mine].helps`, and all are on at first. They move the same stick and pedals as the player, and bend no rule of the air. `flight.Helps.NONE` is the bare aircraft.

| Help | What it does |
| --- | --- |
| `level` | The stick says how far it leans and how steep it climbs. Let it go, and the aircraft flies level. Near the ground it comes down gently. On the water with gas it holds the nose where the floats glide best |
| `stall` | Never lets the wings come near the angle where they stall |
| `turns` | Moves the pedals in turns, and holds the way on the runway against the turning of the propeller. After a landing with wind from the side it keeps the way that the wheels came |
| `flaps` | Takes the flaps out and in by the speed |

## A craft in the file

`tools/bit api Craft`, `api Wing`, `api Foil`, `api Flap`, `api Motor` and `api Leg` list all fields with their first values. [`hangar.toml`](../examples/airmail/hangar.toml) is one to copy.

| Part | What it says |
| --- | --- |
| `weight`, `middle`, `swings` | kilograms without loads, where the middle of that is, and how hard it is to turn nose up, aside and round |
| `[[craft.NAME.wing]]` | `at` (the front quarter), `span`, `deep`, `end`, `sweep`, `lean`, `set`, `twist`, `upright` for a fin, `strips`, its `foil` and its `flap` |
| `foil` | `zero` (degrees without lift), `slope`, `most`, `soft` (how sudden the stall is), `drag`: from any table of wings |
| `flap` | `moves` (`Pitch`, `Roll`, `Yaw`, `Flaps`, `Brakes`), `from` and `to` along the wing, its `part` of the depth, degrees `down` and `up` |
| `trunk`, `motor`, `leg`, `float`, `load` | the body, propellers or jets, the wheels and skids, floats, and what it carries. A load with `fuel = true` is what the motors burn |
| `look` | its picture: [colours, rings and rods](#the-picture-and-the-sound) |
| `says` | what books say about it. A test flight measures the same |

The loads change in the game: `fleet.all[mine].loads[1] = 80.0`. The aircraft gets lighter or its nose heavier at once.

## For agents

```sh
tools/bit GAME flight list          # one line for each aircraft
tools/bit GAME flight 0             # the force of each part now, how it turns the aircraft, and what is stalled
tools/bit GAME flight why 0         # why it fell: too slow, too much pull, a spin, no fuel, a blow
tools/bit GAME flight fly trainer   # a test flight: the lowest speed, climb, top speed, glide and the ways on the runway beside `says`
```

- **A new aircraft**: take the numbers of a book into `says`, the form from a drawing with three views, then change `most`, `drag` and `pitch` of the propeller until `flight fly` says that no number is more than 10 percent away.
- **A weight too far back** is a fault that `tools/bit` tells at the start: such an aircraft turns over by itself.
- `sight.forces` draws them in a `look`, and `fleet.all[mine].forces` has the numbers for the game itself.
- `tools/bit airmail.cases level spin wait 9 look` shows one of its cases: `stall`, `spin`, `crosswind`, `bounce`, `water`, `gusts` and `rudders`.

## Beside true aircraft

The four ready kinds have the form and the numbers of true aircraft. Tests fly each of them in still air at the sea, with the weight that stands there, and none of these numbers may be more than 10 percent away:

| | `trainer`: Cessna 172S, 1,157 kg | `glider`: Schleicher ASK 21, one person, 470 kg | `jet`: Aero L-39C, 4,300 kg | `floater`: Cessna 172M on floats, 1,006 kg |
| --- | --- | --- | --- | --- |
| Lowest speed | 27.3 m/s, here 26.7 | 18.1 m/s, here 17.7 | 51.2 m/s, here 50.1 | |
| The same with flaps | 24.7 m/s, here 24.2 | | 41.3 m/s, here 41.9 | 22.6 m/s, here 22.4 |
| Climb | 3.7 m/s, here 3.6 | | 22 m/s, here 22.5 | 3.6 m/s, here 3.4 |
| Top speed | 64.8 m/s, here 64.2 | | 194 m/s, here 193 | 52 m/s, here 53.3 |
| Best glide | 9 to 1, here 9.2 | 34 to 1, here 34.7 | 10 to 1, here 10.5 | |
| Ceiling | 4,267 m, here 4,129 | | 11,500 m, here 11,244 | |
| Slowest way down | | 0.65 m/s, here 0.6 | | |
| Until it flies | 293 m, here 273 | | 480 m, here 507 | 493 m of water, here 525 |
| Until it stands | 175 m, here 173 | | 600 m, here 643 | 179 m of water, here 190 |

More tests beside numbers: the trainer cruises in 2,590 m at 124 knots, the jet makes 750 km/h in 5,000 m and climbs 10.8 m/s in 6,000 m, and the propeller of the trainer turns 2,300 to 2,400 times a minute at rest.

A ceiling is the height where an aircraft still climbs 0.5 m/s. That of the jet holds only as its handbook flies it: it takes off with 4,300 kg, holds 500 km/h through the air (72.8 m/s on the dial at the top), and above 10,000 m its motor may only have the push that it can keep for hours, 1,500 of 1,720 kg. `ceiling_at` and `ceiling_gas` in `says` are these numbers. On the way up of 40 minutes it burns about 290 kg: our estimate from the push in the handbook and the 59 to 80 kg of fuel for a kilonewton in an hour, and it stands in `ceiling_weight`.

Not as good high up: with its full push the jet climbs 3.8 m/s in 10,000 m and the handbook says 3.4. Its top speed there is 691 km/h in place of 737.

Where the numbers are from:

- **Cessna 172S**: Cessna, *Pilot's Operating Handbook, Skyhawk SP, Model 172S*, the pages about performance. The propeller at rest: the type certificate data sheet EA-9705 of Brazil, which gives a range. How strongly it comes back by itself, and how hard it is to turn: J. Roskam, *Airplane Flight Dynamics and Automatic Flight Controls*, the table for this aircraft. A test holds it in a stream of air and compares ten of them: those of the nose stay within 20 percent, those of a slip and a turn within 45.
- **ASK 21**: *Jane's All the World's Aircraft 1988-89*. The book gives the glide for 600 kg at 90 km/h. With 470 kg the same angle comes at the root of the weights, 80 km/h.
- **L-39C**: the [page of Aero Vodochody](https://aero.cz/en/l-39-albatros) about it, and 16.87 kN and a bypass of 2 for its motor AI-25TL. The lowest speeds, the glide, the climb high up, the ceiling with its conditions and the speed for the start: the flight manual (Moscow, 1988), as the [handbook of DCS: L-39](https://www.digitalcombatsimulator.com/upload/iblock/5b8/DCS_L-39_Flight_Manual_EN.pdf) gives it on its pages 90 and 279 to 285. Its lowest speeds are for 4,100 kg and grow here with the root of the weight. How hard it is to turn is an estimate from its length and its weight.
- **172M on floats**: the page of the Cardinal Flyers about it. The form of the floats is a guess from their size: each carries 1.8 times the weight, as the rule asks for both.
- **The wing**: I. Abbott and A. von Doenhoff, *Theory of Wing Sections*: NACA 2412 has no lift at -2.1 degrees and the most at 16. Behind the stall: S. Hoerner, *Fluid-Dynamic Drag*, a plate across the wind.
- **Flaps**: H. Glauert, the theory of thin wings. A quarter of the depth counts as 61 percent of its angle. **Near the ground**: B. McCormick, *Aerodynamics, Aeronautics and Flight Mechanics*.
- **Jets in a fast flight**: M. Bartel and T. Young, *Simplified Thrust and Fuel Consumption Models for Modern Two-Shaft Turbofan Engines*. They measured motors with a bypass from 3 to 9. At Mach 0.4 a bypass of 2 agrees within 4 percent with D. Poll and U. Schumann, *A simple model for the estimation of turbofan engine performance*.
- **Motors in thin air**: the formula of Gagg and Farrar. The best that a propeller can do: Rankine and Froude, the law of momentum. **The air**: ICAO, the standard atmosphere. **Floats**: H. Wagner, the water that a wedge takes along.

The drag of the bodies and of the water, the most lift of the wings, how evenly the lift lies on that of the jet, and the brakes are set so that the aircraft fly their book. The rest follows from their form.

What it leaves out: wings that bend, wheels that fold away, waves, ice, the shocks of the air near the speed of sound, and helicopters. For those with a rotor take `rides`.
