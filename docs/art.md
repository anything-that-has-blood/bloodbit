# Where the art comes from

Every game needs pictures, models and sounds, and there are four good ways to get them. **Which one is a decision of the developer, not of the agent**: it shapes the look, the licence, the time and the cost of the whole game.

## Agents: ask first

Before you make or download anything, ask the developer these questions, in one go, and offer your own suggestion with each:

1. **Who makes the art?** They bring their own, you find free assets, you generate it with models on their computer, or you write it in code. Different answers for pictures, models and sounds are fine.
2. **What shall it look like?** Two or three pictures or games as an example say more than any word.
3. **Is generated art welcome?** Some developers, stores and players do not want it, and some stores ask you to declare it. Never mix it in silently.
4. **Will the game be sold?** That decides which licences are possible.

Write the answers into `AGENTS.md` of the game, under "Art", so that nobody asks again. Until there is an answer, use plain shapes and sounds from numbers: they cost nothing and nobody gets attached to them.

## The four ways

| Way | Good for | What to know | Read |
| --- | --- | --- | --- |
| **Own art** | A look that is yours alone | Any common file works. Agree on size, names and frames before the artist begins | [Bring files in](assets.md) |
| **Found art** | A fast start, realistic materials, skies, everyday things | Free and often excellent, but others use it too, and pieces of different makers rarely fit together without work | [Find assets](assets.md) |
| **Generated art** | Many things in one look, characters that nobody else has | Runs on your own computer. A graphics card with about 8 GB is enough. Someone must look at everything | The pages below |
| **Art from code** | Props with worn edges, soft shapes, flat figures, shaded pixel art, rock, small sounds | No files, sharp in every size, easy to change. Models have plain colours and no pictures | [Models](building.md#worn-edges), [flat figures](pen.md), [sounds](foley.md#sounds-from-numbers) |

## What do you need?

| I want | Best way | Also possible |
| --- | --- | --- |
| A character in pixel art that runs and fights | [Sprites from words](sprites.md) | A bought or drawn sheet with [`pixel.file`](pixel.md#pictures-from-files) |
| Flat cartoon people and animals | [Flat figures from outlines](pen.md) | Drawn limbs with [`drawn.puppet`](drawn.md#figures-made-of-limbs) |
| A machine, a pipe, a wheel, a crate or an icon in pixel art | [Shaded pixel art from code](stipple.md): shapes and materials, and all of it has one light | [Sprites from words](sprites.md) |
| Rock, caves and old walls in pixel art, also to dig in | [Rock from a map](stipple.md#rock-that-one-can-dig-in) | [Tiles from a file](pixel.md#pictures-from-files) |
| Backgrounds, tiles, icons, letters | [Sprites from words](sprites.md) | [Found art](assets.md#where-assets-come-from) |
| A crate, a door, a machine, a house | [Code with `build`](building.md#worn-edges), see [code before Blender](#code-before-blender) | [Blender from a picture](blender.md), [found art](assets.md) |
| A creature, a person, a rock, food, a statue | [A mesh from a picture](meshes.md) | [Found art](assets.md) with clips |
| The same, seen from near: a dragon with each scale, a house with each roof tile | [A model in fine detail](sculpt.md) | [Found art](assets.md) |
| Walls, ground, a sky with true light | [Found art](assets.md): scanned materials are hard to beat | |
| Movements for a figure | [A sentence](rigging.md#a-movement-from-a-sentence) for a person or an animal, made on your card, or [clips from another figure](assets.md#clips-for-another-skeleton) | [Poses in words](poses.md) for gestures and animals, [motion capture](rigging.md#movement) |
| Bones, and hands with fingers | [Bones for a mesh](rigging.md) | |
| Sound effects | [Found or generated](foley.md) | [Numbers](foley.md#sounds-from-numbers) |
| Music | [Generated](foley.md#songs) | [Code](foley.md#songs-and-effects-from-code), [found art](foley.md#find-them), or a musician |

[hoard](../examples/hoard/hoard.blood) shows three of these ways next to each other: the same treasure chest found, built and generated.

## Code before Blender

When a model shall be built and not found or generated, **offer code first, and Blender as the second choice**. The developer decides.

| Way | Take it when | Know |
| --- | --- | --- |
| 1. **The package `build`** ([worn edges and clay](building.md#worn-edges), [whittle](../examples/whittle/whittle.blood)) | plain colours fit the look: props, furniture, tools, simple creatures, parts that move | Nothing to install, no file, a change shows at once |
| 2. **[Blender](blender.md)** | the model needs wood grain, scratches or other pictures of its own, or the source is a `.blend` file | Needs Blender. It bakes one set of pictures for the model |
| 3. **[Bloodshot](https://github.com/anomalyco/bloodshot)**, a film studio in Blood | a shape needs what `build` lacks, such as lofts or subdivision, and the developer wants no Blender | A program of its own with its own version of Blood. It writes GLB for `tools/bit add`, without clips. **Nobody has tried this way here yet**: try one small model first. Never make it a dependency of a game or of the engine |

- Draw [a picture first](blender.md#the-way) for code too: it is the plan, whatever builds the model.
- Does `build` lack a small thing? Suggest it for the engine before you change the way. Bloodshot is under the MIT licence, so its code can be a start, with a line in `THIRD_PARTY.md`.

## One look for everything

This matters more than the quality of any single piece.

- **Make one sample first.** One character and one thing, in the game, in its real size. Show it to the developer before you make the other fifty.
- **Keep the words that worked.** The same sentence about the style in front of every prompt holds a set together. Store the prompts beside the game.
- **Judge in the game**, from the distance of the player, in its light. A preview flatters everything.
- **Fix the differences in one place**: one palette for sprites, one light and one tone for models, one loudness for sounds.
- **Remember where each piece comes from.** `tools/bit add` writes author and licence down for you, also with `--author` and `--licence` for your own things. `--made` says how a thing came to life: which model, which words, which script. See [the way of an asset](sandbox.md#the-way-of-an-asset).
