# Handover: bloodbit on a computer without a graphics card

State: 29 December 2026. You are the new **lead** for the work below. Delete the branch `handover/notes` when you do not need it any more.

**The goal of the owner:** "work on all issues in our github issues list and roadmap. Start subagents to speed up work. Work until all is done."

The other computer has an RTX 3070. It keeps the work that needs a card, and the work that joins with code that is only there ("What stays there").

## Start

1. `git clone https://github.com/anything-that-has-blood/bloodbit && cd bloodbit`
2. Install the packages of the job `linux` in `.github/workflows/check.yml` (`mesa-vulkan-drivers` draws without a card), and `clang` 16 or newer. For pages of the web also `lld` and Chrome.
   Mesa 25.2.8, as in Ubuntu 24.04, is the best choice: versions from 25.3.6 on were three to five times as slow with four samples.
3. `sh tools/setup.sh`, then `. tools/env.sh`.
4. Read `AGENTS.md`, all of `docs/engine.md`, `docs/roadmap.md`, and `.claude/skills/blood/SKILL.md` before you write Blood.
5. `gh auth status`: you need the right to push to `main`, to write in issues, and to start workflows.
6. Try it: `sh tools/look.sh cube`.

## Notes and branches

| Work | Note | Branch with unfinished work |
| --- | --- | --- |
| Worlds in parts: #41 | [places.md](places.md) | `handover/places` |
| Vehicles and damage: #72 #84 | [vehicles.md](vehicles.md) | `handover/vehicles` |
| Armies: #73, and the rest of #76 | [armies.md](armies.md) | `handover/armies` |
| Packed files: #89 #106 | [packed.md](packed.md) | none: see the first lines of the note |
| Phones: #93 #95 #97 | [phones.md](phones.md) | none, the next part has no code yet |

Take a branch into a fresh worktree, bring `origin/main` in, finish it, and push to `main` with `sh tools/push.sh part`. Delete the branch afterwards. A commit that begins with "WIP" never goes to `main` as it is.

## Rules of the owner

- Finished work goes directly to `main`: no question, no branch, no pull request, never force. The branches here are an exception, only for this move.
- Several agents: each has a worktree of its own and pushes with `sh tools/push.sh part`. Nobody but the lead runs long checks. See "Several agents at once" in `docs/engine.md`.
- Pull before you begin and before each push. Never remove a comment that exists. Almost no new comments, no casts, exact versions, no emojis, tests without mocks.
- Close an issue only when each point of its "Done means" is done, pushed and tested. Otherwise tick what is done and write what is left. Do not claim a test or a device that nobody tried.
- Never put private data into the repository, an issue, or a request to another service. The repository is public.

## Without a card

- The pictures come from software drawing (lavapipe), as in the CI. It paints all examples and compares them with `docs/pictures`. Set `BLOODBIT_SPARING=1` to draw only the last frames; it is much faster.
- With lavapipe, a program can hang at its start: set `LP_NUM_THREADS=0` (`docs/platforms.md`).
- A page: `tools/bit browser dist/NAME-web --software --picture dist/x.png`.
- The CI tests each push on Linux, Windows and macOS: use it as the whole check. `gh run list`, then `gh run view ID --log-failed`. A newer push cancels or replaces older waiting runs, so look at the newest `main`.
- **Do not write down times of a frame or of a card from this computer.** Write "to measure on a card: COMMAND" into the issue. Times of rules on the processor are good, when you name the processor.
- Do not paint `docs/pictures` again to make a difference go away. For a new example, paint its picture and say in the issue that no true card compared it yet.
- Ray queries, DLSS and the finer looks of light need the other computer. Write what to try there into the issue, under the words "For the computer with a card".

## Order of the work

First finish what is begun:

1. #41 worlds in parts. It touches the core, so it goes alone in `nodes`, `stage`, `bump` and `land`. #80, #81, #87, #107 and #108 wait for it.
2. #72, then #84 (vehicles).
3. #73 (armies), then the rest of #76 (brushes, level ground, plans, spread colours).
4. #89, then #106 (packed files, and files from a server).
5. #93, #95, #97: the simulator of the iPhone, in the CI.

Then new work. All of it can begin without a card:

