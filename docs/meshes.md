# A mesh from a picture

For what is hard to build by hand: creatures, people, statues, rocks, food, plants with thick leaves. A model looks at one picture and makes the whole thing in 3D, with its colours. It uses Kandinsky3D, which is free and runs on your own computer. [Other ways to art](art.md).

**Two ways, on the same card**: this page is the quick one, for most things. For the few that a player sees near, [a model in fine detail](sculpt.md) has sharper scales, roof tiles and window bars and more triangles, and needs about 25 minutes.

You need an NVIDIA graphics card with about 8 GB, and some room on the disk. One model takes about 8 minutes. On Windows, WSL is the simplest way.

## The way

```sh
sh tools/models/models.sh get pictures        # once: for the picture from words
sh tools/models/models.sh get shapes          # once: for the mesh
```

```
draw  | mole-1 | 1      | 832x1024 | 3D game creature character, whole body, exact front view, standing upright in an A-pose ...
shape | mole   | mole-1 | 1024     | 30000 1024
```

`make words.txt made` draws `mole-1.png`, takes the background away, and makes `mole.glb` of it. **Stop after the picture**, show a few to the developer, and make the mesh only of the one that is chosen. A picture of your own works as well: put it into the folder as a PNG.

In the line `shape`, `1024` is how small its forms can be; `512` is enough for small things, `1536` is for a person with fine details. The last two numbers are the triangles and the side of its pictures. When it stops on the way, the same command goes on after the last finished step: they are in `made/mole/`. [What each step does](sculpt.md#how-it-works).

Then bring it in. A figure gets [a skeleton](assets.md#a-skeleton-for-a-mesh-without-one), and the movements of another figure. When its hands matter, take [the way with fingers](rigging.md):

```sh
tools/bit add made/mole.glb --height 1.3 --rig human --author "Your name" --licence CC0-1.0
tools/bit add knight.glb --onto mole --clips Idle,Walking,Running
```

`add` paints the four sides and a few poses. Look at them: does the front look to you, is the back good, do the arms come free from the body?

## The picture decides

The mesh follows the picture closely, faults included. A new picture costs seconds, so be strict here.

- **A figure stands in an A-pose**: arms straight and 45 degrees away from the body, legs apart, hands empty. Arms that touch the body grow into it, and no skeleton can part them again.
- **An animal shows its side**, turned a little to the viewer. From the front its length is hidden, and the model guesses.
- **A thing shows three sides**: from the front left and slightly above.
- **Flat light, plain light grey ground, no shadow.** The light of the picture ends up in the colours of the model.
- **Hair and fur lie close, clothes are simple.** Loose strands, shawls and thin straps become torn sheets.
- **Each word asks for something.** Leave out what you do not want in place of writing "no tail".
- **A face and hands need pictures of their own.** In a picture of the whole person they have too few pixels. [How to put them on](rigging.md#a-face-hands-and-a-coat).
- **Let a tool or a weapon be a model of its own**, and [put it into the hand](assets.md#in-a-game) in the game.

## When it is not right

| What you see | What to do |
| --- | --- |
| A leg or a tail too many | The picture hid it or doubled it. Draw another one |
| Arms and body are one piece, `--rig` refuses | Arms farther out in the picture |
| The colours do not fit the other models | The tool already brings them back to those of the picture. The rest is one tint in the game, the same for all |
| It looks to the side | The tool turns it to the front when it knows the side of the picture. Otherwise `tools/bit add ... --front +x`, or another direction |
| The back is empty or odd, or has a second lock | The model invented it. Say in the words what is there, turn it to the wall, or take another seed |
| It is slow, or the memory is full | `512`, and close other programs that use the card |
| Too heavy for the game | Fewer triangles: the fine detail lies in the pictures. 5,000 to 10,000 are enough for a figure in a crowd |
| Hard edges are soft, straight things are bent | That is its nature. [Build it](art.md#code-before-blender) |
| Scales, bricks and tiles are soft | [`sculpt`](sculpt.md) gives each one a form |

**Parts do not move**: the mesh is one piece, so a chest from here cannot open its lid. [hoard](../examples/hoard/hoard.blood) shows the difference beside a chest that was built.

## Licences

The models here allow use in games that are sold: [the list](sculpt.md#licences). The picture has [its own rules](sprites.md#licences): what you put in must be yours.
