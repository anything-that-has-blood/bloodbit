# bloodbit, for agents

A 3D and 2D game engine in Blood. `examples/cube/cube.blood` is a whole program.

**The rule of the design: agents make games with this engine, and agents work on it. No editor. An agent must see the
result of a change fast, as text and as a picture.** Menus for the players of a game stay possible, but they are not a focus.

**One window is for people: [the sandbox](docs/sandbox.md).** There a person looks at one asset or one piece of the rules alone and judges it, because the taste of a person decides what is good. It changes no file: agents do that.

## Which work is it?

Decide this first, then read the whole page of that work before you change a file.

| The work | Read | It ends with |
| --- | --- | --- |
| **The engine**: a feature, a repair, speed, a tool, an example | [docs/engine.md](docs/engine.md) | `sh tools/push.sh part`, directly to `main`, without a question |
| **A game**: a new one, or one that uses bloodbit | [docs/games.md](docs/games.md) | the list "Done" there, in the repository of the game |

- **You start agents for work on the engine, or a lead started you: read [Several agents at once](docs/engine.md#several-agents-at-once) first.** Each agent pushes with `sh tools/push.sh part`, and the lead alone runs the long checks.
- A new game gets a repository of its own: `sh tools/new.sh ../my-game`. Go on there: it has its own `AGENTS.md`.
- A game finds a feature that is missing or broken here: suggest a pull request to the user, [in these steps](docs/games.md#when-the-engine-lacks-something).

## For both

- **`tools/bit how WORDS`** in the words of a player or a maker of games: `tools/bit how enemy sees the player`. It answers with the ready part, its page and its example. Ask it before you build anything. [docs/tasks.md](docs/tasks.md) is its list.
- **`tools/bit api WORD`**: the exact form of what a game can call, from the code, with fields and words. [docs/api.md](docs/api.md) is the same as a page by topic.
- **`tools/bit code NAME`**: one function or type with its callers, not a whole file. `code FILE` is an outline, `code FILE:LINE` the part round a line.
- **`tools/bit GAME [STEP...]`**: builds, plays, looks, measures: `tools/bit coins hold Right 1 look ball see`. [The loop](docs/games.md#the-loop) has the ways to use it, `tools/bit` alone all steps.
- **You add, make, change or debug an asset or a mechanic: [use the sandbox](docs/sandbox.md#agents-when-to-use-it).** Each asset says what it is and how it came to life (`tools/bit describe`), each mechanic that a person sees or feels gets a case, and `tools/bit judged` tells what the person wants changed.
- **A model that must be built: offer code (the package `build`) before Blender**, see [the choice](docs/art.md#code-before-blender).
- **Before you write Blood, read [its skill](.claude/skills/blood/SKILL.md).** For an error of the compiler or a trap, search `references/errors.md` and `references/traps.md` beside it.
- **You bring the engine to another version of Blood: update its skill in the same commit**, with `sh tools/skill.sh`. [All steps](docs/engine.md#a-new-version-of-blood).
- **A job of more than 30 minutes** (models on the graphics card, all pictures, a download) [runs apart from the command that waits for it](docs/engine.md#jobs-that-take-longer-than-a-call), or a time limit ends both.
- **A game or an example for players: agree on [the look before the rules](docs/games.md#the-look-before-the-rules)**, with one still picture.
- `. tools/env.sh` puts `blood` on the PATH; then `blood guide` explains the language and `blood map --sig 'bloodbit.*'` lists an API.
- Almost no comments; `///` says what a thing is for. Short, full words. "Colour", not "color".
