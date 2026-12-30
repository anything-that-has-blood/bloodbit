# A model in fine detail from a sentence

One sentence becomes a model whose scales, roof tiles and window bars are real forms: a dragon, an inn, a statue. All models run on your own computer, and games that are sold can use the result.

![A griffin, a dragon, an inn and a mill in the engine, each made from one sentence](pictures/sculpt.jpg)

**[Turn the models, see their triangles and compare them with their drawings](https://anything-that-has-blood.github.io/bloodbit/docs/sculpt/compare/)**, at the same angle and step by step.

[![The drawing of the tortoise on the left, and its model on the right](pictures/sculpt_page.jpg)](https://anything-that-has-blood.github.io/bloodbit/docs/sculpt/compare/)

**Take it for the few things that a player sees near**: the boss, the house in the middle of the village. It needs 30 to 50 minutes of the graphics card for each. For the rest, [`shape`](meshes.md) makes a simpler model in minutes.

- [The quick way](#the-quick-way)
- [How it works](#how-it-works), with a picture of each step
- [The sentence](#the-sentence)
- [Bones for a creature](#bones-for-a-creature)
- [When it goes wrong](#when-it-goes-wrong)
- [What we compared](#what-we-compared)
- [Licences](#licences)

## The quick way

You need Linux or WSL, an NVIDIA card with 8 GB, 32 GB of main memory, 40 GB of room on the disk, and `git`, `curl`, `unzip` and [uv](https://docs.astral.sh/uv/), which comes by itself when you have nix. [Bones](#bones-for-a-creature) need 35 GB more.

```sh
sh tools/models/models.sh get sculpt        # once: 35 GB of programs and models, about 40 minutes with 100 Mbit/s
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
sh tools/models/models.sh make words.txt made dragon                # the model: 30 to 50 minutes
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

![The way from the sentence to the engine](pictures/sculpt_way.png)

One model cannot do all of it: those that know the whole form make it smooth, and those that know small forms need a whole form to begin with. So each does what it can do best, and each looks at a picture that shows its part clearly.

![Each step for the dragon and for the inn](pictures/sculpt_steps.jpg)

| Step | Goes in | Comes out | Made by | Time | Card |
| --- | --- | --- | --- | --- | --- |
| 1 Drawing | the sentence | `dragon-2.png` | [FLUX.2 klein 4B](https://huggingface.co/black-forest-labs/FLUX.2-klein-4B), 4 steps | 1 to 2 min | 4.5 GB |
| 2 Cut and clay | the drawing | `cut.png`, `clay.png` | [BiRefNet 2](https://huggingface.co/Comfy-Org/BiRefNet-v2), FLUX.2 klein 4B | 1 min | 5.0 GB |
| 3 Coarse shape | `cut.png` | `3d/coarse.glb`, `angle` | [Pixal3D](https://huggingface.co/TencentARC/Pixal3D) with MoGe 1, 1024 cells | 1 min | 4.1 GB |
| 4 Other sides | coarse shape, drawing | `left.png`, `back.png`, `right.png`, `top.png` | GameAsset-Tex-4B, FLUX.2 klein 4B | 7 min | 4.5 GB |
| 5 Fine shape | coarse shape, five clay pictures | `3d/fine.glb` | [Direct3D-V3](https://huggingface.co/wushuang98/Direct3D-V3) 1.1, 512 and then 1024 cells | 9 min | 3.2 GB |
| 6 Fewer triangles | fine shape | `3d/light.glb` | ComfyUI, [PyMeshLab](https://github.com/cnr-isti-vclab/PyMeshLab) | 1 to 2 min | 2 to 4 GB |
| 7 Colours | drawing, fine shape | `3d/painted.glb` | [GameAsset-Tex-4B](https://huggingface.co/GameAsset-dev/GameAsset-Tex-4B), 6 views of 1536, 20 steps | 6 min | 5.3 GB |
| 8 Small forms | fine shape, painted model | `dragon.glb` | [bake.py](../tools/models/sculpt/bake.py), rays on the processor | 2 min | none |

The times are those of the dragon on an RTX 3070: **28 minutes** together, when nobody else uses the card. A building has more cells in its fine shape and takes 40 to 50 minutes. All settings are in the files of [tools/models/sculpt](../tools/models/sculpt), one for each step.

<details>
<summary>What each step does and why</summary>

1. **The drawing.** A picture model draws the sentence in 1440 x 1440. Everything later comes from here: what it does not show, another model must invent.
2. **Cut and clay.** One model cuts the thing out. Then the picture model draws the same thing again as grey clay in hard light from the side. A model for shapes cannot tell a dark line of paint from a deep joint. In clay, each scale has a light edge and a dark one.
3. **The coarse shape.** Pixal3D sees the cut drawing and builds the whole body, also the back that nobody drew. Then the tool turns it by a few degrees until its outline fits the drawing best (`angle`).
4. **Its other sides in clay.** The coarse shape gets quick colours from the drawing. We look at it from the left, the right, the back and above, and the picture model draws these four views as clay too. Without them the front has scales and the back is smooth.
5. **The fine shape.** Direct3D-V3 gets the coarse shape and all five clay pictures and cuts the small forms into it, first with 512 cells for the length of the model, then with 1024. This gives some millions of triangles.
6. **Fewer triangles.** Small holes are closed. Where the thin skin of a wing is torn, the tool takes the missing piece from the coarse shape. Then the triangles become as few as you asked for, and the skin is laid out flat for the pictures.
7. **Colours.** A picture model paints six sides at the same time, so that they fit each other. It sees the drawing, and the shape from each side. It paints colours without light and shadow, because the engine makes those. Where one side shows a colour that the others do not have there, the others win. It also paints too strong, so at the end the tool brings each colour back to the one in the drawing.
8. **The small forms go into the normal map.** For each point of the light model, the tool looks up how the fine one leans there, and how deep it lies in a corner. So 150,000 triangles look like millions.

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

This needs [Blender](https://www.blender.org) and one more download, `sh tools/models/models.sh get shapes`: 35 GB and about 40 minutes. It builds a few programs, so it needs `gcc` 14 or older, or nix, which brings it. Three lines make a creature that walks:

```
sculpt   | dragon       | dragon-2     | 150000 4096 |
straight | dragon-front | dragon       |             |
rig      | dragon-bones | dragon-front | clean       |
```

`straight` turns it to the front, `rig` finds its bones and names them: `hips`, `spine`, `chest`, `neck`, `head`, `tail1`, `front_upper_leg.l`, `hind_foot.r`, `wing_upper.l`, `wing_hand.l`, `wing_finger1_2.r`. The last lines of `made/dragon-bones.log` list them all. A stiff body such as a tortoise has only `hips` with its legs, neck and tail. When the log says "NO PERSON AND NO ANIMAL", the bones have numbers, and `prowl` walks with them too. Bring it in with `tools/bit add made/dragon-bones.glb --name dragon --height 5 --texture 2048 --author "Your name" --licence CC0-1.0`, and it walks without a clip. `prowl` needs the ground as a body, so add `Dep { name: "bump" }` to the `deps` in `game/package.blood`. This is a whole `game/game.blood`. In a new game, take the test of the ball out of `game/game_tests.blood` too:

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
| "waiting: 4600 MiB of the card must be free" | Another program uses the card. `nvidia-smi` names it. Close it, or let it wait: it goes on by itself |
| "waiting: another job of these tools has the card" | Two `make` run at the same time. The second one goes on by itself |
| "the card was full in KSampler, waiting for 4000 MiB", "the card was full, try 1" | Nothing. It waits and tries again, and keeps what is finished: the fine shape and the colours are made in parts. When it happens again and again, close games and browsers: the colours need 5 GB for 6 to 10 minutes |
| "[E]" in the log | Nothing, when the next step begins: the tool repaired it by itself |
| The computer gets slow | The fine shape needs up to 16 GB of main memory. Close other large programs |
| A step fails | `made/NAME.log` has the reason at its end, and `made/NAME/server.log` more of it |
| The body is wrong: legs too many, a wing that is part of the back | Look at the drawing: it hides or doubles that part. Take another number or change the sentence |
| Smooth skin where the drawing has scales | Look at `made/NAME/clay.png`. When the scales are missing there too, name them in the sentence, with "raised edges" |
| The back has things that nobody asked for, such as a knob or a flap | Look at `made/NAME/back.png`: the picture model invented them. Say what the back looks like, and begin again |
| Dark patches in the colours | The drawing has shadows. "Flat even light without shadows" |
| A scar in the skin of a wing | The tool mended a torn place there. Another number for the drawing, or "thick" in the sentence, avoids it |
| Everything is soft in the game | `tools/bit add` makes the pictures 1024 wide when you do not say `--texture 2048` |
| Straight edges are a little bent | That is its nature. A machine or a modern house is better [from code](art.md#code-before-blender) |

**Parts do not move**: a door from here does not open. Leave it out of the sentence and build it.

## What we compared

The same drawings went through each of them on the same card, and we looked at the results from four sides, in colours and as clay.

![TRELLIS.2, the coarse shape alone and the whole way, near the camera](pictures/sculpt_compared.jpg)

| For | We take | We tried too | Why it lost |
| --- | --- | --- | --- |
| The whole model | the way of this page | [TRELLIS.2](meshes.md), which `shape` uses: 7 minutes, 5.5 GB | Good form, and quick. But near the camera its scales and tiles are soft, and it made the dark teal of the dragon black |
| Coarse shape | Pixal3D | TRELLIS.2 | Pixal3D fits the outline of the drawing better, so the drawing lands where it belongs |
| | | Hunyuan3D 2.1: 9 minutes, 4.1 GB | A good body, but smooth skin without single scales. **Its licence gives no rights in the European Union, the United Kingdom and South Korea**, so we show no picture and do not use it |
| Angle of the camera | MoGe 1 | MoGe 2 | As good, but since December 2026 its licence forbids games that are sold |
| What the fine shape looks at | clay of five sides | the same five sides in colours | A creature becomes nearly as good. On a building the grain and the stains of the colours become rough forms: see the picture below |
| | | clay of the front alone | The front has scales, the back is smooth |
| Colours | GameAsset-Tex-4B | the colour model of Direct3D-V3: 27 minutes, 3.9 GB | Its colours are softer, and it takes longer |
| Fewer triangles | PyMeshLab, after ComfyUI took the first millions away | ComfyUI alone | At 150,000 triangles it tore holes into the roofs |
| Bones | SkinTokens: 37 seconds, 2.5 GB | [UniRig](https://github.com/VAST-AI-Research/UniRig): 220 seconds, 5.7 GB | It finds ears and a jaw, but a wing is one chain without fingers, so it cannot fold |

![The fine shape of the inn, from coloured pictures on the left and from grey clay on the right](pictures/sculpt_clay.jpg)

![The colours of Direct3D-V3 and of GameAsset-Tex-4B, and the bones of UniRig and of SkinTokens](pictures/sculpt_compared_steps.jpg)

**What did not help**: to leave out the colours beside the edges of near parts, which changed nothing that we could see; and one formula for all colours to bring them back to the drawing, which made a white head pink. The views that vote and a small table of corrections do these two jobs now.

## Licences

You may sell a game with these models in it. Nothing of the programs or models goes into the game, only the GLB that they made.

| Part | Licence | What it means |
| --- | --- | --- |
| [FLUX.2 klein 4B](https://huggingface.co/black-forest-labs/FLUX.2-klein-4B): drawing, clay | Apache 2.0 | Free, also for sale. The larger klein 9B is **not** |
| [GameAsset-Tex-4B](https://huggingface.co/GameAsset-dev/GameAsset-Tex-4B) with FLUX.2 klein base 4B: colours | Apache 2.0 | Free, also for sale |
| [Pixal3D](https://huggingface.co/TencentARC/Pixal3D): coarse shape | MIT | Free, also for sale |
| [Direct3D-V3](https://huggingface.co/wushuang98/Direct3D-V3) 1.1: fine shape | MIT | Free, also for sale |
| [MoGe](https://huggingface.co/Ruicheng/moge-vitl) 1: angle of the camera | MIT | Free, also for sale. MoGe 2 and 3 are **not**: since December 2026 their licence forbids it |
| [BiRefNet 2](https://huggingface.co/Comfy-Org/BiRefNet-v2) and DINOv3: cut, and eyes of the others | [DINOv3 License](https://ai.meta.com/resources/models-and-libraries/dinov3-license/) | Free, also for sale, but not for weapons and the like. It asks for nothing in your game |
| [SkinTokens](https://github.com/VAST-AI-Research/SkinTokens): bones | MIT | Free, also for sale |
| [ComfyUI](https://github.com/comfyanonymous/ComfyUI), [PyMeshLab](https://github.com/cnr-isti-vclab/PyMeshLab), Blender | GPL 3.0 | Tools on your computer. Their licence is about the programs, not about what you make with them |

- **The sentence must be yours too.** Do not ask for a figure of a film, a brand or the style of a living artist.
- **Some shops ask whether a model made your art.** Answer that truthfully.
- We are no lawyers. Read the licences before a large project.
