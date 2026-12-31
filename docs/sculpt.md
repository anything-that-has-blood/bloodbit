# A model in fine detail from a sentence

One sentence becomes a model whose scales, roof tiles and window bars are real forms: a dragon, an inn, a statue. All models run on your own computer, and games that are sold can use the result.

![A griffin, a dragon, an inn and a mill in the engine, each made from one sentence](pictures/sculpt.jpg)

**[Turn the models, see their triangles and compare them with their drawings](https://anything-that-has-blood.github.io/bloodbit/docs/sculpt/compare/)**, at the same angle and step by step.

[![The drawing of the tortoise on the left, and its model on the right](pictures/sculpt_page.jpg)](https://anything-that-has-blood.github.io/bloodbit/docs/sculpt/compare/)

**Take it for the few things that a player sees near**: the boss, the house in the middle of the village. It needs about 25 minutes of the graphics card for each. For the rest, [`shape`](meshes.md) goes the same way in 8 minutes, with softer small forms.

- [The quick way](#the-quick-way)
- [How it works](#how-it-works), with a picture of each step
- [The sentence](#the-sentence)
- [Bones for a creature](#bones-for-a-creature)
- [When it goes wrong](#when-it-goes-wrong)
- [What we compared](#what-we-compared)
- [Licences](#licences)

## The quick way

You need Linux or WSL, an NVIDIA card with 8 GB, 32 GB of main memory, 45 GB of room on the disk, and `git`, `curl`, `unzip` and [uv](https://docs.astral.sh/uv/), which comes by itself when you have nix. [Bones](#bones-for-a-creature) need 9 GB more.

```sh
sh tools/models/models.sh get shapes        # once: 42 GB of programs and models, about an hour with 100 Mbit/s
```

It ends with a line that begins with "ready". All of it lies in `~/.cache/bloodbit/models`, or in the folder that `BLOODBIT_MODELS` names. To remove it, delete that folder: your own models are not in there. When a download stops or stands still for more than ten minutes, press Ctrl+C and use the same command again: it goes on where it stopped.

Write a file `words.txt`. Each line is one step: what to do, the name of the result, where it comes from, the size, the words. The words of `draw` are one long line: copy a whole one from [the sentence](#the-sentence) and change it.

```
draw   | dragon-1 | 1        | 1440x1200   | Photograph of a finely detailed collector statue of one whole dragon ...
draw   | dragon-2 | 2        | 1440x1200   | Photograph of a finely detailed collector statue of one whole dragon ...
sculpt | dragon   | dragon-2 | 150000 4096 |
```

```sh
sh tools/models/models.sh make words.txt made dragon-1 dragon-2     # the drawings: one or two minutes each
sh tools/models/models.sh make words.txt made dragon                # the model: about 25 minutes
tools/bit add made/dragon.glb --height 5 --texture 2048 --author "Your name" --licence CC0-1.0
```

In the folder of a game these commands begin with `bloodbit/tools/`. Then `app.model("dragon")` puts the model into the scene.

**Stop after the drawings and look at them**, or show them to the developer. The third word of `draw` is a number for chance: another number gives another drawing. The model is as good as its drawing, and a new drawing is cheap. Without names at its end, `make` makes all that is not there yet, in one go.

`sculpt` makes `made/dragon.glb`, 30 to 45 MB: 150,000 triangles, colours, a normal map and the shade in its corners, each 4096 pixels wide. `tools/bit add` brings it into the game. With `--texture 2048` it takes 27 MB on the card, and near the camera you still see each scale.

| For | `sculpt ... \| SIZE` | `--texture` |
| --- | --- | --- |
| The one thing that fills the picture | `150000 4096` | `4096` |
| A large creature, a house | `150000 4096` | `2048` |
| Something that stands in many places | `40000 2048` | `1024` |

The engine makes simpler shapes for the distance by itself.

**The screen names each step** when it begins and how long it took. While another program has the card, it says "waiting" every five minutes. `tail -f made/NAME.log` shows more.

**You can stop it at any time** with Ctrl+C, and nothing keeps running. The steps stay in `made/dragon/`, and the same command goes on after the last finished one. To make a step again, delete its file and those after it.

## How it works

One model makes the whole shape with its small forms, another one the colours. The steps between them turn millions of triangles into a file for a game.

![Each step for the dragon and for the inn](pictures/sculpt_steps.jpg)

| Step | Goes in | Comes out | Made by | Time | Card |
| --- | --- | --- | --- | --- | --- |
| 1 Drawing | the sentence | `dragon-2.png` | [FLUX.2 klein 4B](https://huggingface.co/black-forest-labs/FLUX.2-klein-4B), 4 steps | 1 to 2 min | 4.5 GB |
| 2 Cut | the drawing | `cut.png` | [BiRefNet 2](https://huggingface.co/Comfy-Org/BiRefNet-v2) | 20 s | 2.5 GB |
| 3 Shape | `cut.png` | `3d/whole.glb` | [Kandinsky3D](https://huggingface.co/ai-forever/Kandinsky3D-geo), 20 and 30 steps, 2048 cells | 15 min | 4 to 6 GB |
| 4 Angle | drawing, shape | `3d/fine.glb`, `angle` | [angle.py](../tools/models/solid/angle.py) with DINOv3, on the processor | 1 min | none |
| 5 Fewer triangles | `3d/fine.glb` | `3d/dense.glb`, `3d/light.glb` | ComfyUI, [PyMeshLab](https://github.com/cnr-isti-vclab/PyMeshLab) | 1 min | 2 to 4 GB |
| 6 Colours | drawing, dense shape | `3d/painted.glb` | [GameAsset-Tex-4B](https://huggingface.co/GameAsset-dev/GameAsset-Tex-4B), 6 views of 1536, 20 steps | 5 min | 5.3 GB |
| 7 Small forms | fine shape, painted model | `dragon.glb` | [bake.py](../tools/models/sculpt/bake.py), rays on the processor | 2 min | none |

The times are those of the dragon on an RTX 3070: **25 minutes** together, when no other program uses the card. All settings are in the files of [solid](../tools/models/solid) and [sculpt](../tools/models/sculpt), one for each step.

<details>
<summary>What each step does and why</summary>

1. **The drawing.** A picture model draws the sentence. Everything later comes from here: what it does not show, another model must invent.
2. **Cut.** One model cuts the thing out.
3. **The shape.** Kandinsky3D first builds a rough body, also the back that nobody drew. Then it cuts scales, tiles and bars into it, from the same drawing. It gives up to 20 million triangles, and the tool keeps 6 million. With 30 steps each scale is a form of its own, with 10 they are bumps. **It presses each picture into a square**, so the tool gives the thing a square ground first. Without that a wide dragon becomes too tall and a tall person too wide.
4. **The angle.** The tool turns the shape until its outline fits the drawing. An outline from the left looks nearly like one from the right, so the eyes of DINOv3 compare what is inside. The side that the drawing shows most becomes the front.
5. **Fewer triangles.** Small holes are closed. Then the triangles become as few as you asked for, and the skin is laid out flat for the pictures.
6. **Colours.** A picture model paints six sides at the same time, so that they fit each other. It sees the drawing, and the shape from each side. It paints colours without light and shadow, because the engine makes those. Where one side shows a colour that the others do not have there, the others win. It also paints too strong, so at the end the tool brings each colour back to the one in the drawing.
7. **The small forms go into the normal map.** For each point of the light model, the tool looks up how the fine one leans there, and how deep it lies in a corner. So 150,000 triangles look like millions.

</details>

## The sentence

It has five parts: **what kind of picture, what it is, its small forms, how it stands, the ground**.

> Photograph of a finely detailed **collector statue** of one whole dragon that stands on four legs, a creature from a high end fantasy film, sharp focus, extremely detailed sculpture: **hundreds of small overlapping scales with raised edges, a row of bone spikes along the back, wrinkled skin at the joints, veins in the wing skin, worn horns with grooves, broad belly plates, long claws.** Seen from the front left corner, camera at the height of the shoulder. **It walks like a lion: the left front leg forward, the right front leg back, the left back leg back, the right back leg forward, so that all four legs and four feet show.** The body is long and level. One tail, long, straight back and up, ends in a point. Two bat wings raised up and spread to both sides, thick wing bones. A long neck held up, a narrow head with two horns that point back, mouth closed, amber eyes. Dark teal scales, cream belly plates, copper wing skin. **Plain light grey background, flat even light without shadows, whole creature in frame with a margin, nothing else.**

This is the whole sentence of the dragon on this page. Its number for chance is 53, its size 1440x1200.

> Photograph of a finely detailed **architectural miniature** of one whole medieval corner inn with three floors, for a high end fantasy film, sharp focus, extremely detailed: ground floor of **rough grey stone blocks with deep joints**, upper floors of dark oak beams and cream plaster that stand out over the ground floor on carved brackets, a steep roof with **separate worn red clay tiles**, two dormer windows, a tall stone chimney, a round corner tower with a pointed slate roof, **windows with lead bars set deep in thick frames** and open wooden shutters, a heavy arched oak door with iron bands and three stone steps, a small balcony with a carved railing. **Three quarter view from the front left and slightly above, two sides and the roof visible.** Plain light grey background, flat even light without shadows, whole building in frame with a margin, nothing else.

And this is the inn: number 31, size 1440x1440. Give each part of a building its material and its depth.

| Say | Not | Because |
| --- | --- | --- |
| "Photograph of a collector statue", "architectural miniature" | "3D game asset", "low poly" | These words give flat, simple forms. A photograph of a statue has true small ones |
| "small overlapping scales with raised edges" | "detailed skin" | Only a form that has a name and an edge gets drawn, and only what is drawn gets built |
| "walks like a lion: the left front leg forward, the right front leg back ..." | "standing" | The place of each leg keeps them apart. Legs that touch grow into one. The drawing does not follow it exactly, and it need not: the legs must be apart |
| "wings raised up and spread to both sides, thick wing bones" | "wings folded" | Folded wings and the back become one lump, and no bones can open them |
| "flat even light without shadows" | "dramatic light", "at sunset" | A shadow in the drawing becomes a dark colour on the model |
| "one head, one neck" | only "a head" | One drawing in some has two heads |
| "one whole ...", "in frame with a margin" | a scene with a street or a hill | All that is in the picture becomes part of the model |
| "mouth closed", "a long tail stretched out behind" | "no tail", "no open mouth" | The model draws each word that it reads |

Loose hair, ropes, flags and thin branches come out badly. Say "thick" where a part is thin. Moss, dust and other soft things come out as colour, not as a form.

## Bones for a creature

This needs [Blender](https://www.blender.org) and one more download, `sh tools/models/models.sh get bones`: 9 GB and about 15 minutes. Three lines make a creature that walks:

```
sculpt   | dragon       | dragon-2     | 150000 4096 |
straight | dragon-front | dragon       |             |
rig      | dragon-bones | dragon-front | clean       |
```

`straight` turns it to the front, also when the drawing shows more of its side. `rig` finds its bones and names them: `hips`, `spine`, `chest`, `neck`, `head`, `tail1`, `front_upper_leg.l`, `hind_foot.r`, `wing_upper.l`, `wing_finger1_2.r`, and `front_shoulder.l` or `wing_hand.l` when the body has them. The last lines of `made/dragon-bones.log` list them all. A stiff body such as a tortoise has only `hips` with its legs, neck and tail. When the log says "NO PERSON AND NO ANIMAL", the bones have numbers, and `prowl` walks with them too. Bring it in with `tools/bit add made/dragon-bones.glb --name dragon --height 5 --texture 2048 --author "Your name" --licence CC0-1.0`, and it walks without a clip. `prowl` needs the ground as a body, so add `Dep { name: "bump" }` to the `deps` in `game/package.blood`. This is a whole `game/game.blood`. In a new game, take the test of the ball out of `game/game_tests.blood` too:

```
/// A dragon walks.
namespace game

struct Play { dragon: bloodbit.Node, space: bump.Space = bump.Space {}, at: geo.Place = geo.Place.ZERO, look: bloodbit.Orbit = bloodbit.Orbit { target: .{ y: 2.4 }, distance: 12.0, turn: 2.3, lift: 0.2 } }

impl bloodbit.Game for Play {
    fn start(mut app: bloodbit.App) -> Play {
        app.scene.camera(at: .{ x: 9.0, y: 5.0, z: -9.0 }, to: .{ y: 2.4 }, angle: 40.0)
        app.scene.sun(.{ at: .{ x: 12.0, y: 18.0, z: -14.0 }, energy: 2.2, reach: 60.0 })
        app.scene.sky = .Some(.{ energy: 0.7 })
        let me = Play { dragon: app.model("dragon") }
        let earth = app.scene.box(200.0, 1.0, 200.0, at: .{ y: -0.5 }, colour: 0x7d8a5f)
        app.scene.body(earth, mut me.space)
        me
    }

    fn turn(mut me: Play, mut app: bloodbit.App) {
        me.at = me.at.add(.{ z: app.seconds * -1.5 })
        app.scene.move_to(me.dragon, me.at)
        app.scene.prowl(me.dragon, me.space)
        me.look.target = me.at.add(.{ y: 2.4 })
        me.look.update(mut app)
    }
}

pub fn main() -> u8 needs { std.sys.Host } { provide { std.Unsafe, bloodbit.Machine } { bloodbit.play<Play>() } }
```

![The dragon walks in the engine](pictures/sculpt_walk.jpg)

Turn a wing after `prowl`, once in each turn: `if app.scene.find(dragon, "wing_upper.l") is .Some(wing) { ... app.scene.set_turn(wing, ...) }`. [More about bones and clips](rigging.md).

### Clips for a monster

One more line gives it nine movements: `Idle`, `Walk`, `Run`, `Bite`, `Claw`, `Roar`, `Hit`, `Die` and `Fly`. It takes about 15 seconds on the processor and no other model:

```
acts     | dragon-moves | dragon-bones | 1.2         |
```

![The dragon and the griffin walk, bite, strike with a paw, roar, fly and die](pictures/sculpt_moves.jpg)

The number is the pace: 1 for a wolf, 1.2 for a dragon, 1.8 for a giant tortoise. Bring `made/dragon-moves.glb` in with `tools/bit add` as above, then:

```
app.scene.play(me.dragon, "Idle")
app.scene.play(me.dragon, "Bite", once: true)
```

- **`tools/models/acts.py` calculates the clips from the lengths of the bones**, so they fit each body on four legs that `rig` named. Feet that stand stay where they are. A creature with short legs takes shorter steps by itself, and `made/dragon-moves.log` says so for each clip.
- Without wings there is no `Fly`. A stiff body, such as a tortoise, has no `Run` and no `Claw`.
- **Let `prowl` do the way over the ground**: its feet follow stones and slopes. `Walk` and `Run` stay in one place, for a menu or for a creature far away.
- `Bite` and `Roar` keep the mouth closed, because the skeleton has no jaw. When you need an open mouth, write "mouth open" into the sentence of the picture.
- [Turn the three creatures and try each clip](https://anything-that-has-blood.github.io/bloodbit/docs/sculpt/compare/), with their bones.

When a drawing hides a leg, the skeleton can miss it. `rig` looks for feet without bones and adds the legs: "LEGS 2 new" in the log. The griffin came to its front legs in this way.

## When it goes wrong

Look at the finished model from all sides and as clay. This works with each GLB, on the processor:

```sh
~/.cache/bloodbit/models/sculpt/venv/bin/python tools/models/sculpt/see.py made/dragon.glb look.jpg "35,125,215,305" 12
~/.cache/bloodbit/models/sculpt/venv/bin/python tools/models/sculpt/see.py made/dragon.glb clay.jpg clay "35,125,215,305" 12
```

The four numbers are the sides in degrees: 0 looks at the front, 90 at its left side. The last one is how high the camera is, in degrees.

| What you see | What to do |
| --- | --- |
| "waiting: 5400 MiB of the card must be free" | Another program uses the card. `nvidia-smi` names it. Close it, or let it wait: it goes on by itself |
| "waiting: another job of these tools has the card" | Two `make` run at the same time. The second one goes on by itself |
| "the card was full in KSampler, waiting for 4000 MiB", "the card was full, try 1" | Nothing. It waits and tries again, and keeps what is finished: the shape and the colours are made in parts. When it happens again and again, close games and browsers: both need about 5 GB |
| "[E]" in the log | Nothing, when the next step begins: the tool repaired it by itself |
| The computer gets slow | The shape needs up to 20 GB of main memory. Close other large programs |
| A step fails | `made/NAME.log` has the reason at its end, and `made/NAME/server.log` more of it |
| The body is wrong: legs too many, a wing that is part of the back | Look at the drawing: it hides or doubles that part. Take another number or change the sentence |
| Smooth skin where the drawing has scales | Name them in the sentence, with "raised edges", or make a drawing that shows them larger |
| The back has things that nobody asked for, such as a knob or a flap | The model invented them, because no drawing shows the back. Delete `made/NAME/3d` and `made/NAME.glb` and write a number for chance at the end of the line: `sculpt \| mill \| mill-1 \| 150000 4096 \| 1`. The mill on this page got tangled wheels behind it at first |
| Dark patches in the colours | The drawing has shadows. "Flat even light without shadows" |
| Everything is soft in the game | `tools/bit add` makes the pictures 1024 wide when you do not say `--texture 2048` |
| Straight edges are a little bent | That is its nature. A machine or a modern house is better [from code](art.md#code-before-blender) |

**Parts do not move**: a door from here does not open. Leave it out of the sentence and build it.

## What we compared

The same drawings went through each of them on the same card, and we looked at the results from four sides, in colours and as clay.

![The dragon by TRELLIS.2, by the longer way of before and by Kandinsky3D, near the camera](pictures/sculpt_compared.jpg)

| For | We take | We tried too | Why it lost |
| --- | --- | --- | --- |
| Shape | Kandinsky3D: 15 minutes, 4 to 6 GB | [TRELLIS.2](https://github.com/microsoft/TRELLIS.2), which `shape` used before: 7 minutes with its colours, 5.5 GB | Good form, but its scales and tiles are soft near the camera, and it made the dark teal of the dragon black |
| | | Pixal3D for the body, the drawing and four other sides again as grey clay, then Direct3D-V3, which `sculpt` used before: 20 minutes, 4.5 GB | Single scales too, but larger and rounder ones. A thin wing got holes, and the invented clay of the back got knobs |
| | | [Hi3D 1.0](https://huggingface.co/hitem3d/Hi3Dv1.0): 7 to 10 minutes, 7 GB | The best scales of all, but it needs a rough shape from another model, and a building did not fit on 8 GB without holes. Its licence allows sales, but a service with 200,000 players in a month or one million dollars in a month must ask for another one |
| | | Hunyuan3D 2.1: 9 minutes, 4.1 GB | A good body, but smooth skin without single scales. **Its licence gives no rights in the European Union, the United Kingdom and South Korea**, so we show no picture and do not use it |
| Steps of the shape | 30 | 10, which `shape` takes: 9 minutes less | Enough for a building or a figure in clothes. Scales become bumps |
| Colours | GameAsset-Tex-4B | the colour model of Direct3D-V3: 27 minutes, 3.9 GB | Its colours are softer, and it takes longer |
| Fewer triangles | PyMeshLab, after ComfyUI took the first millions away | ComfyUI alone | At 150,000 triangles it tore holes into the roofs |
| Bones | SkinTokens: 37 seconds, 2.5 GB | [UniRig](https://github.com/VAST-AI-Research/UniRig): 220 seconds, 5.7 GB | It finds ears and a jaw, but a wing is one chain without fingers, so it cannot fold |

![The colours of Direct3D-V3 and of GameAsset-Tex-4B, and the bones of UniRig and of SkinTokens](pictures/sculpt_compared_steps.jpg)

**What did not help**: to leave out the colours beside the edges of near parts, which changed nothing that we could see; and one formula for all colours to bring them back to the drawing, which made a white head pink. The views that vote and a small table of corrections do these two jobs now.

## Licences

You may sell a game with these models in it. Nothing of the programs or models goes into the game, only the GLB that they made.

| Part | Licence | What it means |
| --- | --- | --- |
| [FLUX.2 klein 4B](https://huggingface.co/black-forest-labs/FLUX.2-klein-4B): drawing | Apache 2.0 | Free, also for sale. The larger klein 9B is **not** |
| [GameAsset-Tex-4B](https://huggingface.co/GameAsset-dev/GameAsset-Tex-4B) with FLUX.2 klein base 4B: colours | Apache 2.0 | Free, also for sale |
| [Kandinsky3D](https://github.com/ai-forever/Kandinsky3D): shape | Apache 2.0 | Free, also for sale |
| [BiRefNet 2](https://huggingface.co/Comfy-Org/BiRefNet-v2) and DINOv3: cut, and eyes of the others | [DINOv3 License](https://ai.meta.com/resources/models-and-libraries/dinov3-license/) | Free, also for sale, but not for weapons and the like. It asks for nothing in your game |
| [SkinTokens](https://github.com/VAST-AI-Research/SkinTokens): bones | MIT | Free, also for sale |
| [ComfyUI](https://github.com/comfyanonymous/ComfyUI), [PyMeshLab](https://github.com/cnr-isti-vclab/PyMeshLab), Blender | GPL 3.0 | Tools on your computer. Their licence is about the programs, not about what you make with them |

- **The sentence must be yours too.** Do not ask for a figure of a film, a brand or the style of a living artist.
- **Some shops ask whether a model made your art.** Answer that truthfully.
- We are no lawyers. Read the licences before a large project.
