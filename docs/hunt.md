# A search: who saw what, and where they look

The optional package `hunt` lets guards look for somebody, in a village, a castle or a city. A witness knows only what they could see, a guard knows only what they saw or heard, and each guard acts by that. So another coat behind a house helps, and a circle on the map does not exist.
In [`examples/thorp`](../examples/thorp/thorp.blood) two guards of a village look for the thief of a cup by [their file](../examples/thorp/watch.toml). [`examples/dragnet`](../examples/dragnet/dragnet.blood) is a town at night: the police look for a red car or for you, on foot and in a car, with roadblocks, cars that ram and a helicopter.

![A car of the police stands between two bars across a street at night, a red car comes towards it, and a second car of the police drives behind the bars](pictures/dragnet.png)

```blood
hunt: hunt.Hunt                                                              // a field of the game; `call.part(mut me.hunt, mut app)` in `parts`

let guards = hunt.Hunt.read(mut app, "watch")                                // in `start`: assets/watch.toml
guards.ground = hunt.Ground.of(map, room, 2.0)                               // where one can go: the floors of `ways`, one place for each 2 m
guards.wear(PLAYER, "coat", "red")                                           // what others can see of somebody

me.hunt.put(PLAYER, me.hero.at)                                              // in `turn`: where people are, and with `inside: true` in a car
let _ = me.hunt.happens("theft", PLAYER, me.hero.at, sees)                   // a crime, by anybody
me.hunt.step(app.seconds, { a, b => clear(space, a, b) })                    // whether nothing stands between two places
for event in me.hunt.take_events() { ... }                                   // Sees, Lost, Level, Comes, Goes, Asked, Caught, Ended
```

A mark is whatever the file names: a coat, a face, a car and its colour, a number plate, or `wear(who, "company", "two others")`. `inside` says from how far each is seen when somebody sits in a car.

The package has no picture and no body. `goal(who)` says where a guard wants to be and how fast, `task` and `words` what for, and the game moves them. Guards out of a post move by themselves, until the game calls `put` for them. The rules do not care who moves a guard and whether they walk or drive. The pace is `walks` on the way back and in an old search, but who still has more than 60 m to go runs there.

**Guards in cars, and guards who are people of a town**: the package `patrol` does all that a search wants with the cars and people of a town of [`bustle`](bustle.md). The cars have weight and can hit somebody, drive through the traffic, stand across a road with bars beside them that a car can run over, open them for each other, and leave their lane to ram who flees in a car.

```blood
police: patrol.Patrols                                                       // a field of the game
let police = patrol.Patrols { car: me.town.rides.kind("police"), players: [PLAYER] }

me.town.things = []                                                          // in each turn, before the steps of the town
me.police.shut(mut me.town, seconds)                                         // the cars that shut a road, and their bars
let fled = me.police.drive(mut me.town, mut me.hunt)                         // after them. Cars of `flees` that turned round before a bar: give them another goal
me.police.walk(mut me.town, mut me.hunt)                                     // guards on foot, who are people of `town.folk`: over pavements and crossings
me.police.know_cars(me.town, mut me.hunt, 1000, "car", COLOURS)              // all others who drive, so that another red car can be the wrong one
me.police.say_where(me.town, mut me.hunt)
for event in me.hunt.take_events() { me.police.follow(mut me.town, me.hunt, event) }
```

- `flees` names somebody who drives and is no player: the number in the search, and the car. `rams` and `gives_up` say how near a car must be to be rammed.
- `police.all` has each car with its `bars`, for the picture. `police.has(id)` says whether a car is one of them.
- Whose car does not drive any more is out of the search, and so is one on foot who lies hurt: `hunt.lose(who)` does it, and `hunt.guard` brings one of the game back. The post sends another one when it has more.
- With `foot: "watch"` two officers (`crew`) get out where a car can go no nearer to somebody on foot, run after them, and get in again when it is over. `watch` is a `[kind]` of the search, and a group and a day of the town. When the car has to shut a road or to follow a car, it drives on without them.
- With `siren: true` the cars are faster on the way to somebody, no light at a junction stops them or those before them, and nobody steps on the crossing before them.
- The bars fit the road: from the car in its middle to the edge, also on an avenue with four lanes.

[`night.blood`](../examples/dragnet/night.blood) and [`police.blood`](../examples/downtown/police.blood) use it. Without `bustle` the traffic of [`roads`](roads.md) alone does some of it, with `traffic.send`, `traffic.lead` and `traffic.things`, but nothing has weight then.

**A player in a car**: `put(PLAYER, at, true)` and `wear(PLAYER, "car", "green")` when they get in, and `wear(PLAYER, "car", "")` when they get out. A coat is not seen in a car as long as its mark has no `inside`. Let the theft of the car happen after both, then who sees it can tell the colour, and another car helps.

## The file

