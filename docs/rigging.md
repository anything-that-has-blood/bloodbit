# Bones for a mesh

A mesh stands still until it has a skeleton, and until each corner of its skin knows which bones move it. Those two steps are called rigging. We tried five ways on the same mole, and [limber](../examples/limber/limber.blood) shows them side by side: the moles walk, raise their hands, bend one finger after the other, make a fist and wave, and you see their bones. [Other ways to art](art.md).

![Five moles with raised hands, and the bones drawn over them](pictures/limber.png)

## Which way?

| Way | Time | For | Against | Mole |
| --- | --- | --- | --- | --- |
| **By its shape**: `tools/bit add --rig human` | Seconds | Needs no graphics card, no Blender, nothing to install. Also for [animals](assets.md#a-skeleton-for-a-mesh-without-one) | 21 bones, no fingers. The sides of a wide body go up with the arms | 1 |
| **By a model**, weights as they come | Under a minute | Finds 52 bones, all fingers too, at the right places | The skin tears: fingers pull each other, a fingertip stayed behind, the shirt stands out like a wing | 2 |
| **By a model, then repaired** | Under a minute | Each finger moves alone, the shirt stays down, no detail is lost. **Our choice for a person with hands** | The repair knows persons only: two arms, two legs | 3 |
| **Heat from the bones**: Blender spreads the weights | Under a minute | Clean fingers. Works with any skeleton, also one that you made by hand | It knows distance, not clothes: the shirt gets dents under the arms | 4 |
| **New triangles first**, then as 3 | About a minute more | Even rings round arms and fingers, half the triangles, one closed skin | Thin parts lose detail, and small dark spots can stay where cloth lies on cloth | 5 |

**What surprised us**: a generated mesh has untidy triangles, but they were not the fault. With good weights the old skin bends as well as the new one and looks better. So repair the weights first, and make new triangles only when the figure must become much lighter.

## The way we recommend

You need [the same card](meshes.md) as for a mesh from a picture, and Blender.

```sh
sh tools/models/models.sh get shapes          # once
```

```
shape | mole      | mole-1 | 1024  | 60000 2048
rig   | mole-rig  | mole   | clean |
```

`clean` is the repaired way, `learned` and `heat` are the others. A number after the last line, such as `30000`, asks for new triangles first. Any mesh works, also one that you found or built: put it into the folder as a GLB that looks to the front, along +z. Then bring it in, and give it clips:

```sh
tools/bit add made/mole-rig.glb --name mole --height 1.3 --author "Your name" --licence CC0-1.0
tools/bit add walk.glb --onto mole
```

The palms of a figure from a picture look to the viewer, but clips expect them to look down. The tool turns them; `skinned.py --keep-palms` leaves them.

## A face, hands and a coat

A picture of a whole person leaves about 60 pixels for a hand. In our second figure, the [keeper](../examples/keeper/keeper.blood), that gave a hand with three fingers and a face with white blocks for eyebrows. A sharper mesh did not help. **Draw the hand and the head on their own**, each as large as the picture, and put them on:

![An old woman in a long green coat walks, and the coat swings](pictures/keeper.png)

| Script in `tools/models` | What it does |
| --- | --- |
| `handed.py` | One hand for both arms, the other side as its mirror image, in the tone of the face. The sleeve hides the joint |
| `headed.py` | A new head in the size of the old one. A high collar hides the joint |
| `skirted.py` | 24 bones for a coat, a skirt or a robe that hangs free of the legs. It finds the cloth, its open front and a slit by itself |
| `lighter.py` | Fewer triangles and smaller pictures for the game, with the bones kept |

[join.sh](../examples/keeper/make/join.sh) runs them in order, and each file tells its own options. In the game, one line lets the rows of bones swing together and keeps them out of the legs:

```
app.scene.drape(body, ["coat5a", "coat6a", "coat7a", "coat8a", "coat1a", "coat2a", "coat3a", "coat4a"], open: true, heavy: 0.6, around: [("upper_leg.l", "lower_leg.l", 0.12), ("upper_leg.r", "lower_leg.r", 0.12)])
```

`rows` go round the body, here from the open front to the open front. Do not call `sway` for each row: then each one flies on its own and the coat tears. A coat like this has no small folds of its own, and it goes through things that nobody named. When coat and legs are grown together, `skirted.py` says so; then draw another picture with a coat that stands away from the legs.

**How fine?** `1536` in a line `shape` makes buttons and laces of a whole person real, and fits on 8 GB when nothing else uses the card. A head alone needed more memory than that and was good at `1024`.

## Before the bones

The picture decides here too, and a new picture costs seconds.

- **Count the fingers.** Our first mole had six on one hand, and we saw it only when it waved. Enlarge both hands in the picture and count, and count again on the mesh, from the front and from behind: of our four pictures of a hand alone, one was right.
- **Ask for spread fingers**: "exactly five digits: one thumb and four thick fingers, spread apart with clear gaps". Fingers that touch become one lump, and no bones part them again.
- **Arms halfway down, legs apart**, nothing in the hands. A long coat has no legs for the bones.
- **Look at the back.** The model invents it, and sometimes adds a spike or a strap.

## Movements

The bones are half of it. Stiff or borrowed movement makes a good rig look poor. **Look at a walk from the front and at the feet**, in several moments: legs that cross and feet over the ground do not show from the side.

| Way | For | Against |
| --- | --- | --- |
| **[Clips of another figure](assets.md#clips-for-another-skeleton)**: `tools/bit add knight.glb --onto mole` | At once, many free sets, one style | Made for another body. Toy figures walk like toys. When a clip has no fingers, the hands get a calm pose |
| **Motion capture**: a real person walked | Weight, hips and shoulders are right. The [collection of Carnegie Mellon](http://mocap.cs.cmu.edu) has thousands of takes, free also for games that are sold, but not to be sold as data | A take has a beginning and an end, and no fingers. `walked.py` cuts one round out of it |
| **A calm stand**: `tools/models/standing.py` | Arms and hands hang, it breathes. A toy figure holds its arms far away from its body, and a person with that clip looks tense | One pose for everybody; it needs fingers |
| **A script**: [show.py](../examples/limber/make/show.py) | Exact, small, easy to change. The best way for hands and gestures | Walking and fighting look stiff |
| **By hand** in Blender | The best there is, with a good animator | Hours for each clip |
| **From words**: models such as [Kimodo](https://github.com/nv-tlabs/kimodo) | "A tired man sits down" | We have not tried it. It needs an account for one of its parts |
| **Key poses by an agent**, as in [GenRA](https://arxiv.org/abs/2612.31658): it reads the bones, writes a few poses, looks at pictures and corrects them | Any skeleton, words are enough | We used the idea by hand for `show.py`, not yet as a tool |
| **Without bones**: [AnimateAnyMesh](https://github.com/JarrentWu1031/AnimateAnyMesh) moves the corners themselves | Shapes without limbs | Not tried. No limb to hold a thing or to stand on a step |

One round of a walk from a recording, as BVH or FBX:

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/models/walked.py -- 35_01.bvh walk.glb --name Walk
```

It looks for two moments that are alike, about one second apart, and closes the small gap between them, so that the clip goes round for ever.

## Also possible

- **One good body for all**: make one figure with clean bones, and dress it for each role with [`scene.wear`](assets.md#bones-for-a-cape). The best way for a game with many people of one size, because each clip fits all of them.
- **A website such as Mixamo**, or Rigify in Blender: you set the joints by hand and see at once when one is wrong. Good for a single important figure.

## Look at it

- **Raise both arms** and look at the armpits and the sides of the body. **Make a fist** and look between the fingers. A walk alone hides most faults.
- **Draw the bones**: `scene.find(node, "hand.l")` gives a limb, `scene.world_position` its place, and `scene.sketch.line` a line that is seen through the body. `limber` does it in a few lines.
- **Move a limb from the game**: `scene.turn_by(limb, ...)` comes on top of the clip.

## Licences

SkinTokens finds the bones and is free for games that are sold. The mesh and the movements keep [their own rules](assets.md).
