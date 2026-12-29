# Handover: bloodbit on a computer without a graphics card

State: 29 December 2026, 10:45, version 3. **All work that nobody began is yours now, also the issues about light and pictures.** The lead on the other computer begins no new issue. Delete the branch `handover/notes` when you do not need it any more.

**The goal of the owner:** "work on all issues in our github issues list and roadmap. Start subagents to speed up work. Work until all is done."

The other computer has an RTX 3070. It finishes five issues that are begun, and it measures on the card what you ask for.

## Start

1. `git clone https://github.com/anything-that-has-blood/bloodbit && cd bloodbit`
2. Install the packages of the job `linux` in `.github/workflows/check.yml` (`mesa-vulkan-drivers` draws without a card), and `clang` 16 or newer. For pages of the web also `lld` and Chrome.
   Mesa 25.2.8, as in Ubuntu 24.04, is the best choice: versions from 25.3.6 on were three to five times as slow with four samples.
3. `sh tools/setup.sh`, then `. tools/env.sh`.
4. Read `AGENTS.md`, all of `docs/engine.md`, `docs/roadmap.md`, and `.claude/skills/blood/SKILL.md` before you write Blood.
5. `gh auth status`: you need the right to push to `main`, to write in issues, and to start workflows.
6. Try it: `sh tools/look.sh cube`.

## Rules of the owner

- Finished work goes directly to `main`: no question, no branch, no pull request, never force.
- Several agents: each has a worktree of its own and pushes with `sh tools/push.sh part`. Nobody but the lead runs long checks. See "Several agents at once" in `docs/engine.md`.
- Pull before you begin and before each push. Never remove a comment that exists. Almost no new comments, no casts, exact versions, no emojis, tests without mocks.
- Before each push run also `blood lint` and `tools/bit api --check`. `push.sh part` asks both about the files that you changed.
- Close an issue only when each point of its "Done means" is done, pushed and tested. Otherwise tick what is done and write what is left. Do not claim a test or a device that nobody tried.
- Never put private data into the repository, an issue, or a request to another service. The repository is public.

## Work for the computer with a card

Write into the issue, under the words "For the computer with a card": the commit, the exact command, and what number or picture you want to know. Add the label `card` to the issue. The other lead looks for this label, runs it, and answers in the issue. Go on with other work until then.

## Without a card

- The pictures come from software drawing (lavapipe), as in the CI. It paints all examples and compares them with `docs/pictures`. Set `BLOODBIT_SPARING=1` to draw only the last frames; it is much faster.
- With lavapipe, a program can hang at its start: set `LP_NUM_THREADS=0` (`docs/platforms.md`).
- A page: `tools/bit browser dist/NAME-web --software --picture dist/x.png`.
- The CI tests each push on Linux, Windows and macOS: use it as the whole check. `gh run list`, then `gh run view ID --log-failed`. A newer push cancels or replaces older waiting runs, so look at the newest `main`.
- **Do not write down times of a frame or of a card from this computer.** Write "to measure on a card: COMMAND" into the issue. Times of rules on the processor are good, when you name the processor.
- Do not paint `docs/pictures` again to make a difference go away. For a new example, paint its picture and say in the issue that no true card compared it yet.
- Ray queries, DLSS and the finer looks of light need the other computer. Write what to try there into the issue, under the words "For the computer with a card".

## Your work

You already have #43, #56, #57, #58, #62, #71, #86, #93, #95 and #97. After them, in this order:

| Issue | Waits for | Remark |
| --- | --- | --- |
| #105 a sky with true air, and clouds | | begin with the air alone in `alps`. A game that names no air must look and cost the same |
| #82 many people | | the processor is the limit: clips on the jobs that exist, and only the bones that changed. Keep `OLD_VERTEX` right (c3ccd3a) |
| #157 packed files on phones | | `curl` is not there on a phone |
| rest of #76: brushes, level ground, plans, spread colours | #41 | `Scene.repaint_part` and `plans.Pointer` are ready for it; #73 is done |
| #78 work on all threads | #41 | `Scene.gather` and the step of `bump` |
| #80 ways over a large land | #41 | `tiles.arrived(level)` and `tiles.left(level)` come with #41 |
| #107 wind and gravity | #41, #72 | it changes `bump` and the plants |
| #42 water, cloth, soft bodies | #72, #78 | convex shapes are part of it |
| #81 a city that loads in parts | #41, #80 | also step 3 of #86 |
| #83 light for a whole city | #105 | takes the sky and the clouds from #105 |
| #79 people and traffic | #72, #78, #82 | |
| #85 a search | #72, #79, #80 | the chase on foot can begin after #72 |
| #40 virtual textures and shadow maps | | the largest change of the renderer: alone, not beside #83 |
| #108 a round world | #41, #105 | |
| #77 borough | #76, #79 | |
| #87 downtown | nearly all others | |
| #109 flight, #110 land from map data | #72 #107, and #86 | their issues say: wait until a game needs it. So take them last |
| #18 light from walls (parent) | | all its tasks are done: compare it with the roadmap, move what is left into issues of its own, close it |

