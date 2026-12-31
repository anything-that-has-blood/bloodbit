# Bones and movement for a mesh

A mesh stands still until it has bones, and until each corner of its skin knows which bones move it. Everything here runs on your own computer, on a graphics card with about 8 GB, and most of it needs no card at all. These are our recommendations; the art is your decision. [Other ways to art](art.md).

## What do you have?

| Your figure | Bones | Movement | See it |
| --- | --- | --- | --- |
| **A person with hands** | `rig` with `clean` | [A sentence](#a-movement-from-a-sentence), or clips of another figure | [limber](../examples/limber/limber.blood), [mime](../examples/mime/mime.blood) |
| **A person in the distance**, a statue, a robot | `tools/bit add --rig human`, takes seconds | Clips of another figure | [golem](../examples/golem/golem.blood) |
| **An animal on four legs** | `tools/bit add --rig animal`, takes seconds | `scene.prowl` walks without clips. [A sentence](#an-animal-from-a-sentence) for sitting, lying and eating | [prowl](../examples/prowl/prowl.blood) |
| **A dragon, a griffin**: four legs and wings | `straight`, then `rig` with `clean` | `scene.prowl`, and [a few lines for the wings](sculpt.md#bones-for-a-creature) | |
| **A spider, a crab**, anything on six legs or more | `rig` with `learned` | `scene.prowl` | [prowl](../examples/prowl/prowl.blood) |
| **A jellyfish, a slime, a ghost**: no legs at all | `rig` with `learned` for its arms, or none | [A few lines of code](#without-legs) | [prowl](../examples/prowl/prowl.blood) |
| **A coat, a skirt, a robe** | `skirted.py` | `scene.drape` | [keeper](../examples/keeper/keeper.blood) |

![Five moles with raised hands, and the bones drawn over them](pictures/limber.png)

## All in one list

From words to a figure that moves, on your own card, in about five minutes:

```
# baker.txt
draw   | baker-1    | 11        | 1024x1024 | One whole cheerful baker, exact front view, A-pose ...
draw   | baker-2    | 12        | 1024x1024 | One whole cheerful baker, exact front view, A-pose ...
shape  | baker-mesh | baker-2   | 1024  | 60000 2048
rig    | baker-rig  | baker-mesh | clean |
say    | stand      | round     | 5     | A person stands still, relaxed, with hanging arms, and breathes calmly.
say    | walk       | round     | 5     | A person walks forward, relaxed.
say    | wave       | once      | 4     | A person waves with the right hand.
figure | baker      | baker-rig | 1.75  | stand walk wave
```

```sh
sh tools/models/models.sh make baker.txt made baker-1 baker-2   # the pictures. Stop, and show them to the developer
sh tools/models/models.sh make baker.txt made                   # the rest, with the picture that they chose
```

`figure` puts all together as `made/baker.model`, 1.75 m high, with the three clips. Copy it into `assets/` of the game, with the `.txt` files beside it. `AUTHOR="Your name" LICENCE=CC0-1.0` before the command writes both down. For an animal leave out `rig` and write `figure | fox | fox-mesh | animal 0.65 | Lie Eat`: it turns the mesh to the front and makes the bones from its shape.

![The picture of a baker, then the figure: he stands, walks, kneads and waves](pictures/baker.png)

He kneads on a chair, because the sentence did not say "standing". Say such things.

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
sh tools/models/models.sh get shapes          # once: for the mesh
sh tools/models/models.sh get bones           # once: for the skeleton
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
| **By a model, then repaired** | Under a minute | Each finger moves alone, the shirt stays down, no detail is lost. **Our choice for a person with hands** | The repair of fingers and arms knows persons only. For all others it repairs the places that follow a bone far away, such as a horn that goes with the tail | 3 |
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

`prowl` looks at how far the animal went. Slow ones walk, faster ones trot, then they gallop, and each foot stays where it stands until it steps, on stones and slopes too. `scene.trod(fox)` is true when a foot comes down, for a sound or some dust. On a wall or round a small planet it walks the same way, when the node stands upright there ([bump.md](bump.md#gravity-of-a-place)).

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

`rows` go round the body, here from the open front to the open front. Do not call `sway` for each row: then each one flies on its own and the coat tears. A coat like this has no small folds of its own, and it goes through things that nobody named. `ground: .Some(0.0)` lets the coat lie on the ground when she sits. When coat and legs are grown together, `skirted.py` says so; then draw another picture with a coat that stands away from the legs.

**How fine?** `1536` in a line `shape` makes buttons and laces of a whole person real, and fits on 8 GB when nothing else uses the card. A head alone needed more memory than that and was good at `1024`.

</details>

## Movement

1. **[A sentence](#a-movement-from-a-sentence)** for a person, when you have a graphics card: "A tired person slowly sits down on the ground". It moves like a real one, and you need no set of clips.
2. **[A video](#a-movement-from-a-video)** when words do not say it exactly: film yourself with a phone, and your figure does the same.
3. **Clips of another figure** without a card, or for the style of a toy: `tools/bit add knight.glb --onto mole`. Many free sets, at once.
4. **[Poses in words](poses.md)** for fists and fingers, and for figures that are no person and no animal: you write a few poses, `tools/bit add bow.poses --onto hero` makes the clip.
5. **`scene.prowl`** for everything on four and more legs, and [a sentence](#an-animal-from-a-sentence) for what an animal does when it rests.
6. **The line `acts`** for a monster on four legs that `rig` named: nine clips such as `Bite`, `Roar` and `Die`, calculated in 15 seconds without a card, see [clips for a monster](sculpt.md#clips-for-a-monster).

**Look at a walk from the front and at the feet**, in several moments: legs that cross and feet over the ground do not show from the side.

### A movement from a sentence

```sh
sh tools/models/models.sh get moves               # once, 9.5 GB, no account
sh tools/models/models.sh make moves.txt made
tools/bit add made/sit.glb --onto mole
```

```
# moves.txt: say | name | round or once | seconds, try | the sentence
say | walk | round | 5   | A person walks forward, relaxed.
say | sit  | once  | 5   | A tired person slowly sits down on the ground.
say | hit  | once  | 3 2 | A person throws a strong punch with the right fist.
```

![The mole sits down, sneaks, walks wearily, punches, cheers and dances, each from one sentence](pictures/mime-acts.png)

Each line takes about 15 seconds. `round` cuts out one step that goes on for ever, `once` keeps the whole movement. [mime](../examples/mime/mime.blood) plays twelve of them.

- **Begin with "A person"**, then say what the body does and how: slowly, tired, with the right hand. One thing in each sentence.
- **Not right? Another try**: the second number after the seconds, `3 2`, gives another movement for the same words. Then change the words.
- **Close the fists.** Fingers hardly move, so a punch comes with an open hand. Two lines of [poses over the clip](poses.md#over-another-clip) repair that.
- **Look at the hands.** They know nothing of your figure: with a big nose or belly they go through.

**A place that is fixed** stands in brackets at the end:

```
say | press | once | 4 | A person reaches out with the right hand and presses a button. [2 hand.r at 0.05 0.85 0.35]
say | go    | once | 5 | A person walks forward and stops. [4.5 body at 0.5 1.5]
say | getup | once | 4 | A person gets up from the ground and stands. [0 as sit, end as stand]
```

- `2 hand.r at 0.05 0.85 0.35`: after 2 seconds the hand is there, to the right, up and to the front in parts of the height. `hand.l`, `foot.r` and `foot.l` work too.
- `4.5 body at 0.5 1.5`: the body arrives at this place, to the right and to the front.
- `0 as sit`: it begins with the last pose of the line `sit`. `end as stand`: it ends with the first pose of `stand`. **Use this for clips that follow each other.** Without it, our old woman never got up from the ground.
- The hand comes within about 5 cm. In the game, `scene.reach(hero, "hand.r", button, share)` brings it exactly there, also when your figure has shorter arms, see `Mime.touch` in [mime](../examples/mime/mime.blood).

<details>
<summary>What runs there, and how good it is</summary>

- [Kimodo](https://github.com/nv-tlabs/kimodo) by NVIDIA learned from many hours of recorded people. Its licence lets you use what it makes, also in a game that is sold.
- It reads sentences with a large language model that needs an account and about 17 GB on the card. We take [a small reader](https://huggingface.co/ubaada/kimodo-qwen3-0.6b-adapter) in its place, which learned to give the same answers. Together they need less than 3 GB, and no account.
- We tried 13 sentences: walk, sneak, limp, a weary walk, stand, sit down, punch, shrug, cheer, drink, search, salute, dance. All did what the sentence said, most at the first try. The shrug was very small.
- The feet stay on the ground, and the weight is right. Our poses in words and a small language model failed at the punch and the shrug.
- With a fixed place it runs twice: first free, then with the arm bent to the place of the first run. So the rest of the body fits.

</details>

### A movement from a video

```sh
sh tools/models/models.sh get film                # once, 14 GB, no account
sh tools/models/models.sh make moves.txt made     # the video is made/me.mp4
tools/bit add made/crouch.glb --onto mole
```

```
# moves.txt: film | name | round or once | seconds, from which second | the video, in the folder or with its whole path
film | crouch | once | 4 2 | me.mp4
```

![A man in a video crouches with his arms stretched out, and the mole does the same at the same moments](pictures/film-acts.png)

Each line takes one to five minutes, for at most 60 seconds of video. `round` and `once` do the same as for a sentence.

- **Put the camera down.** With a camera that stands still, a foot on the ground slides 2 to 6 cm in a second. With a camera that moves, it slides up to 70 cm, and the direction can be wrong.
- **Show the whole body, feet too**, in good light. When there are several people, the largest one counts.
- **One movement in each line.** Cut with the two numbers: `4 2` takes four seconds, from the second second on.
- **Look at the clip beside the video**, ten pictures in a second and not one. The height of the ground is made even by itself, and jumps stay.
- **Use only videos that you may use**: your own, or from a site such as [Pexels](https://www.pexels.com/license/) that allows it.

<details>
<summary>What runs there, and what else we looked at</summary>

- [GEM-X](https://github.com/NVlabs/GEM-X) by NVIDIA finds the person, the joints and the fingers. It needs 4 GB on the card. Its licence lets you use what it makes, also in a game that is sold.
- We tried six videos: squats, two dances, a talk with gestures, a karate fighter against the light, a breakdancer. Four were good. The fighter looked in a wrong direction at some moments, and the breakdancer, with a camera that moved, slid.
- **Not for animals.** [MoCapAnything V2](https://github.com/phongdaot/MocapAnything) takes the movement of any skeleton out of a video. We gave it three dogs for a husky: the legs stayed stiff, the steps of the walk were wrong and the feet did not meet the ground. A part of it is also not for games that are sold. `scene.prowl` is better.

</details>

### An animal from a sentence

```
say | Lie | animal | 3 2 | a cat lies on the ground
say | Eat | animal | 3 2 | a horse grazes
```

```sh
tools/bit add made/Lie.poses --onto fox
```

![The fox sits, lies, eats and walks, each from one sentence](pictures/beast.png)

- **Good for what an animal holds**: sit, lie, eat. It takes 5 seconds, and the clip goes round for ever. Make three tries and take the best.
- **Not for the way there.** "Sits down" gives an animal that sits. `scene.play(fox, "Lie", fade: 0.7)` makes the way.
- **Not for walking.** It walks and gallops, but `scene.prowl` is better: its feet stay on the ground.
- **The result is [poses in words](poses.md)**, a text that you can read and change. It fits each animal that has its bones from `--rig animal`: a horse grazes, and our fox eats.

`prowl` and a clip share the legs: `scene.prowl(fox, space, share: legs)`, with `legs` softly down to 0 while the fox lies, and up to 1 again. Without that the legs jump.

<details>
<summary>What runs there, and what else we looked at</summary>

- [Kirin](https://github.com/briannlongzhao/kirin) learned from about 30,000 short videos of animals. It is free, also for a game that is sold, and needs less than 1 GB on the card.
- We tried 12 sentences on the fox. Sit, lie, eat and graze were good at the first or second try, scratching was half good. Digging, jumping and shaking were not.
- It must make ten seconds each time. When we asked for three, the animals stood still. The tool takes the best part.
- [UniMate](https://github.com/Friedrich-M/UniMate) moves any skeleton from a sentence, but its model is not for games that are sold, so we did not try it.

</details>

### From one clip to the next

Three lines take away most of what looks cheap:

```
me.pace = me.pace.lerp(wish, app.seconds * 7.0)     // a person slows down before they stop
app.scene.stride(hero, me.pace)                     // the clips follow the speed
app.scene.plant(hero, me.space)                     // a foot that stands does not slide
```

`stride` alone holds the feet of a person on even ground, also when the body turns round, stops or sets off at once: a foot that stands stays, and then one after the other takes a quick step. `plant` does it on steps and slopes, for figures with more than two feet, and while other clips change: it holds a foot at its place, and lifts one that a clip pulls along the floor. When the new pose is too far away, one foot takes a small step, and then the other. `tools/bit GAME check motion` finds feet that slide and limbs that jump.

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
| **[A sentence](#a-movement-from-a-sentence)**: the `say` lines, with [Kimodo](https://github.com/nv-tlabs/kimodo) | "A tired person sits down", 15 seconds later it does. Weight and feet are right, walks too | Needs a graphics card. Fingers hardly move, and it does not know how thick your figure is |
| **[A video](#a-movement-from-a-video)**: the `film` lines, with [GEM-X](https://github.com/NVlabs/GEM-X) | Exactly what somebody did, with fingers, from a phone | Needs a graphics card and a camera that stands still. Minutes, not seconds |
| **[A sentence for an animal](#an-animal-from-a-sentence)**, with [Kirin](https://github.com/briannlongzhao/kirin) | Sit, lie, eat in 5 seconds, for each animal with `--rig animal`, as a text that you can change | Needs a graphics card. Only poses that it holds |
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
