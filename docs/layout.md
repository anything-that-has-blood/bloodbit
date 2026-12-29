# A world from rules

The optional package `layout` makes streets, houses, rooms, furniture, plants and signs from a text file and a seed. What somebody changes by hand lies in files of its own, and stays when the rules run again.
[`examples/borough`](../examples/borough/borough.blood) has twenty houses from one page of rules.

![A district from above without roofs, with rooms and furniture](pictures/borough.png)

```blood
town: layout.Town
sight: layout.Sight = layout.Sight {}
space: bump.Space = bump.Space {}

let town = layout.load(mut app, "assets/town.toml")                  // in `start`
me.sight.show(mut app.scene, me.town)                                // the picture; only houses that changed are made again
me.town.fill(mut me.space)                                           // the walls and the things, for a `bump.Walker`
call.part(mut me.town, mut app)                                      // in `parts`: `tools/bit GAME "layout survey"`

if me.town.renew(mut app, "assets/town.toml") { ... }                // in `turn`: somebody saved one of the files
me.town.throw(8)                                                     // the same rules with another seed
me.sight.open(mut app.scene, "mill_7", .Some(0))                     // lifts all that lies above the ground floor; `.None` closes the house again
```

The same rules, seed and changes give the same world on each system: a test compares its number.

## The rules

```toml
seed = 7
hands = ["assets/hands/mill.toml", "assets/hands/elm.toml"]          # the changes by hand

[way.street]                       # as the kinds of roads.md
lanes = 2
bend = 14.0

[district.old]
size = [124, 108]                  # metres; `at` is its middle
across = 1                         # so many blocks to the right, `down` so many down
down = 1
rim = 27                           # from the border to the outer streets
wander = 3                         # so far a crossing can lie beside its place
way = "street"
names = ["mill", "canal", "church", "elm"]
sign = "NAME Street"               # a board at the start of each street
row = { houses = ["cottage", "cottage", "inn"], gap = [2, 5], back = [3, 5], yard = ["oak", "bin"] }
green = ["oak", "oak", "seat"]     # on free ground, by chance from this list, `greens` of them
greens = 60
must = { ways_out = 3, houses = 20, kinds = ["bakery", "inn"] }

[street.quay]                      # a street whose places you choose, beside or without districts
way = "street"
points = [[80, 0], [120, 30]]
row = { houses = ["cottage"], side = "Left", line = ["lamp", "tree", "tree"], every = 14, off = 1.2 }

[green.common]                     # a park: things by chance on free ground, without streets
at = [40, -90]
size = [80, 60]
things = ["oak", "oak", "seat"]
count = 40

[house.cottage]
wide = [9, 11]                     # from, to
deep = [8, 9.5]
floors = [1, 2]
base = 1.5                         # on a slope it stands on a base of so many metres at most
rooms = ["hall", "kitchen", "bedroom", "bath"]       # the first one has the front door
upstairs = ["landing", "bedroom", "bath"]            # the rooms on each floor above; the first one has the stairs
sign = "BAKERY"                    # words over the door

[room.kitchen]
share = 1.2                        # how large it is beside the others
narrow = 2.4                       # so wide at least
things = ["stove", "sink", "table", "chair", "chair"]
lamp = 0xffd9a0                    # the colour of its light, and `sound = "fire"`: only in a city in parts, see quarters.md

[thing.chair]
size = [0.44, 0.9, 0.44]           # its front looks along z
stands = "Wall"                    # with its back to a wall, or "Free"
by = "table"                       # beside this one
needed = false                     # true: a house without it has a fault
blocks = [{ at = [0, 0.23, 0], size = [0.4, 0.46, 0.4], colour = 0x8a5c38 }]     # `form = "Ball"` or "Pole" too

[thing.oak]
size = [2.4, 5.2, 2.4]             # the room it takes
hard = [0.4, 5.2, 0.4]             # what somebody runs into
```

