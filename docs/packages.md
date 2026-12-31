# Optional packages

A package is a folder with Blood code that some games need and others do not: large lands, stories, the look of a comic. A game that does not name a package has none of its code, and the core never names
an optional package. Everything is built from source, so that a person and an agent can read and change it. Nothing loads while the game runs.

    tools/bit package list                                    # what is here, where it comes from, its licence
    tools/bit package new fireflies                           # packages/fireflies from the template: a part, a filter, a test
    tools/bit package add https://example.org/some.git v1.2.0 # the package of somebody else, at a tag or a commit

`add` takes no branch, because a branch moves. It keeps the address, the commit and the licence in `ORIGIN.txt`, and refuses a package without a licence, with C code or with finished programs. A finished game gets the licence of each such package as `LICENSE-NAME.txt`. The code of others runs with all rights of your
game: read it before you build it.

## In a game

```blood
struct Comic { ink: ink.Ink = ink.Ink {}, hero: bloodbit.Node }

impl bloodbit.Game for Comic {
    fn parts(mut me: Comic, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.ink, mut app) }
}
```

This and a `Dep` in `package.blood` is all. The engine calls each package at the right time, in the order of the lines. One that the game makes only later starts in the first turn that hands it on. The part is a field of the game: the game can read and change it, `tools/bit GAME game`
shows it, and a saved game keeps it.

## What a package can add

A package gives a struct with the trait `bloodbit.Part`. Only `about` must be there.

| What | How |
| --- | --- |
| Its name, the engine and the systems that it fits | `about`: `About { name: "ink", fits: "0.1", systems: ["linux", "web"] }`. When it does not fit, `app.faults` says so in clear words |
| Work in a turn | `start`, `before` and `after` the turn of the game, `worked` when the jobs that the picture waits for are done ([jobs.md](jobs.md)), and `step` in even steps of `About.each` seconds. A pause stops all of them |
| Files for its start | `reads`, after `start`: what it asks for with `app.bytes` or `app.files_in` is there in the next call, and the first picture waits for it. The game does not start a second time for them |
| What takes long to make | `finish` gives files for the finished game, so that it makes them only once: `tools/bit web`, `tools/bit pack` and the apps write them. It can give the work to `app.beside`, and is called again after it. `quarters` does it for the far parts of a city |
| What it keeps | the fields of the struct, with `@derive(papers.Kept)`. When their meaning changes, `About.form` gets another number, and `renew` gets the old one after an old game was loaded |
| Rules that must hold | `promises`, as in a game: `tools/bit` and `blood test` stop when one breaks |
| Words for an agent | `answer`: `tools/bit alps "land height 12 40"`, `tools/bit tale "talk quests"`. `About.asks` lists the words |
| Checks | `faults`, for `tools/bit GAME check parts` |
| A command without a game | a file `command.blood` with a function `command`, and beside the package `NAME` a package `NAME_command` whose `main` calls it: `tools/bit story tale`. The word of a game becomes its folder |
| Kinds of entries for content files | a struct with `@derive(bloodbit.Content)`, see [content.md](content.md) |
| A change of the whole picture | a filter: `app.scene.filters.push(.{ shader: LOOK, values: [1.5] })` in `start` |
| Its public names | `tools/bit api` and `tools/bit code` read them from the source, as those of the engine, also for the packages in the folder of your own game |

## Filters

A filter is a function in GLSL that gives the colour of each pixel. It works on the desktop and in a browser, and in a finished game its shader is ready before the start.

```glsl
vec3 paint(vec2 at) { return mix(picture(at), vec3(0.1), value(0) * step(50.0, metres(at))); }
```

- `at` runs from 0 to 1 over the picture. `size` is the picture in pixels, `seconds` the time.
- `picture(at)` is what was painted so far, `metres(at)` how far the thing there is, `facing(at)` the way that its surface looks, as the camera sees it. With ray tracing there are no metres and no `facing`.
- `value(0)` to `value(15)` are the numbers in `Filter.values`. The game can change them in each turn.
- `light: true` puts it before the tone, where the picture is light and can be brighter than white. There are at most four before the tone and four after it.
- `first: true` puts it before all other effects, right after the things are painted: focus, glow and fog of light then lie over it. This is the place for lines of ink. There are at most four of these too.
- Filters can hand a number on. `float note(vec2 at)` in one filter keeps a number for each pixel, and `noted(pixel)` in the next one of the same place reads it, with `ivec2 pixel = ivec2(at * size)`. So a search for edges runs once for a pixel, and the pen reads its neighbours. `picture(pixel)` with an `ivec2` reads exactly one pixel.
- `rough(at)` is the roughness of the surface. `place(at)` is where the camera sees the pixel, in metres, and `seen_at(place)` where in the picture a place is. `sun_way` is the way to the sun, also as the camera sees it, and `up * to_world()` turns a way of the world into one of the camera.
- Push it in `start`, also when it begins with `on: false`: then its shader is ready. A filter that is off costs nothing.
- A shader with a mistake changes nothing in the picture; `tools/bit` tells the line.

