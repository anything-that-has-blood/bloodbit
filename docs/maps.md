# True land from map data (package `maps`)

`tools/bit maps GAME` makes the land of a true place: heights, what covers the ground, level runways and lakes, and on request roads, rails, rivers and houses. It repairs the data, tells what it repaired and what is missing, and shows the land from above.
It is a tool: the game gets files and never names `maps`. It reads them with [`land`](land.md) and [`roads`](roads.md). [`examples/engadin`](../examples/engadin/engadin.blood) is a walk through 20 x 20 km of Switzerland made this way.

![A lake with a town on its shore, woods and high mountains behind it](pictures/engadin.png)

An RTX 3070 paints the same picture, in 2.5 ms at 1280 x 720 with 6.8 million triangles.

```sh
tools/bit maps find samedan                       # the latitude and longitude of airports and their towns, in place of a search by name
tools/bit maps new my-game 46.474 9.894 20        # writes my-game/place.toml: 20 km round that place
tools/bit maps my-game                            # makes my-game/land
tools/bit maps my-game town -1900 -6300 300 my-game/centre.toml   # the true houses and streets of 300 x 300 m, for `layout`
tools/bit maps sources                            # where the data comes from, and what a game with it must do
```

```toml
# place.toml
name = "Upper Engadin"
at = [46.474, 9.894]            # the middle: latitude and longitude
km = 20                         # one side. Tiles can make it somewhat longer
cell = 20                       # metres between two heights in the files
lines = ["overture"]            # roads, rails, rivers and houses. They bring duties, see below; without this line they stay out
```

