# Drawing large scenes

What the renderer does so that a game can be large, what it cost, and what comes next. Measured on an RTX 3070 at 1280x720 with 4 samples.

## In a game

- Nodes with the same shape and the same look are drawn together, also when their colours, places and sizes differ. `scene.box(...)` in a loop is enough.
  The card then draws only the copies that are in the picture, so 50,000 trees are fine (`examples/forest`).
- Memory: what `scene.box`, `scene.add` and the like made goes with its node. What you made with `scene.geometry`, `scene.material` or `scene.texture` stays until
  `scene.free_geometry`, `scene.free_material` or `scene.free_texture`. An old name of a freed thing does nothing. `scene.reshape` changes a shape in place.
  In each picture with rays, 66,000 triangles cost 2 ms of the processor when they share their corners and 4 ms when each has its own (Intel Xeon at 2.30 GHz), and the new mesh of the game comes to that.
- One frame has up to 64 lights beside the sun, and 24 shadow pictures for them: a point light needs 6, a spot needs 1. The
  sun has its own. A light that comes too late has no shadow.
- With `scene.many_lamps = true` it has up to 4,096, on every platform. The picture is cut into 20 × 12 × 24 cells, each knows the lamps that reach it, and a pixel asks only those. So a lamp costs where its light falls: give each a `reach` that is no longer than it must be.
- Many large meshes of your own in one frame: `shapes` says how many, `shape(number)` makes one on any thread, and `shaped` gets them all, still before the picture.


## Shadow pictures of lamps stay

A shadow picture of a lamp stays as long as the lamp stands still and nothing in its reach changes. A game does nothing for it. What paints one again, in the same frame:

- the lamp moves, turns, or gets another `reach` or `angle`. Its colour and its energy cost nothing;
- something in its light moves, comes, goes, hides, changes its shape or its material. Of a `scene.many` with up to 512 copies only the copies that changed count;
- a figure bends: one that stands still, plays no clip and is moved by nobody costs nothing, also when others beside it move. A crowd far away lends poses, and a picture is painted when one of the poses in it changed;
- a look whose shadow moves by itself: a shader with `TIME`, a hole that depends on the camera, a picture that the game paints, or bones of your own picture without `stage.Picture.poses`. Its room is painted in each frame, so give `shadow: false` to what sways far from anybody;
- the camera comes so near that the triangles in the picture are too coarse.

What lies beyond the `reach` of a lamp is not in its pictures, so a short reach saves twice.

**Something moves before much that stands**: after three frames a second set of pictures keeps what stands, and only what moves is drawn over a copy of it. That set takes 64 MB more with pictures of 4,096 pixels (`screen.lamp_size`), only while it is needed: it goes after 600 frames without use. On a card without room for it all is painted each time.

`tools/bit GAME report` tells how many of these pictures a frame painted. `tools/bit suburb.cases level lamps look` shows eight rooms with a lamp in each.

## Lamps that know their room

There are pictures for 4 lamps, or for 8 with `scene.lamp_pictures = 48`. A lamp beyond them shines through walls, except when it knows its room:

```blood
let inside = geo.Aabb { at: geo.vec3(-2.0, -2.2, -2.0), size: geo.vec3(4.0, 2.6, 4.0) }
app.scene.lamp(at: .{ y: 2.2 }, reach: 5.5, room: .Some(inside))
```

The box is seen from the lamp and ends at the faces of the walls, the floor and the ceiling. Behind them the light goes out within 8 cm, so a wall must be 10 cm thick or more. It turns and grows with the node of the lamp.

- A lamp with a shadow picture does not use its room: things throw shadows, and light falls through doors. Without one no thing throws a shadow, and no light leaves the room.
- With `scene.many_lamps` one goes over into the other in a third of a second, and the lamp of the room in which the camera stands has the first claim to a picture.
- It costs a few steps for each pixel in reach of the lamp and no memory. What lies behind the walls is no longer shaded.
- Of lamps in a room that is no box, only the box counts. A panel, a spot and a tube have none.

The rooms of `quarters` and `layout` have theirs by themselves. `tools/bit suburb.cases level flats look` shows forty rooms with a lamp in each.

## Now: the card picks the copies

