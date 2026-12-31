# Ways for many walkers (package `ways`)

```blood
let map = ways.Map.of(space, area, radius: 0.3, step: 0.35)   // all floors of a `bump.Space`, also above one another
let map = ways.Map.flat(costs, 100)                                                   // or numbers row by row: 0 is a wall, 1 good, more is slower
map.refresh(space, room)                                                              // after something changed in this box
map.repaint(costs, x, z, across, down)                                                // the same for a flat map: these squares have new numbers

let route = ways.Route { path: map.path(from_, to) }                                  // one walker; an empty path means that no way leads there
walker.walk(space, route.way(walker.at).scale(4.0), app.seconds)

let flow = map.flow([goal])                                                           // many with the same goals: one flow for all
at = map.walk(at, flow.way(map, at).scale(1.5 * app.seconds))                         // without a body: the map keeps them on the floor
flow.metres(map, at)                                                                  // how far it is, or infinity

let crowd = ways.Crowd.of(places, 0.75)                                               // new in each turn
crowd.apart(at); crowd.near(at, { who, place => ... })                                // keeps them apart
```

- Over some frames: `map.search(from_, to)` with `search.work(map, 200)` and `search.path(map)`, or `map.flow_start(goals)` with `flow.work(map, 12000)`. On another thread: [`bloodbit.Ways`](jobs.md#new-ways-for-a-crowd), as in `town`.
  Both `work` calls say whether they have ended. After `refresh` a search begins again in its next `work`, and flows must be made new. Until a new flow is ready the old one still works: `way` is zero where the floor changed.
- A body with a width on a flat map: `map.path(from_, to, room)` stays so far from the walls, at most half of a square. For games in two dimensions `flat.Floor` does all this in x and y: [pixel.md](pixel.md#ways-round-walls).
- `map.near(at)` is the nearest place to walk on, `map.count()` the squares and the plates.
- How it works: rays find the floors in squares of `cell` metres, and a trial with `bump.Walker` proves each step up. Equal squares become
  large plates, A* goes over the plates, and the path is pulled tight round the corners. A flow goes over all squares.
- An opening must be about 1.1 m wide with the first values of `Person`; a smaller `cell` finds narrower ones and costs more.
- Measured on a busy computer, one thread, 64 x 64 m with 65,000 squares: map 0.1 s, refresh 1.5 to 7 ms, path 20 µs, flow 6 ms,
  `flow.way` 0.4 µs, `Crowd.of` with `apart` for 10,000 people 1.4 ms.
- People in a [film scene](cutscene.md#ways-round-walls) go by such a map with `film.ways(map, doors)`.
- Example: [`town`](../examples/town/town.blood), 5,000 people with two flows. Read big values such as a `Flow` through a helper function: `let flow = if a { me.one } else { me.two }` copies all of it.

## A large land in tiles

A `Map` is made whole. A land of some kilometres is a `ways.Atlas` in place of it: square tiles that are made alone, and only those near the walkers are in memory.
**In a game take the package [`trails`](trails.md)**: it makes the tiles on other threads or reads them from files. Here is what it stands on.

```blood
let form = ways.Form { person: ways.Person { cell: 0.5 }, wide: 256.0, low: -20.0, high: 120.0 }  // wide: 32 squares, or 64, 96 ...
let atlas = ways.Atlas.new(form, 4)                                                   // at most so many tiles at once

let making = form.begin(form.tile(walker.at))                                         // on another thread: a value for a job
if making.work(space, 4) { let sheet = making.sheet() }                               // some parts more, until it is done. `space` has all that stands in `form.room(tile)`
let there = atlas.put(move sheet)                                                     // joins it with its neighbours; false when there is no place
atlas.drop(tile)                                                                      // the walkers left it

let path = atlas.map.path(from_, to)                                                  // all calls of a `Map` go over the borders of the tiles
```

- Tiles that were made alone give the same squares and the same ways as one map of all, in whatever order they come. A tile needs nothing of its neighbours, only what stands a few steps behind its border.
- `atlas.put` with a tile that is there takes its new form, for a wall that fell.
- Measured with an Intel Xeon at 2.3 GHz, while many other programs ran: 4 km through tiles of 256 x 256 m with hills, houses and walls, of which at most 2 are in memory. A tile takes another thread 0.5 to 1.6 s, and the slowest turn, in which one comes and the walker looks for a way, takes 5 to 9 ms.

### A long way

`atlas.chart` is the coarse map of all tiles that were made or read once: their gates, and how far it is from gate to gate. It is small and stays when a tile goes.

```blood
let journey = atlas.journey(goal)                                                     // one walker who goes far
let _ = journey.work(atlas, walker.at, 1000)                                          // in each turn: at most so many plates and gates, about 1,000 in a millisecond
walker.walk(space, journey.way(walker.at).scale(4.0), app.seconds)                    // zero while it thinks or waits
at = journey.step(atlas, at, 0.02)                                                    // or without a body: also over links, and where no tile is in memory
journey.state                                                                         // Thinks, Goes, Waits, Arrived or NoWay
journey.ahead()                                                                       // the gates still ahead, for a line on a map

let all = ways.Travellers {}                                                          // hundreds of them with one limit together
all.send(who, atlas, from_, goal)
let _ = all.work(atlas, 2000)
all.way(who, at)                                                                      // or all.step(who, atlas, at, 0.02)

atlas.price(from_, goal)                                                              // metres of the long way at once, to choose between goals
```

- Around the walker keep the tiles that `atlas.wanted([at], 60.0)` names, and let `atlas.leave([at], 90.0)` take the others away. The limit counts work and not time, so each computer goes the same way.
- First comes the way over the gates, then only the next part of it as an exact path, to a gate at most one and a half tiles away. When the coarse map learns something new, the journey looks for a way again.
- A tile that nobody made yet counts as open ground, a little dearer than known ground. `atlas.chart.whole = true` says that the chart has all of the land, and that nothing is beside it.
- Where no tile is in memory a journey goes from gate to gate in straight lines, for somebody whom nobody sees.
- In a test over 6 x 6 tiles the walkers go at most 1.2 % farther than with one map of all.

### Links: doors, ladders, lifts, jumps, crossings

```blood
let lift = ways.Link { name: "lift", from_: below, to: above, price: 20.0 }           // as bad as 20 m of floor
let jump = ways.Link { name: "jump", from_: edge, to: ground, price: 5.0, back: false, needs: 2 }
map.set_links([lift, jump])                                                           // a plain `Map`; `map.lost_links()` names those without a floor at an end
map.shut("lift")                                                                      // broken, locked, red light. `map.shut("lift", false)` opens it
map.path(from_, to, 0.0, 2)                                                           // the last number: what this walker can do, one bit for each

form.begin(tile, links)                                                               // in tiles: give them to each tile, it keeps its own
atlas.shut("lift")                                                                    // for the exact and for the coarse map
if journey.link() is .Some(link) { ... }                                              // the walker stands at one end and wants to `journey.route.path[journey.route.next]`
```

`journey.step` goes over a link in a straight line. How a figure climbs, waits or jumps is up to the game. A link that is cheaper than the straight line between its ends can make a way a little longer than the best one. A flow does not use links: it goes over floors only.
Slow floors in tiles: `making.work_with(space, 4) { at => price }`, 1 is good, 4 costs four times as much, 0 is no way.

### Files

`sheet.bytes(form)` is a tile for a file, `ways.Sheet.read(bytes, form)` the same tile again, on another thread. `atlas.chart.bytes()` and `ways.Chart.read(bytes, form)` are the coarse map, which a game loads at its start.
Both fail with words when the file is damaged or was made for another `Form`.

### Why does no way lead there?

`atlas.why(from_, to)` says it in words: no floor is near, the goal is cut off (how large its floor is and where), a link is shut or needs something. `atlas.cut_off(from_)` lists all floors that nobody reaches from a place, over all tiles of the chart.
