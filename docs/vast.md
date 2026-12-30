# A picture larger than the card

A map of a whole island, a painted ceiling or the ground of a town can have more pixels than the card has room for. The optional package `vast` cuts such a picture into tiles of 256 x 256 pixels, and only the tiles that the camera sees lie on the card, as fine as it sees them. Up to 65,536 x 65,536 pixels are possible. [`examples/atlas`](../examples/atlas/atlas.blood) has a map of 16,384 x 16,384 pixels on a table.

![A map of islands on a table, with woods, hills and lines of height. It has 268 million pixels, and 48 tiles of them are on the card](pictures/atlas.png)

```blood
struct Island { sheet: vast.Vast<vast.Nobody> }

impl bloodbit.Game for Island {
    fn start(mut app: bloodbit.App) -> Island {
        let me = Island { sheet: vast.open(mut app, "assets/map.vast") }
        let _ = me.sheet.show(mut app, stage.plane(200.0, 200.0), .{ at: .{ y: 0.1 } })
        me
    }
    fn parts(mut me: Island, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.sheet, mut app) }
}
```

`show` takes any mesh whose UV go from 0 to 1 over the picture, also several of them. The node is one as any other. `sheet.material` is the look, and `sheet.leave(mut app)` takes all of it away.

## Where the tiles come from

| | Say | |
| --- | --- | --- |
| A file | `vast.open(mut app, "assets/map.vast")` | read tile by tile while the game runs, also from [packs](packs.md) and from a server |
| A rule | `vast.painted_by(mut app, Chart {}, 16384, 16384)` | other threads paint each tile when somebody sees it; the game needs `fn job(box: u64) { let _ = vast.work_on<Chart>(box) }` |
| Both | `vast.painted_by(mut app, Chart {}, 16384, 16384, vast.Form {}, "assets/map.vast")` | the file when it is there, and the rule when not |

A rule is a `vast.Painter`: `paint(me, level, x, y, wide)` gives the pixels of a square. A pixel of the level 1 is as wide as two of the picture, one of the level 2 as four. Leave out what is finer than a pixel of the level, or the far view flickers. [The map of the example](../examples/atlas/chart/chart.blood) is one page.

**A file comes from `vast.write`**, on all threads: `vast.write(Chart {}, 16384, 16384, "assets/map.vast")?`. For a picture that exists as pixels, the painter is `vast.Image.of(width, height, bytes)`; it needs the whole picture in main memory while it writes. `examples/atlas/make` is a whole program for it. A file has 70 KB for each tile and a third more for the coarser levels: 381 MB for the map of the example. `tools/bit pack` makes it smaller and puts it into the packs. Tiles that are near each other lie near each other there, so a part of a pack has several that are needed together.

## What works by itself

- **The two coarsest levels are always there.** A tile that is late shows the next coarser one, so there is never a hole, only a part that gets sharp some pictures later. Coarse tiles come first, then near ones.
- **Too few places** make all of the picture a little coarser, until the tiles have room. `Form.most` is the number of places, 256 without a word.
- **No tile holds up a turn**: another thread paints it in 36 parts, and a browser with its one thread does for 5 ms of them in each picture, the coarse tiles first.
- **What nobody saw for the longest time** gives its place to a new tile.
- **The processor finds the tiles**, from the triangles of the mesh and from the main camera. Nothing is read back from the card, so it is the same in a browser and on a phone. A mirror and other cameras see the tiles that are there for the main one.
- A tile has a rim of 4 pixels from its neighbours, and at a flat angle a pixel takes four looks, so no line shows where tiles meet.

## A look of your own

Give `Form.look` the text of a shader. `vec4 vast(vec2 uv)` is the colour, and `vec4 vast_tile(vec2 uv)` says which tile shows it and which level would be right:

```glsl
shader_type spatial;
void fragment() { ALBEDO = vast(UV).rgb; ROUGHNESS = mix(0.4, 0.9, vast(UV).a); }
```

`Form.finer` below 0 makes the picture coarser from the start, for a slow disk. The numbers of the look come through `app.scene.give(sheet.material, ..)`.

## Memory

| The map of the example | Memory of the card |
| --- | --- |
| 256 places for tiles | 17.8 MB |
| The table that says where each tile lies | 0.03 MB |
| The whole picture with its smaller copies, packed as other pictures are | 358 MB |
| The same without packing | 1,432 MB |

These sizes are counted, not measured. A card without the packed form takes four bytes for each pixel: 71 MB for 256 places. `app.weight` and `tools/bit GAME report` count the tiles, and the report says how many are there, wanted and missing.

## Not there

- The tiles have a colour with cover, and nothing for bumps or roughness. Take a second picture of the same size with a look of your own for them, or put one number into the cover.
- An RTX 3070 paints the same map in `atlas`, with 0.42 ms for all solid things when all tiles are there. No phone tried it. The tests compare them with the whole picture on the card, drawn by the processor. A page in Chrome, also without a card, shows the same map as the desktop; there a rule painted it, and a file on a server was not tried.
- A picture that changes while the game runs. For that, paint into an ordinary texture with `scene.repaint_part`.