"Waits for" ends when the issue is closed, or when a comment there says that this part is on `main`.

From `docs/roadmap.md`, also without a card: "Made for agents", "More of it in Blood", the lists for two dimensions and voxels, "Next for tarn" where it is no light, and the conditions in `docs/release.md`.

Give agents that work at the same time different packages. Six agents filled 16 threads and 62 GB; begin with fewer on a smaller computer. Each hidden game keeps a copy of about 800 MB.

## What stays there

Agents finish these now. Do not begin them:

- #41 worlds in parts (`land`, `bloodbit`, `stage`).
- #72 #84 vehicles and damage (`bump`, `rides`).
- #70 action and close combat (`feats`). It joins with the example `fray`, whose commits are not on GitHub yet.
- #89 #106: the code is on `main`, only the last rides on the card are left.
- #128: only `rally` on a phone is left.
- #29: a machine with Windows needs KVM, which you do not have.
- The comparison of all pictures on a true card, and all issues with the label `card`.

Branches `handover/places` and `handover/vehicles` belong to these agents, who delete them. Leave them alone.

**Before you begin an issue, look whether a comment says that somebody works on it, and write one when you begin.** Both computers push to the same `main`.

## Only a person or a device

- #118 #119 #120 #121: an Apple account and an iPhone. #90 #94: an Android phone. #61 #91 are their parents.
- #74: an HDR screen. #147: Windows with an RTX card.
- #39: a gamepad and a visible window, `sh tools/wine.sh open coins`.
- #59 #104: a true wheel, gyroscope, pen and microphone (example `kart`).
- Without an issue: play `siege` in a browser with "Middle" and look for ghosts; run `tools/bit adventure.cases#steps open` and listen to the steps.

## State of the checks

- The CI was red for these reasons, and each has a repair on `main`: `traces_pictures`, `mayor`, names without words in `rides` and `feats`, two warnings of the linter, and 14 pictures that changed with a5724fd (`0a60205a`, and `siege` in `124033b3`).
- No finished run confirmed all of them together at 10:45. Look at the newest finished run of `check` before you blame a commit of your own. Many pushes cancel the runs that wait: push in groups when you can.
- With Mesa 26.3.2, two checks of the ray tests fail (`packages/render/paint_tests.blood`, lines 394 and 845). The CI has Mesa 25.2.8 and passes. The reason is not known.

## Small things without an issue

- `tools/nri.sh` and `tools/sdl.sh` leave temporary folders. A change of them makes the ready C libraries invalid, so do it with the next new version.
- `retro` still paints for bots. Games on phones have no right for the microphone.
- `siege` in the Windows CI is 1.362 of 1.5 away from its picture: near the limit.
- `rocks` with Wine differs by 2.890, probably from the maths of Wine.
- `examples/court/test.txt` stopped once at `feel.run.speed` on a busy computer. Nobody repeated it.
- Tests with rays can reach their limit of 30 s on a busy computer: `BLOOD_TEST_TIMEOUT_MS=240000`.
- The near zombies of `siege` move their corners in the shader and do not tell `OLD_VERTEX`. Nobody measured it.

## Text for a new agent

> You work on the engine bloodbit (language: Blood), in a Git worktree of your own. Others work on other issues at the same time.
> First: `git fetch origin && git reset --hard origin/main` in this new worktree, then `sh tools/setup.sh`. You do a part: follow "Several agents at once" in docs/engine.md. Read AGENTS.md and docs/engine.md, and .claude/skills/blood/SKILL.md before you write Blood.
> Your issue: #N (`gh issue view N --comments`). Its list and "Done means" are the measure. Do its "Small step" first and push it, then go on in steps that work alone.
> Others change now: FILES. This computer has no graphics card: see "Without a card" in the handover.
> Do the work yourself, start no agents. End with a short report: commits, tests with results, what is left and why, what you did not try, new problems.
