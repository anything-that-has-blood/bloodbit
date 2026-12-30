# The shadow of the sun in pages

A sun has [four shadow pictures in steps](api.md). Each covers a longer way than the one before, so a far shadow has few pixels: it gets soft, and thin things lose theirs. With `pages: true` the sun has one very large shadow picture in their place, as fine as the picture that the player sees, near and far. Only the parts that the camera looks at are painted, and a part stays as it is until something in it changes.

```blood
app.scene.sun(at: .{ x: 8.0, y: 9.0, z: 5.0 }, reach: 400.0, pages: true)
```

Say it in `start`, so that a finished game has its shaders. `scene.show` of a sun with `pages` and of one without it changes between both: the key 1 in [city](../examples/city/city.blood). The [cases](sandbox.md) `tools/bit city.cases open` have a fence of thin bars, a ball that rolls and a way along the street, with a button for the pages.

## When to take it

| Take it | Stay with the steps |
| --- | --- |
| a large world that stands still: a town, ruins, rocks, a room with sun through a grid | the sun moves in each picture: then everything has the steps, and the pages only cost memory |
| long views with shadows that must stay sharp | nearly everything moves, or bends in the wind |
| thin things: fences, cables, railings | the game is for phones or a browser first |

The sun of a day that goes by moves in small jumps: turn it each few seconds, not in each picture. After a jump the pages need some pictures, and the steps have the shadows until then, a little softer.

## What works by itself

- **Things that move** stay in the steps, and a pixel is dark when either of both says so. A thing that stood still for 20 pictures goes into the pages. When it moves again, or goes away, its pages are painted anew in the same picture.
- A look that changes its corners or its holes with `TIME`, with the camera, with a number of the whole game or with bones counts as a thing that moves.
- **A page that is not there yet** shows the next coarser one. The coarsest level is always there as a whole, so there is never a hole, only a shadow that gets sharper some pictures later.
- **Between a fine and a coarse page** the shadow goes over softly, inside one page.
- **Too few pages** for a picture make all of them a little coarser, until they are enough.
- `wide` of the sun, haze with beams (`Fog.beams`) and blended things read the pages too.
- **What cannot do it has the steps as before**: a browser, a phone, a flat camera, all cameras beside the main one, pictures with `scene.hybrid` or `scene.ray_tracing`, and a card setting without room for 128 pages.

## Memory

| | Pixels | Memory of the card |
| --- | --- | --- |
| The four steps | 4,096 x 4,096 | 64 MB |
| 256 pages below them | 256 x 256 each | 64 MB more |
| The table of the pages and the notes of the card | | 0.1 MB more, and 0.7 MB in a game without `scene.many_lamps` |
| The same sharpness in whole pictures, for a reach of 400 m | 9 of 7,936 x 7,936 | about 2,200 MB |

These are the sizes of the pictures, counted and not measured. A game that has no sun with `pages` takes none of it and has the same shaders as before.
`app.menu.ui.screen.shadow_pages` is the number of pages: 0 turns them off, for a setting of the player, and 128 are the fewest. A phone starts with 0. `screen.shadow_size` is the size of the steps. Both together end at 8,192 pixels.

**On an RTX 3070** the whole picture of `city` at 1280 x 720 takes 0.71 ms with pages, 0.85 ms with the four steps and 1.12 ms with one picture, when the camera stands still. Nobody measured it with a moving camera yet. What can be counted: when the camera and the things stand still, a picture paints no page and nothing into the steps.

## How it works

`packages/render/pages.blood` decides, `shaders/pages.glsl` notes what is needed, and `shaders/pages_seen.glsl` is what the looks read.

1. Round the camera lie up to 14 levels, seen from the sun. The finest has pixels of 2 mm, and each next one is twice as coarse. A level has 32 x 32 pages of 256 x 256 pixels, the coarsest 8 x 8. A page has a rim of 4 pixels that its neighbours have too, so that a soft shadow never reads beside it.
2. After the solid things are painted, a compute shader takes each second pixel each way, asks how large it is in the world, and writes the number of the picture for its page. The answer comes back two or three pictures later.
3. The processor gives each page a place: pages that are there stay, the coarsest get theirs first, and those that nobody needed for the longest time make room.
4. Up to 32 pages are painted in one picture, in up to 8 groups of 2 x 2 neighbours. The [sieve](drawing.md#now-the-card-picks-the-copies) makes one list of copies for each group. Pages with something that is gone come first, and twice as many of those.
5. A table with the place of each page goes to the shaders, only when it changed.

After "Virtual Shadow Maps" of the Unreal Engine, and Ola Olsson and others, "Efficient Virtual Shadow Maps for Many Lights" (2014).

A hidden game paints the same turn 24 times before `look`, and `BLOODBIT_SPARING=1` draws the last 40 pictures, so that the pages are there in what you see.
