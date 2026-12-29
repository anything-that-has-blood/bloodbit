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

- Over some frames: `map.search(from_, to)` with `search.work(map, 200)` and `search.path(map)`, or `map.flow_start(goals)` with `flow.work(map, 12000)`. On another thread: [a job](jobs.md), as in `town`.
  Both `work` calls say whether they have ended. After `refresh` a search begins again in its next `work`, and flows must be made new. Until a new flow is ready the old one still works: `way` is zero where the floor changed.
- A body with a width on a flat map: `map.path(from_, to, room)` stays so far from the walls, at most half of a square. For games in two dimensions `flat.Floor` does all this in x and y: [pixel.md](pixel.md#ways-round-walls).
- `map.near(at)` is the nearest place to walk on, `map.count()` the squares and the plates.
- How it works: rays find the floors in squares of `cell` metres, and a trial with `bump.Walker` proves each step up. Equal squares become
  large plates, A* goes over the plates, and the path is pulled tight round the corners. A flow goes over all squares.
- An opening must be about 1.1 m wide with the first values of `Person`; a smaller `cell` finds narrower ones and costs more.
- Measured on a busy computer, one thread, 64 x 64 m with 65,000 squares: map 0.1 s, refresh 1.5 to 7 ms, path 20 µs, flow 6 ms,
  `flow.way` 0.4 µs, `Crowd.of` with `apart` for 10,000 people 1.4 ms.
- Example: [`town`](../examples/town/town.blood), 5,000 people with two flows. Read big values such as a `Flow` through a helper function: `let flow = if a { me.one } else { me.two }` copies all of it.

## A large land in tiles

A `Map` is made whole. A land of some kilometres is a `ways.Atlas` in place of it: square tiles that are made alone, and only those near the walkers are in memory.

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
- Measured with an Intel Xeon at 2.3 GHz, while other programs ran: 4 km through 16 tiles of 256 x 256 m with hills, houses and walls, of which at most 2 are in memory. A tile takes another thread up to 0.9 s, and the slowest turn, in which one comes, takes 1.7 ms.