| Issue | Waits for | Remark |
| --- | --- | --- |
| #78 work on all threads | #41 | `Scene.gather` and the step of `bump` |
| #42 water, cloth, soft bodies | #78 | rules first, convex shapes are part of it |
| #107 wind and gravity | | the issue needs nothing, but it changes `bump`: not beside #41 |
| #71 film scenes as text | | |
| #56 mods | | |
| #43 network | | the way with a server; it uses Bloodline |
| #57 online services, #58 live games | | try them with a server of your own, not with accounts |
| #62 screen reader outside of the browser | | Linux can be tried here; Windows and macOS only compile in the CI |
| #80 ways over a large land | #41 | |
| #86 content for a large world | step 3: #41, #80, #81 | step 2 (rules and a seed) can begin |
| #110 land from map data | houses: #86 | the issue says: wait until a game needs it. So take it late |
| #85 a search | #72, #79, #80 | the chase on foot can begin |
| #109 flight | #72, #107 | the issue says: wait until a game needs it. So take it late |
| #108 a round world | #41 | the rules here, the looks on a card |
| #79 people and traffic | #72, #78 | the rules here, the many figures on a card |
| #77 borough | #76 and the city packages | |
| #29 Windows at home | | needs KVM and a licence question for the owner |

From `docs/roadmap.md`, also without a card: "Made for agents", "More of it in Blood", the lists for two dimensions and voxels, "Next for tarn" where it is no light, and the conditions in `docs/release.md`.

Give agents that work at the same time different packages. Six agents filled 16 threads and 62 GB; begin with fewer on a smaller computer. Each hidden game keeps a copy of about 800 MB.

## What stays there

- #70 action and close combat: it must join with the example `fray`, whose commits are not on GitHub yet. An agent works on it now. Do not begin it.
- #18, #40, #81, #82, #83, #105: they are about the time and the picture of a card.
- #87 downtown: the last one, it needs nearly all others.
- #128: the check of the last examples with `phone` runs there now.
- The comparison of all pictures on a true card, after each group of parts.

**Before you begin an issue, look whether a comment says that somebody works on it, and write one when you begin.** Both computers push to the same `main`.

## Only a person or a device

- #118 #119 #120 #121: an Apple account and an iPhone. #90 #94: an Android phone. #61 #91 are their parents.
- #74: an HDR screen. #147: Windows with an RTX card.
- #39: a gamepad and a visible window, `sh tools/wine.sh open coins`.
- #59 #104: a true wheel, gyroscope, pen and microphone (example `kart`).
- Without an issue: play `siege` in a browser with "Middle" and look for ghosts; run `tools/bit adventure.cases#steps open` and listen to the steps.

## State of the checks

- Pictures on the RTX 3070 at `a511237`: 101 of 102 agreed. `mayor` did not, and it agrees since `413f23e`.
- The last whole green CI on Linux and Windows was at `d3f25e2`, on macOS at `1353827`.
- Later runs were red for three reasons. Each has a repair: `traces_pictures` (`fda2029`), `mayor` (`413f23e`), and four types of `rides` without an explanation (the commit "The page of the API explains Motor, Rotor, Hull and Ride").
- The CI confirms the first two on Linux and Windows. **No finished run confirms the third one, and no run was green as a whole after `d3f25e2`.** So look at the newest run of `check` and `check-macos` first, and repair what is red before you begin new work.
- With Mesa 26.3.2, two checks of the ray tests fail (`packages/render/paint_tests.blood`, lines 394 and 845). The CI has Mesa 25.2.8 and passes. The reason is not known.

## Small things without an issue

- `tools/nri.sh` and `tools/sdl.sh` leave temporary folders. A change of them makes the ready C libraries invalid, so do it with the next new version.
- `retro` still paints for bots. Games on phones have no right for the microphone.
- `siege` in the Windows CI is 1.362 of 1.5 away from its picture: near the limit.
- `rocks` with Wine differs by 2.890, probably from the maths of Wine.
- `examples/court/test.txt` stopped once at `feel.run.speed` on a busy computer. Nobody repeated it.
- Tests with rays can reach their limit of 30 s on a busy computer: `BLOOD_TEST_TIMEOUT_MS=240000`.
- More are in the notes of each part.

## Text for a new agent

> You work on the engine bloodbit (language: Blood), in a Git worktree of your own. Others work on other issues at the same time.
> First: `git fetch origin && git reset --hard origin/main` in this new worktree, then `sh tools/setup.sh`. You do a part: follow "Several agents at once" in docs/engine.md. Read AGENTS.md and docs/engine.md, and .claude/skills/blood/SKILL.md before you write Blood.
> Your issue: #N (`gh issue view N --comments`). Its list and "Done means" are the measure. Do its "Small step" first and push it, then go on in steps that work alone.
> Others change now: FILES. This computer has no graphics card: see "Without a card" in the handover.
> Do the work yourself, start no agents. End with a short report: commits, tests with results, what is left and why, what you did not try, new problems.