| Field | What it says |
| --- | --- |
| `kind` | `"Tiles"`: small files for [`land.Tiles`](worlds.md#land-that-loads-in-parts). `"Field"`: one `heights.r16` and one `uses.raw` for a small land with `land.Field`; `across` in `chart.toml` is the count of its heights along a side. `"Globe"`: sheets in degrees for a [round world](globe.md#tiles-from-files) |
| `heights` | sources, the best one first: `["mine", "copernicus"]`. The next one fills what the one before does not know, without a step between them |
| `uses` | sources for what covers the ground, `["worldcover"]` |
| `airports` | `true`: runways become planes |
| `lines` | sources for roads, rails, rivers and houses: `["overture"]`, or files of OpenStreetMap of your own |
| `ways` | the kinds of ways that come in, at first `["motorway", "main", "road", "street", "rail"]`. There are also `lane`, `track`, `path` and `tram` |
| `pictures` | sources for a picture from above: `["sentinel"]`, or GeoTIFF files with colours of your own |
| `days` | the days that the picture may come from, `"2025-07-01/2025-08-31"`. Without it they are those of a summer |
| `to` | the folder for the files, `"land"` |
| `[source.NAME]` | files of your own: `files`, `title`, `licence`, `author`, `address`, `notice` |

- **What comes out** in `land`: `chart.toml` (place, size, lowest and highest ground), `LEVEL.X.Z.r16` (heights) and `LEVEL.X.Z.use` (what covers it) for each tile, `runways.toml`, `lakes.txt`, and a `NAME.source.txt` for each source.
  With `lines` also the folder `ways`: `ways.txt` and `kinds.toml` (the net), `outlines.txt` (houses, waters, rivers), `LEVEL.X.Z.bed` (room for the ways in the ground) and `LICENCE.txt`. With `pictures` also `above.png` and `colours.toml`.
  With `kind = "Globe"` the heights, uses and lakes lie in `DEEP.SIDE.X.Y.sheet`, with their list `sheets.txt`.
  20 x 20 km with a height each 20 m are 4 MB in 170 files, and 5 MB in 240 files with 210 km of ways and 5,900 houses.
- **The answer** is a list and a picture, `dist/GAME-land.png`: north is up, the black line in its corner has a round length in metres. Look at it before you build on the land.
- **Only what changed is made again.** What came from a server stays in `dist/maps`, what was worked out in the store of [`kiln`](kiln.md), and a file is written only when it has other bytes. A larger `km` round the same middle goes on from there.
- A call takes at most 400 MB from servers: `tools/bit maps GAME most 1000` allows more. 20 km need 20 MB, with `lines` 36 MB, and a clear picture from above 10 MB more.
- Keep `place.toml` in the repository of the game, and the files too when they are small. `tools/bit maps GAME` makes them again on each computer.

## In the game

```blood
struct Hills { terrain: land.Terrain = land.Terrain.new("examples/engadin/land", 4) }

impl land.Ground for Hills {
    fn files(me: Hills, form: land.Form, tile: land.Tile) -> Vec<str> { land.Ground.files<land.Terrain>(me.terrain, form, tile) }
    fn read(mut me: Hills, form: land.Form, tile: land.Tile, move files: Vec<Vec<u8>>) { land.Ground.read<land.Terrain>(mut me.terrain, form, tile, move files) }
    fn height(me: Hills, x: f64, z: f64) -> f32 { land.Ground.height<land.Terrain>(me.terrain, x, z) + bumps(x, z) }
    fn cover(me: Hills, site: land.Site) -> [f32; 4] { let much = me.terrain.shares(site.x, site.z); ... }        // in the order of `land.USES`: wood, shrub, grass, field, town, bare, snow, water, marsh, moss
}

let chart: land.Chart = app.content("examples/engadin/land/chart.toml")
chart.form()                                       // for `land.Tiles.new`
chart.earth(at)                                    // latitude and longitude of a place of the game
chart.place(land.Earth { lat: 46.5, lon: 9.84 })   // and back, at height 0
```

- **Ways**: `land.Terrain.new(FOLDER, 4, "FOLDER/ways")` cuts and fills the ground for roads, rails and rivers where its steps are at most 5 m. `terrain.lane(x, z)` tells the nearest way and how far its edge is: no tree on a road, stones beside it.
- **The net**: `net.add_drawn(roads.read_drawn(bytes))` adds `ways.txt` to a `roads.Net` with the kinds of `kinds.toml`, so cars, trains and signs of [`roads`](roads.md) work there. `drawn.near(at, 900.0)` takes only a part of it.
  A whole land has thousands of ways: the example makes one mesh for each square of 640 m and shows only near ones.
- **Outlines**: `land.outlines(bytes)` gives houses with their height and ground, waters, and rivers with `river.water(colour)` as a mesh. How houses look is the choice of the game: the example puts a box with a roof on each.
- **Houses with rooms**: `tools/bit maps GAME town X Z METRES FILE.toml [KIND]` writes the true houses of a square as [changes by hand of `layout`](layout.md#changes-by-hand), each with its place, turn, size, floors and the name of its street, and the streets into `FILE_streets.toml`.
  Name them in the rules as `hands = ["FILE.toml"]` and `more = ["FILE_streets.toml"]`; the rules say what rooms the kind `house` has and what the kinds of ways are, with a small `bend` and a large `climb` for mountains. The place X, Z is the middle of that world.
  A house stays out, and the answer counts it, when it is smaller than 5 m or longer than 45 m, touches another one, or has no free way to a street within 38 m: rows of old houses in the middle of a town are such ones. `tools/bit layout GAME faults` names what is left, for example a corner that is too sharp.
- **Colours**: `above.png` has one point for each height, north is up, 20 m wide in the example. Use it for a map in the menu, for far ground, or as the measure for your own paints. `colours.toml` says the mean colour of wood, grass, rock and the rest, so that painted ground looks like that country.
  A point of 10 m shows no road: near the player the ground still comes from `terrain.use_of` and paints.
- **Lakes and runways**: `land.lakes(bytes)` with `lake.mesh(colour)`, and `land.Runway` in `runways.toml` with `runway.mesh(colour)`. No map knows how deep a lake is, so its floor goes down softly from the shore.
- The named place is the middle of the world: x goes to the east, z to the south, y is the height above the sea in metres.
- Between two heights of the files the ground is soft. Small bumps, stones, grass and trees come from the rules of the game: `terrain.use_of(x, z) == .Wood` says where trees stand.
- **It fits to the metre.** `land.Frame` counts metres from the middle ("transverse Mercator" on the ellipsoid of GPS): 10 km away a metre is a millionth too long, 100 km away an eighth of a thousandth. `Frame.xy` and `Frame.earth` go there and back to a millimetre, also for UTM.
- For a round world write `kind = "Globe"`: each height lies at its latitude and longitude, and near the rim the land goes over into the ground of your rules, see [Tiles from files](globe.md#tiles-from-files). The ways of the map do not cut into this ground yet, and its rivers are a painted bed without water. Those that your rules know do: [Roads and rivers](globe.md#roads-and-rivers).

## What it repairs

| What | How |
| --- | --- |
| Holes in the heights | from the next source, bent so that no step is left at the seam; what nobody knows comes softly from the rim. Beside the squares of Copernicus is sea, at 0 m |
| Needles and wells | a single height that is steeper than 63 degrees to all sides takes the mean of its neighbours |
| Lakes | water that is wide enough becomes level, and its shore does not lie below it. Rivers go on downwards |
| Trees | satellites measured the tops of the woods. The rims of all woods say how high the trees are, and the ground below them goes down by that much |
| Ways | they climb evenly and no steeper than their kind may, a bridge and a tunnel go straight from end to end, and the ground comes up or down to them |
| Clouds | when one day is clear, the picture is that day. Else each place takes the middle one of its colours from up to six days, so clouds go away and their shadows too. The answer names the days and how much stayed hidden |
| Seams between pictures | each day and each file gets the mean and the strength of colour of the first one, and the last step at a seam goes away softly |
| Runways | a plane with the climb of the true one, and soft ground round it |

Each repair stands in the answer with its place in the game.

- **Copernicus has the height of what stands on the ground.** The woods are corrected by their mean, `tops = false` at a source of your own turns that off, and large houses are still bumps. For bare ground take the terrain model of an office for maps as a source of your own.
- It does not know bridges and tunnels: a valley below a high bridge can be filled.
- Two roads that cross without a crossing in the map lie at the same height when no bridge is marked there.

## Data of your own

```toml
heights = ["office", "copernicus"]

[source.office]
files = ["maps/dtm_1.tif", "maps/dtm_2.tif"]       # paths from the folder where the command runs, or https addresses
title = "Terrain model 2 m"
author = "The office for maps"
licence = "CC-BY-4.0"
address = "https://example.org"
```

- **A path on Windows**: write `/` in place of `\`, as in `"C:/maps/town.tif"`, or put it between single quotes, `'C:\maps\town.tif'`. Between double quotes a `\` begins a sign, and the command says so.
- **GeoTIFF**, also as BigTIFF and "cloud optimized": from an address only the blocks of the place come. Whole numbers and numbers with a point of 8 to 64 bits, in strips or tiles, plain, LZW, Deflate or Zstandard, with predictors.
- Places in degrees (EPSG:4326, 4258), UTM (326xx, 327xx, 258xx, 269xx) or those of web maps (3857). For another one the answer names the command that changes it.
- **OpenStreetMap**: a source for `lines` has files `.osm` or `.osm.pbf`, for example a part of a country that you downloaded: `[source.town]`, `files = ["maps/town.osm.pbf"]`, `licence = "ODbL-1.0"`. Lakes, woods and houses in several lines ("multipolygon") come in with their holes, unless a part of them is not in the file.
- A source for `uses` says what its numbers mean: `means = ["wood 1", "wood 2", "water 7"]`. Without it they are those of WorldCover.

## What a game with this data must do

Read on 2026-12-29. This is what we understood, and no advice of a lawyer: read the terms yourself before you sell a game. `tools/bit credits --to GAME` writes the words into the `CREDITS.txt` of the game; show them there where the player finds them, for example in the menu.

| Source | Terms | Duty of the game |
| --- | --- | --- |
| [Copernicus DEM GLO-30](https://dataspace.copernicus.eu/explore-data/data-collections/copernicus-contributing-missions/collections-description/COP-DEM), heights | a free licence of its own: copy, change, combine and give on, also for money | Show its notice (`copernicus.source.txt` has it), do not write as if the European Union or ESA stood behind the game, and hand the same terms on with the data |
| [ESA WorldCover 2021](https://esa-worldcover.org), what covers the ground | CC BY 4.0 | Name it with the licence and say that it was changed |
| [OurAirports](https://ourairports.com/data/), runways | public domain | Nothing |
| [Sentinel-2](https://sentinels.copernicus.eu/web/sentinel/terms-conditions), pictures from above | free, also changed and for money | "Contains modified Copernicus Sentinel data [year]". with the year of the pictures: `sentinel.source.txt` has it |
| [Overture Maps](https://docs.overturemaps.org/attribution/), roads, rails, rivers and houses, made from [OpenStreetMap](https://www.openstreetmap.org/copyright) and others | [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) | See below. Name "OpenStreetMap contributors, Overture Maps Foundation" and the givers that `overture.source.txt` lists |

**OpenStreetMap wants more than a name.** A game may use it, also for money, but:

1. It says "© OpenStreetMap contributors" where a player sees it (a start screen, the menu or the credits), that the data stands under the ODbL, and links openstreetmap.org/copyright.
2. Data that was made from it, such as a list of roads for the game, stays under the ODbL. Whoever gets the game may ask for that data in a form that programs can read, or for the way it was made. Files beside the game or in a public repository are enough.
3. No lock and no other terms may keep players from that data, unless an open copy lies beside it.
4. It must not be mixed into one collection with data whose terms do not allow this. It may lie beside such data.

It is not clear whether the packed roads of a finished game are such data or a "produced work", which is free of points 2 and 3. Take the careful way: treat them as data.

So the command keeps all that comes from these maps in the folder `ways`, with a `LICENCE.txt` of its own, and puts nothing of it into the heights or into `chart.toml`. Remove `lines` and the folder, and the land has no such duty any more. Leave the folder as open files beside the game, or in a public place that the credits name.
Only the servers of Overture are asked for it: those of OpenStreetMap itself are not made for games, and a file of your own takes their place.

**The command refuses** a source without a licence, with one that forbids changes or a game that earns money (`ND`, `NC`), and with one that it does not know. It knows CC0, public domain, PDDL, CC BY, CC BY-SA, ODC-BY, ODbL, dl-de/by-2-0, dl-de/zero-2-0, etalab-2.0, OGL-UK-3.0, and `own` for your own work.
With CC BY-SA the files of the land stand under the same licence.

- Overture keeps only its last two releases. The files in your repository stay as they are until you call the command with an empty `dist/maps`; the list of releases is asked for again after 30 days.
- The questions to servers contain only the names of files, and `map-tool/1.0` as the name of the program.