Things with the same geometry and the same material are one draw. Before each frame a compute shader (`packages/render/shaders/sieve.glsl`) looks at
every copy, for the camera and for each shadow picture:

1. Is it in the picture, or does its shadow fall into the picture?
2. How fine must it be there? Each copy gets its own level of its mesh.

It writes lists, and each list is one draw whose length the card knows alone. The processor does nothing for things that stay where they are (see below).
The order of the copies stays the same, so the same frame always gives the same picture.

| Scene | | Triangles | Sun shadow | Solid | The sieve itself |
| --- | --- | --- | --- | --- | --- |
| `city`, 7,000 things | before | 31.1 million | 4.2 ms | 0.75 ms | |
| | now | 0.8 million | 0.22 ms | 0.16 ms | 0.03 ms |
| 95,000 trees (`forest`, but larger) with 2,800 to 4,900 triangles | before | 1735 million | 546 ms | 88 ms | |
| | now | 55 million | 9.9 ms | 12.5 ms | 0.2 ms |

It works by itself, on Vulkan and in a browser. It needs nothing that MoltenVK does not have, but nobody tried it on a Mac. Things that are drawn whole, as before:

- one copy, or fewer than 2,048 triangles in all copies;
- blended things, because their order counts;
- things with a room of their own (`Stage.set_room`: crowds, particles);
- own shaders that set `POSITION`, read `INSTANCE_ID`, or read `INSTANCE_CUSTOM` in `vertex()`. When `vertex()` only moves corners, each copy
  gets twice its room and 2 metres more. A shader that moves them farther must read `INSTANCE_CUSTOM`, or its copies vanish at the rim of the picture.

Figures with bones are picked one by one too, in the picture and in each shadow. Their looks have `render_mode by_bones`, and `Stage.reach` says how many
metres the bones carry corners away, so a figure that falls apart does not vanish either.

`app.menu.ui.screen.sieve = false` turns it off, to compare. The number of triangles in `tools/bit GAME report` comes back from the card two frames
later. A browser does not give it back, so there the number is only that of the things drawn whole.

## Now: things that rest cost nothing

A call such as `move_to`, `turn_to`, `show`, `paint` or `attach` puts its node on a list. The next picture looks only at the nodes on that list and at what they
carry. A copy that changed sends its own row to the card, and not all copies of its shape. A copy that goes away gives its row to the last one.

| 100,000 boxes, a release build | before | now: the processor | now: the whole frame |
| --- | --- | --- | --- |
| nothing moves | 25.5 ms | 0.07 ms | 0.43 ms |
| one box moves | about the same | 0.08 ms | 0.41 ms |
| a group of 500 boxes goes away and a new one comes, in each frame | | 0.41 ms | 0.43 ms |
| a ray through the scene (`scene.cast`, `app.pick`) | 7.2 ms | 0.003 ms | |

- `tools/bit GAME report` has a line for it: `nodes      649 of 100003 are looked at in a frame, the others rest; these changed: stones[] 100 %`.
  `expect report.looked_at < 700` is a limit for a test.
- A call counts as a change also when the value is the same as before. So do not call `move_to` in each turn for a thing that stands still.
- Rays, `app.pick()` and particles that meet the scene ask a tree of boxes. The first question makes the tree, which takes about 50 ms for 100,000 nodes, so ask once in `start` when a game is that
  large. Later the tree takes only what changed.