- `must` is what the rules have to reach. They change kinds of houses and make gaps smaller for it. What is not possible stands in `town.faults`, and `tools/bit GAME check parts` says it.
- Each house and each thing has dice of its own, from the seed and its name. So one more chair in the hall moves nothing in the kitchen, and another colour moves no wall.
- Plants and things outside come last, so they move no house. They leave free the way to each door, the streets, and what stands there by hand.
- `line` in a `row` puts lamps, trees and benches on both pavements, `every` so many metres from middle to middle and `off` metres from the street, with their front to it. Before a door and at a crossing one is left out. `town.things` has them with their `kind`, for a game that gives light to its lamps. `side` is where the houses are, `"Left"`, `"Right"` or `"Both"`, for who goes from the first point to the last one: a quay has them at one side.
- With `upstairs` each floor above has these rooms, and stairs lead there from the first room of the ground floor. Without it the floors above have only windows. See [Floors and stairs](#floors-and-stairs).
- Each door is 1.2 m wide, and each thing leaves a way to all doors of its room.

## Floors and stairs

![Four houses without their roofs: each has a landing, bedrooms and a bath on its first floor](pictures/borough-upstairs.png)

- The stairs turn half way and have the same place on each floor. They need about 2.5 x 3 metres and a metre before them, so the first room on each floor becomes at least so large that this fits. A house in which nothing fits keeps its ground floor alone, and `town.faults` names it: make it larger, or give it fewer rooms.
- A room on the first floor has the name `mill_1_up_bedroom`, one on the second floor `mill_1_up_2_bedroom`, and its things `mill_1_up_bedroom_bed`. So a new room below changes no name above.
- `at` of a thing by hand has the height of its floor in the middle: `at = [1.5, 2.7, 0]` stands on the first floor of a house that is 2.7 metres `high`.
- One sees steps, but a walker goes over a slope that lies below them (`house.ramps()`). So walkers of `bump` and maps of `ways` go up and down without a jolt.
- `house.floor_of(place)` says on which floor somebody is, for `sight.open`, and `town.inside_of(place)` in which house.

## Ground that is not flat

![A district on a hill: the streets climb, the houses stand level on their bases, and steps lead to their doors](pictures/borough-hill.png)

Hills and hollows stand in the rules, as many as you want, and where two of them overlap their heights add up:

```toml
[hill.church]
at = [-30, -24]                    # its middle
high = 5                           # metres; less than 0 makes a hollow
wide = 190                         # from rim to rim
```

A game with a land of its own gives that instead, and its rules say so with `ground = "Game"` in the first line:

```blood
let heights = layout.Ground.of(geo.vec2(-200.0, -200.0), geo.vec2(200.0, 200.0), { x, z => hills(x, z) })
let town = layout.load(mut app, "assets/town.toml", heights)
```

In both ways the game shows the land and gives it a body, with the heights of `town.land(x, z)`: the streets cut into the hill and fill the hollow there. With the package `land` that is `land.Field.new(401, 401, 1.5, { x, z => town.land(x, z) })`, as in [borough](../examples/borough/borough.blood), where H lets the ground rise and fall. `town.raise(heights)` makes the world again on other ones.

- **A street climbs as much as its kind can**: `climb = 0.1` under `[way.street]` is 10 metres on 100. A steeper one is a fault: "the street `mill` cannot be there: too steep: 34 percent, at most 10". So is one that would need a bridge or a tunnel.
- **A house stands level** over the highest ground below it, on a base that goes down to the lowest. Where the land before its door is deeper, steps lead down, with a slope below them for walkers. The rules put no house where its base would be higher than `base`, or where its steps would end on the street. When houses are missing for that reason, the fault of `must` says so: a larger `base` helps, more way to the street with `back`, or a lower hill.
- **What stands by hand** is not moved: "`mill_3` (hands/mill.toml:3) cannot stand at 2.0 1.0: the ground falls 1.9 metres below it, and its base can be 1.5 high at most".
- The middle number of a thing by hand counts from the land when it stands outside, and from the ground floor in a house.
- `tools/bit layout GAME survey` walks over the land and the steps too. It knows the hills of the rules. The heights of a game it does not know, and says so: ask the open game then, with `tools/bit GAME "layout survey"`.

## Changes by hand

A house has the name of its street and its number, odd ones at one side and even ones at the other: `mill_7`. A thing has the name of its house, its room and its kind: `mill_7_kitchen_chair_2`.

```toml
[house.mill_7]
at = [9, -3]
turn = 150                         # degrees; with 0 the door looks along z
walls = 0xe8c15a                   # also kind, wide, deep, floors, roofs, sign
why = "from here one sees the whole green"

[house.elm_3]
gone = true

[thing.mill_7_bedroom_bed]
size = [1.8, 0.95, 2.1]

[thing.well]                       # a new one. `house = "mill_7"` counts its place from the middle of that house
at = [-6, 0, 2]
kind = "well"
```

- True houses of a map come as such a file too, with their streets: `tools/bit maps GAME town X Z METRES FILE.toml`, see [maps.md](maps.md#in-the-game).
- A house with `at` stands there with each seed, also when the rules would not make it any more. It comes before all others, so they go round it and leave its way to the street free.
- `tools/bit layout GAME house mill_7` writes this block for a house as it is now, with its rooms and things below it.

## Many people in one world

- **Take one file for each street or place.** Then two people or agents seldom change the same file, and Git puts their work together.
- The rules can lie in parts too: `more = ["assets/quay.toml", "assets/hill.toml"]` in the first file, one for each district. Such a file has all the first one can have, and `hands` of its own.
- What Git cannot see, `town.faults` names with both lines: the same house or thing changed twice, a name that two files give, two houses or things in each other, a house on a street, a change of something that is not there.
- **After a merge run `tools/bit layout GAME survey`.** It ends with 1 when the two changes do not go together, so it fits into a check before a push.

```
fault: `your_chair` (hands/elm.toml:4) and `my_chair` (hands/mill.toml:9) stand in each other
```

## A large world

Making is fast, so a world needs no files beside its rules: 6,847 houses take a second or two. Only the picture and the walls are too much at once. So show what is near, in each turn:

```blood
walls: layout.Walls = layout.Walls {}

me.sight.near(mut app.scene, me.town, me.walker.at.vec3(), 260.0)    // at most 4 new houses in a turn, the nearest first
me.walls.near(mut me.space, me.town, me.walker.at.vec3(), 60.0)      // the walls for a walker
me.walls.clear(mut me.space)                                         // before `me.town` changes
```

`town.near(at, reach)` and `town.things_near(at, reach)` give the numbers of what is there. In `borough` the key C makes a city of hundreds of houses this way, and the case `city` in `tools/bit borough.cases open` travels over it. The streets are always there as a whole.

To see the whole city, also what is far away, give the town to [`quarters`](quarters.md): there blocks and districts far away are one mesh each, nothing jumps into the picture, and a limit for memory holds. `tools/bit layout GAME far` [writes the far parts into files](quarters.md#far-parts-in-files).

## The walk through all houses

    tools/bit borough survey                     # through all of it, with a map and a picture of each finding
    tools/bit layout borough                     # streets and houses, and what is wrong with them
    tools/bit layout borough survey              # the walk alone, without the game
    tools/bit layout borough survey mill_7       # only this house
    tools/bit layout borough seed 12 survey      # with another seed

It looks at each part of the world and names, with the place and the line of the file that did it:

| What | How it finds it |
| --- | --- |
| **Rooms that nobody enters** | somebody walks from the street into each room, also over the stairs: "nobody gets in: the front door is walled up by `bricks`" |
| **Streets where no car gets through** | a car of 1.9 x 4.2 metres goes along each lane, both ways: "no car gets through this street: `cart` stands on it". Also streets that do not meet the others |
| **Holes, and land that is closed off** | somebody walks from the streets over all the land: "a hole 3.1 metres deep: who falls in does not come out", "nobody gets to these 88 square metres: they lie between `fence_1`, `fence_2`". Less than 10 square metres are a gap behind a bush, and it says nothing |
| **Things that float** or lie below the ground | what it stands on: the land, a floor, another thing. `hangs = true` under `[thing.lamp]` allows it |
| **Slow places, and too much memory** | the triangles and bytes of all shapes that one sees from a place, see below |

    1. mill at 10.0 -26.0: no car gets through this street: `cart` (examples/borough/hands/elm.toml:8) stands on it
        see it: camera 10.0 22.0 -20.0 10.0 0.0 -26.0
    22 houses and 13 squares of 48 metres walked through, 1 fault
    the most is to be seen at 24.0 24.0: 87592 triangles, 8.9 megabytes of shapes

![The map of the borough with three findings: a cart on Mill Street, a yard with a fence all round, and a crate in the air](pictures/borough-survey.png)

- `tools/bit GAME survey` puts the map with the numbers of the findings into `dist/survey/GAME/map.svg`, starts the game from its beginning, and makes a picture of each: `dist/live/GAME/survey-1.png`. A game that shows only what is near its player has nothing to show far away: there the map helps, and `tools/bit GAME survey 200` walks over [the world as it is loaded](judge.md#a-whole-world-on-foot).
- **It walks only where something changed.** The answers for each street and each square of 48 metres lie in [the store of kiln](kiln.md#the-store). 864 houses and 224 squares took 15 s the first time and 0.4 s the second time, on four cores of an Intel Xeon Processor @ 2.30GHz.
- It needs no window, and it ends with 1 when something is wrong. `tools/bit borough "layout survey"` asks the open game the same, and `town.tour()` does it in a test.
- Limits stand in the rules, because only the game knows what its players can bear:

```toml
[limits]
seen = 240                         # so many metres somebody sees
triangles = 2000000                # at most so many from one place
megabytes = 300
```

It counts what `layout` made and knows no time of a frame: go to the place that it names, and `tools/bit GAME report` measures there.

## A map

`tools/bit layout borough plan town.svg` draws the streets, rooms, things and names, those by hand in yellow. With `plan town.svg 1` it has the rooms of the first floor. `town.plan()` gives the same text in a game, and `town.plan(0, town.tour().found)` marks what the walk found. A house on the map that stands wrong has its name there, so it can go into a file by hand.

![The map of the borough with the names of the houses](../examples/borough/plan.svg)

## Limits

- Streets of a district form a grid that `wander` bends, also on a hill: they do not go round it. A house stands on its base and is never cut into the slope.
- On hills the land below a street lies 0.12 metres under its asphalt, so that it never shows through, and a walker goes on the land.
- The walk is for worlds from these rules. For another one there are [`places`](judge.md#places-what-floats-sticks-or-cannot-be-reached), `bots` and `report`. A closed place that is larger than about 70 metres it does not find on foot, and what a game adds beside `layout` it does not see.
- Houses are rectangles with walls of boxes, and all floors of one have the same list of rooms, each in another order. For a look of your own read `town.houses`: `rooms`, `doors`, `windows` and `things` are plain data, and `house.place(at)` gives a place of it in the world.
