# Ways through a land that loads in parts (package `trails`)

People, dogs and carts find their way over many kilometres, and only the ground near them is in memory. `trails` does with other threads and files what [`ways.Atlas`](ways.md#a-large-land-in-tiles) needs from outside.
[`examples/pilgrim`](../examples/pilgrim/pilgrim.blood) is a country of 4 km with 300 travellers and 24 carts.

![From above: the squares are the tiles in memory. The red line is exact, the pale one leads from gate to gate. The bridge is broken, so the way goes to the ferry](pictures/trails.png)

```blood
@derive(Copy) struct Country { bridge: bool = true }                                  // small: each tile is made by a clone on another thread

impl trails.Floor for Country {
    fn space(me: Country, kind: u64, room: geo.Room) -> bump.Space { ... }            // all that stands in this room: ground, houses, walls
    fn links(me: Country, kind: u64, room: geo.Room) -> Vec<ways.Link> { ... }        // ferries, ladders, crossings; none when it is left out
    fn price(me: Country, kind: u64, at: geo.Place) -> u32 { 1 }                      // 1 is good, 4 costs four times as much, 0 is no way
}

let kinds = [trails.Kind { name: "people", form }, trails.Kind { name: "carts", form: wide }]
Game { trails: trails.Trails.new(mut app, Country {}, kinds, "examples/pilgrim/tiles") }                     // in `start`

fn parts(mut me: Game, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.trails, mut app) }
fn job(box: u64) { let _ = trails.work_on<Country>(box) || land.work_on<Country>(box) }

me.trails.carry(0, [me.player.at])                                                    // in each turn: round these places the ways are exact
me.trails.send(0, who, at, goal)                                                      // somebody goes far; `who` is a number of the game
at = me.trails.step(0, who, at, 1.5 * app.seconds)                                    // without a body. With one: `walker.walk(space, me.trails.way(0, who, at).scale(1.5), app.seconds)`
me.trails.state(0, who)                                                               // Thinks, Goes, Waits, Arrived or NoWay

me.trails.floor = Country { bridge: false }                                           // the land changed:
me.trails.changed(room)                                                               // only the tiles that touch this room are made again
me.trails.shut("ferry")                                                               // a link stops, for all kinds
```

- **Each kind has its own tiles**, because a cart does not fit through each gate. A `Kind` has a `ways.Form` with the person: `radius`, `height`, `step`, `cell`. Take a `cell` of 1.0 for a wide country and 0.5 for streets.
- **Near and far**: whoever is in a tile that is not in memory goes straight from gate to gate, up and down with the land. That costs nearly nothing. Do not show such people close to the player: give `carry` the places that the player sees.
- **With `land.Tiles`**: let `space` make the ground from the same rules or files as `land.Ground`, with `space.land`. When a brush changes the land, give the rooms of [`tiles.follow`](worlds.md#dig-in-it) to `changed`, and let `space` read the edits.
- **A limit for all**: `trails.limit` is how many plates and gates all of them look at in one turn. When hundreds get a goal at once, some of them think a few turns later.
- **In which turn a tile comes** depends on the computer while a window is open. A test and `tools/bit` wait for all tiles, so there the same input gives the same game.

## Tiles in files

A tile of 256 x 256 m with hills takes 0.2 to 1.6 s on another thread, and 4 ms from a file of about 25 KB (Intel Xeon at 2.3 GHz, a busy computer). So a finished game brings files. A page in a browser needs them, because it has one thread.

A small program beside the game writes them: a package `NAME_ways` in the folder `ways` of the game, with a line under `members` in `workspace.blood`. [That of `pilgrim`](../examples/pilgrim/ways/main.blood) has one call, `trails.write`. The game and this program share the rules, so these are a package of their own: [`pilgrim_country`](../examples/pilgrim/country/country.blood).

    tools/bit trails pilgrim             # all tiles on all threads, and the coarse map
    tools/bit trails pilgrim 8 1         # only the tile 8 1, after a change there

The answer also names all floors that nobody reaches from the start. The tiles need a folder of their own, because a finished game leaves out the folder of a program.
Files that are older than the rules send people through walls: a test compares one or two of them with `trails.made(...)`, as [`pilgrim_tests`](../examples/pilgrim/pilgrim_tests.blood) does. When a file is missing or damaged, the game makes the tile itself, and `tools/bit GAME check parts` says so.

## For agents

    tools/bit pilgrim "trails size"                                        # tiles, squares, who goes far
    tools/bit pilgrim "trails why 12 426 to 4070 400 carts"                # is there a way, how long is it, or why not. `can 1`: with a coin for the ferry
    tools/bit pilgrim "trails cut_off 12 426"                              # floors that nobody reaches, the largest first
    tools/bit pilgrim check parts                                          # missing files, too few tiles, walkers of a wrong form

Two numbers are x and z, on the highest floor there; three are x, y and z. The tiles at both ends are made for the answer, so it is exact.

## Limits

- In a land without files and without a whole coarse map, unknown ground counts as open. A walker can then go along a wall for a long time and look for its end.
- What moves by itself, such as a car that drives, is no part of a tile. Let people step aside with `ways.Crowd`, and call `changed` only for what stays.
- Links must begin and end on a floor of their kind. `tools/bit GAME check parts` names those that do not, when the tiles are full.
