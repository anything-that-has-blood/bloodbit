# Build a model in Blender from a picture

For things that people make: chests, doors, tools, furniture, machines, houses. An agent draws a picture first, then writes a script that builds the thing in [Blender](https://www.blender.org), and compares the two until they agree. The result has clean edges, few triangles, and parts
that move: a lid, a wheel, a drawer. [Other ways to art](art.md).

Without a picture an agent builds from memory, and that gives the dull grey boxes that everybody knows. **The picture is the plan**: it has the proportions, the bevels, the number of nails, the colour of the wood.

**Agents: offer [code before Blender](art.md#code-before-blender).** The package `build` makes such things without Blender when plain colours are enough. This page is for models that need pictures of their own.

## The way

1. **A picture.** Own art, a photo that you may use, or words:

   ```
   draw | chest | 1 | 1024x1024 | 3D game prop, one single object, three-quarter view from the front left and slightly above, plain light grey background, flat even light without shadows, nothing else. A closed treasure chest with a round lid, thick oak planks, two dark iron bands, one large brass lock.
   ```

   `sh tools/models/models.sh make words.txt made` draws it ([once before that: `get pictures`](sprites.md#the-way)). Make two or three and let the developer choose.
2. **Read the picture before you write code.** Note the size in metres, how wide it is to how high, the parts, what lies over what, the materials, and what makes it look good. Then the parts that must move.
3. **Write the script**, large shapes first: [chest.py](../examples/hoard/make/chest.py) is a whole one.
4. **Compare**:

   ```sh
   blender -b --factory-startup --python-exit-code 1 -P tools/models/build.py -- chest.py --like made/chest.png --sheet sheet.png
   ```

   The sheet shows the picture, your model from the same side, and three more views. It also says how much of the outline is alike. Name the largest difference, repair it, and go again. Three to five rounds are normal. Proportions first, then bevels, then small parts, colour last.
5. **Bake and bring it in**:

   ```sh
   blender -b --factory-startup --python-exit-code 1 -P tools/models/build.py -- chest.py --out chest.glb
   tools/bit add chest.glb --author "Your name" --licence CC0-1.0
   ```

   The materials of Blender become one set of pictures: colour, roughness, metal and relief.

## The helpers

`build.py` gives a script these words, and all of Blender's own (`bpy`). The front looks to -Y, a unit is a metre, the ground is at `z = 0`.

| Helper | For |
| --- | --- |
| `box` | planks, plates, corners; `bevel` rounds the edges, `uneven` makes it look made by hand |
| `turned` | anything round: a nail, a wheel, a jug, a column |
| `tube` | something that follows a line: a handle, a rope, a band over a lid |
| `slab` | a flat piece with any outline: a gable, a lock, a blade |
| `mirrored` | the same thing on the other side |
| `worn` | a material with grain, lighter edges and dirt in the corners |

Parts with the same `parent` become one thing with its name, and the origin of the parent is the hinge. The game finds it and turns it:

```blood
if app.scene.find(chest, "Lid") is .Some(lid) { app.scene.turn_to(lid, .{ x: open * -1.5 }) }
```

## What makes it look good

- **Nothing real has a sharp edge.** A bevel that catches the light does more than any picture.
- **Exaggerate a little.** Thicker planks, larger nails, a bigger lock: a player sees the thing from five metres away.
- **Break the regularity.** Planks of different widths, a few millimetres of unevenness, no two boards in the same brown.
- **Let parts overlap** as they would in a workshop: iron lies on the wood, nails stick out of the iron.
- **Darker and less colourful than you think.** Fresh colours from a script look like plastic.
- **Look at the back and from above** too. The picture does not show them, the game does.

For creatures, people, cloth and rocks this way is slow and the result stiff: take [a mesh from a picture](meshes.md).
