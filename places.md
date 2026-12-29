# Handover: large worlds that load in parts (#41)

State of 2026-12-29. Branch: `handover/places` (one WIP commit, 6e6e85b, on top of 413f23e). The issue stays open.

## What is on `main`

- **34d1fec**: a place in the world is three `f64` (`geo.Place`) everywhere: nodes, cameras, bodies, rays, sound, land, ways, saves. `tower` stands and falls the same way 6,400 km away, bit for bit.
- **413f23e**: repair of the picture of `mayor`. Shaders count from the middle of the world until the camera is 4096 m away on an axis. Farther away the middle moves in steps of 1024 m.
  The CI confirms it: `mayor` is 0.927 of 255 apart on Linux and on Windows (runs 52455590499 and 52460397503, both contain the commit).
  Both runs are red for another reason: `tools/bit api --check` finds no words for `Motor`, `Rotor`, `Hull` and `Ride` in `packages/rides`. So `tests` and `tests-windows` stopped before the tests of the packages: **the CI has not yet run the package tests with 34d1fec and 413f23e in these two runs.** Look at a newer run.

## What is on the branch, not on `main`

Step 3 of the issue, almost complete:

- `packages/land`: `Tiles`, the trait `Ground`, `Form`, `Tile`, `Plant`, `Flora`, `Weather`, `Sheets` (tiles from files) and `cut` (makes the files). The page is "Land that loads in parts" in `docs/worlds.md`.
- `packages/bloodbit`: `Scene.repaint_piece`, the hook `Part.worked`, `Pile.refill`. `show_pile` gives a new pile to the stage as a whole.
- `examples/fells`: an island of 8 x 8 km with a walk of 4 km, woods, grass, wind, rain and snow. `examples/fells/land/*.r16` are 84 files (3.3 MB), made by `blood run fells_make.main --release`.
- Documents: worlds, land, tasks, examples, changes, api, packages, roadmap. **The roadmap on the branch already says that #41 is done.** That is true only after the steps below.

It compiles: `blood check` of the whole workspace is ok on exactly this commit.

| Tests | Result |
| --- | --- |
| `packages/land` | 10 passed, on this commit |
| `examples/fells` | 3 passed, but before the last change (the plants are now made in the job). Run them again |
| `packages/bloodbit` | **not run** with the changes of the branch. The 289 that passed belong to 413f23e |
| all others, `blood lint`, `tools/bit api --check`, `tools/bit sizes` | not run with the branch |

No test is known to be red.

## Next steps, in this order

1. `git fetch origin`, then bring `origin/main` in. The branch is 9 commits behind. A trial merge has one conflict: `docs/changes.md` (keep both sides).
2. Run `blood check`, then `blood test --release` for `packages/bloodbit`, `packages/land` and `examples/fells`, one after the other. Then `blood lint`, `tools/bit api --check`, `tools/bit sizes`.
3. Compare the picture of `alps` with `docs/pictures`: the text of the shader of `land` was split (`packages/land/look.blood`), and nobody compared `alps` after that. `mayor`, `swarm` and `coins` are good for `show_pile` and the middle.
4. Look at `fells` at four places: the start, the rain (the drops are thinner now, nobody looked at them yet), the snow at the end (nobody looked at it yet), and the woods after the change of the plants.
5. Paint `docs/pictures/fells.png` with `sh tools/pictures.sh fells`. It is missing.
6. With a true graphics card: the walk of 4 km and the frames (see below). Write the numbers into `docs/worlds.md`.
7. Add a line to "Next for `tarn`" in `docs/roadmap.md`: the voxels of `tarn` do not use these tiles yet.
8. Try `fells` as a page in a browser. Nobody tried it. A test only shows that the ground of `form.nearer()` is the same.
9. Make clean commits from the WIP commit, push with `sh tools/push.sh part`, comment on #41, and close it when all of this is done. Then delete the branch `handover/places`.

## Decisions and why

- **The middle of a picture is not the camera.** The decision in the issue says "matrices relative to the camera". The code counts from a point near the camera (`Scene.picture_middle()`). So a small game gives the card the same numbers as before, and things that rest are not sent again in each frame.
- **4096 m until the middle moves**: `mayor` looks from 1280 m, and its shaders paint from the place in the world. With 1024 m its picture changed.
- **Tiles in one picture for all levels**: 5 x 5 places for each level, and the place of a tile is its number modulo 5. So the memory never grows, and a new tile takes the place of one far behind.
- **A late tile makes the reach of its level shorter** and leaves no gap. The picture waits for tiles only at the start and after a jump.
- **The numbers of the plants are made in the job** (`Made.piles`), and at most one tile goes to the card in a frame (`MOST_COME`). Before that, the main thread had frames of 40 to 90 ms.
- **`roads`, `plans`, `goods`, `folk`, `retro`, `lightmap`, `flat`** keep `Vec3` from a middle of their own.