- Figures with bones that play a clip are looked at in each frame ([#82](https://github.com/anything-that-has-blood/bloodbit/issues/82)).
- `examples/dominoes` has 100,000 stones, of which about 650 move.

## Now: what stands behind something

The camera first gets the copies that were seen in the last picture. Then the card looks how far away that is in each square of 8 x 8 pixels
(`packages/render/shaders/hide.glsl`), and paints in the same frame what is not behind it. So a thing is never missing, also when a door opens:
the pictures with and without this are the same to the last bit.

Measured in `forest`, 47,600 trees, only the camera (the shadows do not change):

| Where | Solid before | Solid now |
| --- | --- | --- |
| Between the trees, at the height of a person | 6.4 ms | 1.2 ms |
| Over the trees, where one sees most of them | 8.3 ms | 7.3 ms |
| 100,000 balls behind a wall | 16 million triangles | 12, those of the wall |

The look costs 0.1 to 0.3 ms, so it turns itself on when about a million triangles are in the picture: it guesses that from 64 copies of each thing.
It counts for the copies that the card picks (above). Things that are drawn whole hide others, but are never hidden themselves.
`app.menu.ui.screen.hide = false` turns it off; the key 2 in `forest` does that.

## Now: meshes with millions of triangles

A mesh with more than 100,000 triangles is not fine or coarse as a whole. The engine cuts it into clusters of at most 128 triangles
(`packages/stage/clusters.blood`). Eight neighbours together become half as many triangles, and are cut again, up to the top. The rim of such a
group stays where it is, and the next groups lie elsewhere, so fine and coarse clusters fit together without a gap; a test counts the open edges.

For each picture the card takes the clusters that are fine enough there, less than one pixel wrong, in the picture and not behind something
(`packages/render/shaders/cut.glsl`), and writes one list of triangles. When a picture would get more than a million triangles, all its clusters get coarser.

| `rocks`: 14 towers of sandstone with a million triangles each | Triangles | The card, all in all |
| --- | --- | --- |
| drawn whole | 70 million | 10.4 ms |
| as clusters | 2.8 million | 2.1 ms, of it 0.8 ms to pick them |

- It works by itself, on Vulkan and in a browser. The key 1 in `rocks` turns it off.
- To cut a million triangles takes a second. Threads beside the game do it, and until then the mesh is drawn whole. In a browser the game waits for it.
- The clusters need about twice the room of the triangles. All of a mesh lies on the card; nothing is loaded in parts.
- Copies count alone, also those of one `scene.many`: the first 64 are cut whatever they cost. When there are more, those that need the most triangles come first, up to 1,024 copies with a million clusters
  in all: 65 with a million triangles each, or 600 with 100,000. All others take their simpler shapes in the same picture, as above: just as exact, but not finer in front than behind. The key 2 in `rocks` puts 240 more towers behind the first ones.
- Looks that the card cannot pick and meshes whose copies have a room of their own take the simpler shapes too.
- A mesh that changes is cut again.

Mesh shaders would only be a faster way for the last step, and neither WebGPU nor MoltenVK has them.

## Fewer pixels

`app.menu.ui.screen.sharpness = 0.5` draws the world with half the pixels each way, a quarter of all. The menus keep all pixels. `app.menu.ui.screen.growth` tells how the picture gets as large as the window:

| `growth` | How | The card, `wheel` at 2560 x 1440 | Apart from a picture with 16 times the pixels: still, moving |
| --- | --- | --- | --- |
| (all pixels, 4 samples) | | 0.64 ms | 1.9, 1.9 to 2.0 |
| `.Stretched` | soft steps between the pixels | | 6.0, 5.9 to 6.0 |
| `.Sharpened`, from the start | finds the edges in the one picture (AMD FSR 1) | 0.53 ms | 5.9, 5.8 to 5.9 |
| `.Gathered` | puts the last pictures together | 1.02 ms, of it 0.6 ms for the way itself | 3.2, 4.9 to 5.8 |
| `.Learned` | a network of NVIDIA puts the last pictures together (DLSS) | 3.39 ms, of it 3.0 ms for the way itself | 3.7, 4.2 to 4.5 |

The last column is the mean difference of a colour, of 255, in a small picture with many thin bars (`paint_tests.blood`). It holds for half the pixels each way. `.Gathered` costs the same for each scene, so it pays when the scene itself costs more than a millisecond.

`.Gathered` (`packages/render/shaders/gather.glsl`) has the idea of AMD FSR 2, but it is our own shader: one pass, and it runs in a browser. The camera moves by a part of a pixel for each picture. What the last pictures showed comes along with the motion of each pixel, and what does not fit any more is dropped. It softens edges too, so it uses neither `samples` nor `smooth`, and it helps with all pixels as well (`sharpness = 1.0`).

- Thin lines that move, or that are much thinner than a pixel of the small picture, can get gaps or flicker a little.
- A moving picture is softer than a still one, and then often only a little better than `.Sharpened`. Glass and smoke have no motion at all: they gather fewer pictures.
- What a shader moves in `vertex()` has no motion until the shader tells it, see [below](#the-old-place-of-a-corner).
- The copies of a `Sheet` have a motion when their stamp is `steady` or when they tell their way (`went`), see [api.md](api.md#menus). Of the others the renderer knows only those that stand still: it looks for a copy at the very same place in the picture before (0.6 ms for 10,000 that move). A copy whose way nobody knows takes nothing from old pictures: no ghosts, but rough edges.
- In a browser the pictures on things are less sharp than on Vulkan, because WebGPU cannot shift their levels.
- `tools/bit` paints 40 pictures of the same moment before a look, so the look shows a still picture.

`.Learned` is **DLSS**, a closed library of NVIDIA, so it is not in this repository. A developer adds it on the own computer:

1. `sh tools/dlss.sh` tells the most important rules of [its licence](https://github.com/NVIDIA/DLSS/blob/main/LICENSE.txt), and `sh tools/dlss.sh accept` downloads it and builds NRI again. `sh tools/dlss.sh remove` takes it away.
   On Windows x64, run `tools\bloodbit.ps1 dlss` to see the licence link. After reading it, `tools\bloodbit.ps1 dlss accept` builds NRI with NGX using CMake and the Visual Studio C++ tools. `tools\bloodbit.ps1 dlss remove` rebuilds without it. Rebuild any games you packed before removal.
   On an RTX card, compare keys 6 and 7 in [wheel](../examples/wheel/wheel.blood) against 4 and 5 during motion, then resize and repeat. Check the packed game with and without `nvngx_dlss.dll` beside it. Windows hardware verification is still open.
   The Linux Vulkan fallback keeps the wheel moving at [half scale](pictures/wheel/half.png), [after resizing](pictures/wheel/resized.png) and at [native scale](pictures/wheel/native.png). The renderer test checks which upscaler actually ran at each size.
2. `tools/build.sh` and `tools/bit` put the library beside the program. A game finds it only there.
3. A game that others get needs its own application number of NVIDIA: `APPLICATION_ID` in the sources of NRI. Now it is the one for trials.

- It works on Linux with an RTX card. Without the library, on an unsupported card, on macOS and in a browser, `.Learned` does the same as `.Gathered`, and no game must ask.
- It is the best one when the picture moves, and thin lines do not flicker. But it takes three milliseconds on an RTX 3070 at 2560 x 1440, so it pays only when the scene itself is heavy.
- It takes a third of the pixels each way, or a half and more. `sharpness = 0.4` becomes 0.5.

Still missing are FSR 2 itself (it writes to pictures in ways that WebGPU does not allow), and XeSS.

## The old place of a corner

`.Gathered`, `.Learned` and motion blur need to know where each corner was in the picture before. The engine knows the way of the matrix, but not what `vertex()` does. A shader that moves corners tells it:

```glsl
vec3 wave(vec3 at, float time) { return at + vec3(0.0, sin(time + at.x), 0.0); }
void vertex() {
    OLD_VERTEX = wave(VERTEX, OLD_TIME);
    VERTEX = wave(VERTEX, TIME);
}
```

- `OLD_VERTEX` is what `VERTEX` was at the end of `vertex()` in the picture before, in the same space. Before `vertex()` it is the corner as the mesh has it, so set it for each corner. The engine adds the way of the matrix and of the camera.
- `OLD_TIME` is the `TIME` of the picture before. In a pause both are the same.
- What comes from a texture or from `scene.give` needs its old numbers too: keep two textures that change places in each turn. When `TIME == OLD_TIME`, nothing moved, whatever the two textures say. The far zombies of `siege` do this (`FAR` in [`horde.blood`](../examples/siege/horde.blood)).
- Models with bones do this by themselves: the picture of the bones has the pose before below the pose of now. A figure that comes, goes or changes its place among the others has no old pose for one picture.
- A shader without `OLD_VERTEX` stays as it was. With `POSITION` it has no effect.

Thin bars that only `vertex()` moves, against the same ones that their matrix moves, with half the pixels each way: 2.56 of 255 apart without it, 0.21 with it (`paint_tests.blood`). The same with bars that a bone moves: 2.24 and 0.04 (`bones_tests.blood` in the package `bloodbit`).