```toml
runs = 4.2                            # metres in a second: how fast somebody gets away on foot. `drives` in a car

[mark.coat]                           # what a witness can tell
words = "a * coat"
seen = 30                             # from so far, in good light. `inside` is the same for somebody in a car
keeps = 600                           # after so many seconds it says half as much
[mark.face]
words = "the face of *"
seen = 7
front = true                          # not from behind
same = 500                            # nobody else has it
cover = "mask"                        # this word hides it, and then it proves nothing

[crime.theft]
points = 1
seen = 14

[level.search]                        # the lowest first
from = 1                              # points of the crimes that guards know of
sends = [{ kind = "watch", count = 3 }]
calm = 45                             # so long without a trace, and it is one level lower
[level.alarm]
from = 5
sends = [{ kind = "watch", count = 6 }, { kind = "car", count = 2 }]
cuts = 1                              # so many cut off the way, shut a road, and wait at the exits
blocks = 2
waits = 1
ends = ["hide", "leave"]              # this level cannot be paid

[kind.watch]
sees = 16
calls = 14                            # metres; 100000 is a radio
[kind.car]
moves = "road"                        # or `foot`, or `air` with a circle of light: `lamp`, `high`
pace = 16
blocks = true

[post.station]                        # guards who wait inside, and come from there
at = [180, 0, 0]
kind = "car"
count = 2
[exit.west]                           # here one leaves the land
at = [-200, 0, 0]
```

All fields with their first values: `tools/bit api MarkText`, `LevelText`, `KindText`. The file can change while the game runs, with `me.hunt.renew(mut app, "watch")` in `turn`.

## Who knows what

- **A witness** keeps for each mark what they saw from there, in this light and from this side. `tell(from_, to)` gives it on, so a witness who never reaches a guard does no harm.
- **Guards** tell each other what they know within `calls` metres. The level rises only for crimes that a guard knows of.
- **A guard makes a wager**: somebody at the last place just now is likely the one, somebody at a place where they can be a little, anybody else hardly. Each mark that fits makes it likelier (`same`), each other one less likely (`other`), and an old description says less. From `sure` (0.7) on the guard runs after them, from `doubt` (0.36) on they go nearer and ask. An innocent person is asked once: `Asked`. Who cannot come near, for example in a car at a bar, looks at others after 6 seconds, and clears nobody by that.
- **Who changes the coat while a guard looks** has not changed anything. The guard now knows the new coat.
- `set_light(0.3)` makes the night, `lamps` are places with light, and a `lamp` of a kind is light that guards bring.

## Where they look

The last known place is the beginning. From there the places where somebody can be grow along the floors and the roads, as fast as one runs or drives, round a house and not through it. A place that a guard sees is closed, and opens again only from an open one beside it: so guards who watch a gap keep everybody behind it. Each guard takes a place that is near, where nobody else goes, and where nobody looked for a long time.

`ground.add_roads(net)` takes the streets of the package `roads`, `ground.add_land(low, high, { at => .. })` open land such as a park, without the places where nobody can stand, `ground.spot` and `ground.join` anything else. Guards with `moves = "road"` stay on roads. `places(who)` gives the open places for a map in the game.

With the levels some guards do more than run and search. **Cut**: one goes to a place ahead that they reach first. **Block**: one with `blocks` shuts a road on a way out before the one can be there; `stands(who)` says when they are in place, and the game puts the barrier. Who shuts a road stays there, also when the one comes. **Wait**: one stands at an exit. They leave a place that no way out goes through any more.

## How it ends

| | |
| --- | --- |
| hide | `calm` seconds without a trace for each level, down to nothing. `calm(who)` is the part of it that is over |
| leave | at an `[exit.NAME]` while nobody sees them |
| pay | `pay(who)` is false when the level does not allow it |
| give up | `give_up(who)`: a guard comes, and it ends with `Caught` and `Ended(GaveUp)` |
| caught | `Caught(guard, who)` when a guard is near enough for half a second. Nobody holds a car that drives, so it must stand, for example after another car hit it. The game says what follows, and `close(who)` ends it |

After hiding or leaving the guards still remember for `remembers` seconds (an hour). When they see the same look again, it goes on. Guards out of a post go back into it.

## With the people of `folk`

`me.hunt.live(mut me.folk, app.seconds, sees)` after `me.folk.live(...)` joins both: a group with the name of a `[kind]` are the guards, crimes and what people tell each other come from the village, and the guards leave their day and go where the search needs them. The file of the village needs nothing for it. It gives the events of the village back, because it reads them too. `folk.pay` ends the search. `folk.skip` lets the search get old as well.

## For agents

```sh
tools/bit thorp "hunt cases"                  # each case: level, last place, description, who does what and where to
tools/bit thorp "hunt person Gerd"            # what Gerd knows, from whom, and how old it is
tools/bit thorp "hunt why Gerd player"        # 2 percent sure, and needs 70. begins with 0.08; coat dark, sees green: times 0.21
tools/bit thorp "hunt map 0"                  # the land as letters: where the one can be, and what each guard does
tools/bit thorp "hunt wear player coat green"
```

- `hunt.faults()` tells wrong names with the nearest right one, and posts and exits beside the ground. `tools/bit GAME check` asks for it.
- The rules run without a picture, and the same steps give the same search on each system, so a server or [`peers`](peers.md) can run it. The search is `papers.Kept`, and a saved one goes on where it was.
- `tools/bit thorp.cases open` and `tools/bit dragnet.cases open` show nine moments alone, see [the sandbox](sandbox.md). An RTX 3070 paints the same picture of `dragnet`, in 1.0 ms at 1280 x 720.
- 200 guards who all look for one of 1,000 people, in a town of 400 x 400 m with 256 houses: 0.8 ms for a turn in the middle and 1.2 ms for 95 of 100 (Intel Xeon at 2.3 GHz, one thread, a computer with other work): `blood bench packages/hunt/hunt_bench.blood`.