## Known limits

- A portal between two places that are thousands of km apart is not exact.
- The cut plane of an old ruin in `wreck` is wrong when the middle moves in height.
- In the frame in which the middle moves, moving things have no way of their own for `.Gathered` edges, and the noise in the beams of light jumps once.
- `land.Tiles` cannot dig, has no caves and no saves of its own, and its weather is one for the whole land.

## Traps

- A function that captures something cannot be stored in a `let`. Write a function.
- A named last argument goes into a last struct parameter: give `at` of `Tiles.new` by position.
- Do not edit files while `tools/bit GAME` runs: its next call says "The code does not compile".
- The first start of `fells` compiles its shaders. On a busy computer one call of `tools/bit` can end without an answer. Call it again.
- A type for `land.Ground` goes to another thread as a clone. Keep it small.

## The walk of 4 km

Build with `blood build examples/fells --release -o dist/fells`. Write a file `ride.txt` with two lines, `120 press 26` and `121 press 225` (W and Shift from frame 120). Then:

    BLOODBIT_MEASURE=1 BLOODBIT_WINDOW=1 BLOODBIT_HANDS=ride.txt BLOODBIT_FRAMES=12600 sh tools/hidden.sh dist/fells > walk.txt 2>&1
    grep "slowest frame" walk.txt

`tools/hidden.sh` needs `weston`. Each second gives one line with the slowest frame and its parts. Read `RssAnon` in `/proc/PID/status` for the memory.

Numbers: 1280 x 720, RTX 3070, 20 m/s, a computer with much other work (load 46 to 75). "Slowest" leaves out the first two seconds.

| | Before the plants moved to the job | After, walk 1 | After, walk 2, stopped after 172 s |
| --- | --- | --- | --- |
| Slowest frame of a second, middle | 24.8 ms | 19.8 ms | 21.6 ms |
| 95 of 100 seconds are below | 56.5 ms | 40.0 ms | 43.7 ms |
| Slowest frame of all | 544.9 ms | 592.7 ms | 127.5 ms |
| Card, one frame | 4.05 ms | 4.07 ms | 3.71 ms |
| On the card | 224 MB, 250 MB from second 44 | the same | the same |
| Own memory while walking (samples) | 82 to 103 MB | 77 to 91 MB | from 80 MB, highest not read |

- **Open: single frames of more than 500 ms.** They came at second 167 (part "jobs") and at second 207 (part "scene to stage"), so not at one place of the walk. Other programs had the processor for only 15 to 29 ms of them.
  In walk 2 the system had 150 to 170 MB of the game in the swap and read up to 735 pages back in a quarter of a second. So the swap is the probable cause. It is **not proved**: no slow frame of this size came while the page faults were measured. Walk again on a computer with free memory.
- **The memory on the card grows once**, from 224 to 250 MB at second 43 in all three walks, and then stays the same to the end. That is near the place where the rain begins. The cause is not proved.
- A limit for the slowest frame is not in a test yet. The test of `fells` limits the memory only (80 MB, and the same at the end).

## Needs a true graphics card

- The walk of 4 km (above).
- The frames of `cube`, `tower`, `dominoes`, `swarm`, because `show_pile` and the hook `Part.worked` changed. Last numbers, old to new for 34d1fec, processor, median: cube 0.731 to 0.720 ms, tower 1.034 to 0.994, dominoes 1.269 to 1.224, swarm 31.075 to 32.610. The card was the same. Nobody measured them with the branch.

## What other issues can use

| Issue | On `main` now | Only on the branch |
| --- | --- | --- |
| #80 ways over a large land | `geo.Place` in `ways` | `tiles.arrived(level)` and `tiles.left(level)` name the tiles that came and went; `tiles.height(place)` |
| #81 a city that loads in parts | `geo.Place` | the same two calls, `Form.tile` and `Form.corner`; `Part.worked`; `Pile.refill` for thousands of copies from another thread; `carry` for ground round several places |
| #107 wind and gravity by place | `geo.Place` for bodies and forces | `tiles.weather` is one wind for the whole land. Wind that differs by place must be added to the shader of the plants |
| #108 a round world | `geo.Place` is exact on a whole planet, `picture_middle()` for shaders | `land.Ground` is flat: its height depends on x and z. A globe needs its own form of tiles. It can copy the way of the jobs, the picture with places modulo 5, and the reaches |
