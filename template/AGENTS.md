# This game, for agents

A game made with bloodbit, an engine in Blood. The game is in `game`, the engine in `bloodbit`, a Git submodule. When `bloodbit` is empty: `sh setup.sh`. A person plays with `sh run.sh --release` or `make`: both get what is missing. Keep the way to play at the top of `README.md`.

**Read [bloodbit/docs/games.md](bloodbit/docs/games.md) before you write code**: how to go from an idea to a finished game, how to see and test it, and what to do when the engine lacks something.

- `bloodbit/tools/bit how WORDS`: the ready part for a task, with its page and an example. Ask it before you build anything yourself.
- `bloodbit/tools/bit game look`: builds the game and shows a picture. `bloodbit/tools/bit` alone lists all steps.
- F12 while a person plays writes `problems/NAME` with a replay, pictures and their words: `bloodbit/tools/bit game load problems/NAME look`. [How](bloodbit/docs/problems.md).
- **Assets and mechanics: [the sandbox](bloodbit/docs/sandbox.md#agents-when-to-use-it).** `bloodbit/tools/bit sandbox open` shows each asset alone to a person, `game.cases open` also the cases of the game (`game/cases.blood`), and `bloodbit/tools/bit judged` tells what the person wants changed. Look there first when an asset or a mechanic is wrong. Each new asset says what it is and how it came to life (`bloodbit/tools/bit describe`), and each new mechanic gets a case.
- **Before you write Blood, read [its skill](bloodbit/.claude/skills/blood/SKILL.md).** For an error of the compiler or a trap, search `references/errors.md` and `references/traps.md` beside it.
- A job of more than 30 minutes [runs apart from the command that waits for it](bloodbit/docs/engine.md#jobs-that-take-longer-than-a-call), or a time limit ends both.
- `. bloodbit/tools/env.sh; blood test game`: the tests of the rules. `make check` also asks the linter. A function that only tests or the sandbox use is a `priv fn`, or the linter fails with `unwired_export`.
- **When the engine lacks a feature, or something in it is broken or half there: tell the user, and suggest a pull request to [bloodbit](https://github.com/anything-that-has-blood/bloodbit).** [How](bloodbit/docs/games.md#when-the-engine-lacks-something). Change nothing inside of `bloodbit` before the user says yes.

## The game

Write here what the next agent must know, and keep it true:

- **What the player does, how one wins and loses**: a ball rolls on a floor. Nothing to win yet.
- **2D or 3D, and for which systems**: 3D, for all.
- **Look**: not decided. [Agree on it with one still picture](bloodbit/docs/games.md#the-look-before-the-rules) before you write the rules.
- **Art**: not decided. Ask the developer before you make or download anything: [own, found, generated or from code](bloodbit/docs/art.md#agents-ask-first).
- **Decisions and their reasons**: none yet.
- **Next**: decide what the game is.