`packages/ink` is a small one to copy, [comic](../examples/comic/comic.blood) uses it. `packages/tube` is the picture of an old television, in [arcade](../examples/arcade/arcade.blood). `packages/wreck` lets houses fall down and burn, see [wreck.md](wreck.md). `packages/matter` has cloth in the wind, soft bodies, water that flows and things that break anywhere, see [matter.md](matter.md). `packages/bustle` joins the people of `folk`, the traffic of `roads` and the cars of `rides`, see [bustle.md](bustle.md). `packages/rides` moves cars, aeroplanes and boats, see [rides.md](rides.md). `packages/flight` lets aircraft fly by the force on each part, see [flight.md](flight.md). `packages/cutscene` plays film scenes from a text, see [cutscene.md](cutscene.md). `packages/feats` has fights and ways over walls, see [feats.md](feats.md). `packages/layout` makes a world from rules, see [layout.md](layout.md). `packages/kiln` makes only the assets that changed, see [kiln.md](kiln.md). A filter of a game alone, without a package, is in `tarn`: waves under water. `packages/land` and `packages/talk` are parts too.
`packages/army` commands many units, see [army.md](army.md). `packages/trails` leads people through a large land, see [trails.md](trails.md). `packages/lobby` brings players together by a code, see [lobby.md](lobby.md). `packages/maps` makes the land of a true place, see [maps.md](maps.md). `packages/globe` shows a whole planet, see [globe.md](globe.md). `packages/vast` shows a picture that is larger than the card, see [vast.md](vast.md).

## Files that several games share

A model, a picture or a sound lies in the repository once, in the folder of a package or of one game. Each other game says the same path in its code, `app.model("examples/tram/people.model")`, and names the file in the text `along.txt` beside its code:

```
# One path in each line. A folder brings all its files, but no code.
examples/tram/people.model
packages/fray/hall
cases: examples/faces/robot.model
```

- **What goes along**: only what a line names. With an asset come the texts beside it (`people.model.txt`) and the pictures that it takes from the folder `shared`. A line after `cases:` is only for the page of the [cases](sandbox.md#cases-a-mechanic-alone).
- **Where**: the page, the packed game for each desktop, the app for a phone and the packs of a server have the file under the path that the code says.
- **Forgotten?** `tools/bit web NAME`, `pack NAME` and `NAME check` name the file, the place in the code and the line to write. A line whose file is not there ends `web` and `pack`.
- **A package names its own files** in its own `along.txt`: `packages/fray/hall/wall.model` in `packages/fray/along.txt`. Each game that takes the package then has them, and writes nothing.
- **In a game of its own** (`tools/new.sh`) the text is `game/along.txt`, and the paths stay as they are here: `packages/...` and `examples/...` are those of the engine in `bloodbit`, as long as the game has no folder with this name itself.
- **Licences**: `web` and `pack` write the authors into the `CREDITS.txt` of the finished game and warn of a licence that is not known or forbids something. `tools/bit credits --to examples/NAME` puts them into the text in the repository too, and `licences --to examples/NAME` checks them. `tools/bit assets` and the sandbox list these files with the others.
- The site builds the page of a game again when a file that it takes from elsewhere changes.

`package.blood` cannot say this: Blood 0.0.27 refuses an entry that it does not know.

[crosstown](../examples/crosstown/along.txt) takes the people of `tram`, [moonlet](../examples/moonlet/along.txt) the knight of `trek` and the fox of `prowl`, and the cases of [breach](../examples/breach/along.txt) and [farewell](../examples/farewell/along.txt) show models of other examples. `packages/fray/hall` has the fighters of steel and sinew once.

**Two games with the same files**, such as [steel](../examples/steel/along.txt) and [sinew](../examples/sinew/along.txt), which had 31 MB each:

1. Move the files with their texts, and the folder `shared`, into one folder of the package that both take: `git mv examples/steel/teal.model* packages/fray/hall/`.
2. Write the new path into the code of both.
3. Write `packages/fray/hall` into the `along.txt` of both, not into that of `fray`: a third game that wants only its rules would get 31 MB too.
4. `git rm` the copies. A model without clips and the same model with them can be one file: nobody has to play them.
5. `tools/bit credits --to examples/steel`, and the same for `sinew`. Then `tools/bit web steel sinew`, and look at both pages with `tools/bit browser`.

## Known packages

Those in this repository are in the list of `tools/bit package list`. From others there are none yet: open an issue with the address, a tag and one line about it.
