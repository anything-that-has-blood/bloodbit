# Bones and movement for a mesh

A mesh stands still until it has bones, and until each corner of its skin knows which bones move it. Everything here runs on your own computer, on a graphics card with about 8 GB, and most of it needs no card at all. These are our recommendations; the art is your decision. [Other ways to art](art.md).

## What do you have?

| Your figure | Bones | Movement | See it |
| --- | --- | --- | --- |
| **A person with hands** | `rig` with `clean` | [A sentence](#a-movement-from-a-sentence), or clips of another figure | [limber](../examples/limber/limber.blood), [mime](../examples/mime/mime.blood) |
| **A person in the distance**, a statue, a robot | `tools/bit add --rig human`, takes seconds | Clips of another figure | [golem](../examples/golem/golem.blood) |
| **An animal on four legs** | `tools/bit add --rig animal`, takes seconds | `scene.prowl`, needs no clips | [prowl](../examples/prowl/prowl.blood) |
| **A spider, a crab**, anything on six legs or more | `rig` with `learned` | `scene.prowl` | [prowl](../examples/prowl/prowl.blood) |
| **A jellyfish, a slime, a ghost**: no legs at all | `rig` with `learned` for its arms, or none | [A few lines of code](#without-legs) | [prowl](../examples/prowl/prowl.blood) |
| **A coat, a skirt, a robe** | `skirted.py` | `scene.drape` | [keeper](../examples/keeper/keeper.blood) |

![Five moles with raised hands, and the bones drawn over them](pictures/limber.png)

## The picture decides

A new picture costs seconds, a repair costs hours. Make five or six and choose.

- **A person**: from the front, arms halfway down, legs apart, nothing in the hands. **Count the fingers** in the picture and again on the mesh.
- **An animal**: from the side and a little from the front, **all four legs apart, the tail away from the legs, the head in line with the body**. Ask for "clean simple shapes with smooth surfaces" and "no whiskers".
- **Small things get their own picture.** In a picture of a whole person a hand has about 60 pixels.
- **Look at the mesh from all sides** before you go on, the head from near.

<details>
<summary>What went wrong with our pictures</summary>

- **Count the fingers.** Our first mole had six on one hand, and we saw it only when it waved. Enlarge both hands in the picture and count, and count again on the mesh, from the front and from behind: of our four pictures of a hand alone, one was right.
- **Ask for spread fingers**: "exactly five digits: one thumb and four thick fingers, spread apart with clear gaps". Fingers that touch become one lump, and no bones part them again.
- **Arms halfway down, legs apart**, nothing in the hands. A long coat has no legs for the bones.
- **Look at the back.** The model invents it, and sometimes adds a spike or a strap.
- **A flat face.** Our second fox looked to the viewer. The picture was lovely, but from the front nobody sees how long a muzzle is, so the model made a flat one, turned to the side, and its whiskers became wires. The third picture showed the muzzle from the side, and the head was right.
- **Loose fur on the chest** tears when a leg goes forward. A smooth chest bends.
- **It stands a few degrees aside**, and then it walks like a crab. `tools/models/straight.py` measures that and turns it. Do this before the bones.

</details>

## A person

You need [the same card](meshes.md) as for a mesh from a picture, and Blender.

```sh
sh tools/models/models.sh get shapes          # once
```

```
shape | mole      | mole-1 | 1024  | 60000 2048
rig   | mole-rig  | mole   | clean |
```

Any mesh works, also one that you found or built: put it into the folder as a GLB that looks to the front, along +z. Then bring it in, and give it clips:

```sh
tools/bit add made/mole-rig.glb --name mole --height 1.3 --author "Your name" --licence CC0-1.0
tools/bit add walk.glb --onto mole
```

<details>
<summary>Five ways to the bones of the same mole, compared</summary>

| Way | Time | For | Against | Mole |
| --- | --- | --- | --- | --- |
| **By its shape**: `tools/bit add --rig human` | Seconds | Needs no graphics card, no Blender, nothing to install. Also for [animals](assets.md#a-skeleton-for-a-mesh-without-one) | 21 bones, no fingers. The sides of a wide body go up with the arms | 1 |
| **By a model**, weights as they come | Under a minute | Finds 52 bones, all fingers too, at the right places | The skin tears: fingers pull each other, a fingertip stayed behind, the shirt stands out like a wing | 2 |
| **By a model, then repaired** | Under a minute | Each finger moves alone, the shirt stays down, no detail is lost. **Our choice for a person with hands** | The repair knows persons only: two arms, two legs | 3 |
| **Heat from the bones**: Blender spreads the weights | Under a minute | Clean fingers. Works with any skeleton, also one that you made by hand | It knows distance, not clothes: the shirt gets dents under the arms | 4 |
| **New triangles first**, then as 3 | About a minute more | Even rings round arms and fingers, half the triangles, one closed skin | Thin parts lose detail, and small dark spots can stay where cloth lies on cloth | 5 |

**What surprised us**: a generated mesh has untidy triangles, but they were not the fault. With good weights the old skin bends as well as the new one and looks better. So repair the weights first, and make new triangles only when the figure must become much lighter.

`clean` is way 3, `learned` way 2 and `heat` way 4. A number after the last line, such as `30000`, asks for new triangles first. The palms of a figure from a picture look to the viewer, but clips expect them to look down. The tool turns them; `skinned.py --keep-palms` leaves them.

</details>

## An animal

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/models/straight.py -- made/fox.glb made/fox-straight.glb
tools/bit add made/fox-straight.glb --name fox --rig animal --height 0.65 --author "Your name" --licence CC0-1.0
```

```
app.scene.move_to(fox, walker.at)
app.scene.prowl(fox, space)
app.scene.sway(fox, "tail1", stiff: 2.4, drag: 9.0, widest: 0.35)
```

`prowl` looks at how far the animal went. Slow ones walk, faster ones trot, then they gallop, and each foot stays where it stands until it steps, on stones and slopes too. `scene.trod(fox)` is true when a foot comes down, for a sound or some dust.

![A fox and a small one run over a meadow](pictures/prowl.png)

<details>
<summary>Bones from the shape or from the model?</summary>

We gave the same foxes both and let them walk side by side. In [prowl](../examples/prowl/prowl.blood) you see the winner; press B for its bones.

| | For | Against |
| --- | --- | --- |
| **By its shape**: `--rig animal` | Seconds, no card. Always the same 20 bones with the same names, so the same code fits each animal. The skin stays smooth in a gallop | Three bones for a leg, three for the tail, no ears, four legs only |
| **By a model**: `rig` with `learned` | Finds paws, ears, more tail, and also creatures that are no animal at all | Each picture gives other bones. One fox was good. In the next one the shoulder sat deep in the chest and was far too short: the elbow swelled in each step and pulled the chest along. Neck and head were one bone |

Take the shape first. Take the model when you need toes, ears, a long tail or more legs, draw the bones, and look at the shoulders before you go on. Then names of the bones can differ, and `prowl` finds the legs by itself: they are the ends that are near the ground. When it takes a wrong one, name them: `scene.prowl(crab, space, legs: ["foot1", "foot2"])`.

</details>

## A spider

```
shape | spider      | spider-2    | 1024    | 40000 2048
rig   | spider-rig  | spider-even | learned |
```

Between the two lines, `straight.py` turns the mesh to the front: our spider looked to the side, so it got `--turn -90`. Then `tools/bit add` as for the fox, without `--rig`, and the same `scene.prowl`. You get eight legs with a hip, a knee and an end each, named from the front to the back, `leg1_upper.l` to `leg4_tip.r`.

**The picture**: from above at an angle, the legs spread like a star, "each leg with an upper part that goes up to a knee and a lower part that goes down to the ground". No hairs, no web.

## Without legs

![A jellyfish, a spider and two foxes](pictures/creatures.png)

A jellyfish needs no clip. Its dome gets narrower and higher and wide again, each beat lifts it, and its arms swing after it:

```
app.scene.stretch_to(jelly, bloodbit.vec3(1.0 - closes * 0.13, 1.0 + closes * 0.16, 1.0 - closes * 0.13))
app.scene.sway(jelly, "bone1", stiff: 1.2, drag: 5.0, heavy: 0.3)
```

`Beast.swims` in [prowl](../examples/prowl/prowl.blood) is all of it. A slime that hops and a ghost that floats work the same way, also as a mesh without any bones.

## A face, hands and a coat

**Draw the hand and the head on their own**, each as large as the picture, and put them on. A high collar and a sleeve hide the joints.

![An old woman in a long green coat walks, and the coat swings](pictures/keeper.png)

<details>
<summary>The scripts, and one line for the coat</summary>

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

</details>

## Movement

1. **[A sentence](#a-movement-from-a-sentence)** for a person, when you have a graphics card: "A tired person slowly sits down on the ground". It moves like a real one, and you need no set of clips.
2. **Clips of another figure** without a card, or for the style of a toy: `tools/bit add knight.glb --onto mole`. Many free sets, at once.
3. **[Poses in words](poses.md)** when a hand must be at an exact place, when fingers matter, and for animals: you write a few poses, `tools/bit add bow.poses --onto hero` makes the clip.
4. **`scene.prowl`** for everything on four and more legs.

**Look at a walk from the front and at the feet**, in several moments: legs that cross and feet over the ground do not show from the side.

### A movement from a sentence

```sh
sh tools/models/models.sh get moves               # once, 9 GB, no account
sh tools/models/models.sh make moves.txt made
tools/bit add made/sit.glb --onto mole
```

```
# moves.txt: say | name | round or once | seconds, try | the sentence
say | walk | round | 5   | A person walks forward, relaxed.
say | sit  | once  | 5   | A tired person slowly sits down on the ground.
say | hit  | once  | 3 2 | A person throws a strong punch with the right fist.
```

![The mole sits down, sneaks, walks wearily, punches, cheers and dances, each from one sentence](pictures/mime.png)

Each line takes about 15 seconds. `round` cuts out one step that goes on for ever, `once` keeps the whole movement. [mime](../examples/mime/mime.blood) plays ten of them.

- **Begin with "A person"**, then say what the body does and how: slowly, tired, with the right hand. One thing in each sentence.
- **Not right? Another try**: the second number after the seconds, `3 2`, gives another movement for the same words. Then change the words.
- **Look at the hands.** Fingers hardly move, so a punch comes with an open hand. The hand also knows nothing of your figure: with a big nose or belly it goes through. [Poses in words](poses.md) can close the fist and put the hand at the right place.
- **Persons only.** On an animal it does not work.

<details>
<summary>What runs there, and how good it is</summary>

- [Kimodo](https://github.com/nv-tlabs/kimodo) by NVIDIA learned from many hours of recorded people. Its licence lets you use what it makes, also in a game that is sold.
- It reads sentences with a large language model that needs an account and about 17 GB on the card. We take [a small reader](https://huggingface.co/ubaada/kimodo-qwen3-0.6b-adapter) in its place, which learned to give the same answers. Together they need less than 3 GB, and no account.
- We tried 13 sentences: walk, sneak, limp, a weary walk, stand, sit down, punch, shrug, cheer, drink, search, salute, dance. All did what the sentence said, most at the first try. The shrug was very small.
- The feet stay on the ground, and the weight is right. Our poses in words and a small language model failed at the punch and the shrug.
- It can also go through poses that you give it. We have not tried that.

</details>

### From one clip to the next

Three lines take away most of what looks cheap:

```
me.pace = me.pace.lerp(wish, app.seconds * 7.0)     // a person slows down before they stop
app.scene.stride(hero, me.pace)                     // the clips follow the speed
app.scene.plant(hero, me.space)                     // a foot that stands does not slide
```

`plant` holds a foot at its place while the clips change, and lifts one that a clip pulls along the floor. When the new pose is too far away, one foot takes a small step, and then the other. `tools/bit GAME check motion` finds feet that slide and limbs that jump.

<details>
<summary>All ways to movement, compared</summary>

| Way | For | Against |
| --- | --- | --- |
| **[Clips of another figure](assets.md#clips-for-another-skeleton)**: `tools/bit add knight.glb --onto mole` | At once, many free sets, one style | Made for another body. Toy figures walk like toys. When a clip has no fingers, the hands get a calm pose |
| **Motion capture**: a real person walked | Weight, hips and shoulders are right. The [collection of Carnegie Mellon](http://mocap.cs.cmu.edu) has thousands of takes, free also for games that are sold, but not to be sold as data | A take has a beginning and an end, and no fingers. `walked.py` cuts one round out of it |
| **A calm stand**: `tools/models/standing.py` | Arms and hands hang, it breathes. A toy figure holds its arms far away from its body, and a person with that clip looks tense | One pose for everybody; it needs fingers |
| **[Key poses in words](poses.md)**: `bow.poses`, a few lines that an agent writes, looks at and corrects, as in [GenRA](https://arxiv.org/abs/2612.31658) | Any skeleton, at once, no other program, no card. The feet stay where they stand. Our fox sits down by eight lines | Good for what stands. Walking and fighting look stiff |
| **A script** in Blender: [show.py](../examples/limber/make/show.py) | Each finger alone | More work than words |
| **By hand** in Blender | The best there is, with a good animator | Hours for each clip |
| **[A sentence](#a-movement-from-a-sentence)**: the `say` lines, with [Kimodo](https://github.com/nv-tlabs/kimodo) | "A tired person sits down", 15 seconds later it does. Weight and feet are right, walks too | Needs a graphics card. Persons only, fingers hardly move, and it does not know how thick your figure is |
| **Without bones**: [AnimateAnyMesh](https://github.com/JarrentWu1031/AnimateAnyMesh) moves the corners themselves, from a sentence | No bones needed, 3 to 15 seconds, any shape. The wings of a dragon flapped well | Not for a game yet, see below |

**Without bones, tried.** We gave the spider, the fox and the jellyfish to AnimateAnyMesh, with several sentences and three tries each:

![The spider stands up in place of walking, the tail of the fox crumples, an arm of the jellyfish tears](pictures/anymesh.png)

- "Walking" never became a walk: the spider stood up, the fox only moved its tail.
- Thin parts crumple or tear: a tail, an arm.
- It makes 16 pictures of the movement, which do not go round, and it stores each corner of each one. No bone can hold a thing or stand on a step.
- Meshes with more than about 4,000 corners hardly moved.

Bones, `scene.prowl` and [ten lines of code](#without-legs) are better for all three.

One round of a walk from a recording, as BVH or FBX. With `--once` it keeps the whole take:

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/models/walked.py -- 35_01.bvh walk.glb --name Walk
```

It looks for two moments that are alike, about one second apart, and closes the small gap between them, so that the clip goes round for ever.

</details>

## Look at it

- **Raise both arms** and look at the armpits and the sides of the body. **Make a fist** and look between the fingers. A walk alone hides most faults.
- **Draw the bones**: `scene.find(node, "hand.l")` gives a limb, `scene.world_position` its place, and `scene.sketch.line` a line that is seen through the body. `limber` does it in a few lines.
- **Move a limb from the game**: `scene.turn_by(limb, ...)` comes on top of the clip.

## Also possible

- **One good body for all**: make one figure with clean bones, and dress it for each role with [`scene.wear`](assets.md#bones-for-a-cape). The best way for a game with many people of one size, because each clip fits all of them.
- **A website such as Mixamo**, or Rigify in Blender: you set the joints by hand and see at once when one is wrong. Good for a single important figure.

## Licences

SkinTokens finds the bones and is free for games that are sold. The mesh and the movements keep [their own rules](assets.md).
