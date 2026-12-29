# Handover: armies (#73) and the rest of the land tools (#76)

## What is on `main`

- `a511237` (#76, core step): `Scene.repaint_part` and `Stage.repaint_part` send only the changed rectangle of a texture to the card. `Land.form`, `Land.cover` and `Land.cover_near` use it.
- `fda2029` (#76): the repair of its test in `packages/render/paint_tests.blood`. The jobs `tests` and `tests-windows` of the CI passed on this commit. `check-macos` was cancelled on it, so nobody saw that test on MoltenVK.
- **Nothing of #73 is on `main`.**

## What is on the branch `handover/armies`

Head: `702a138`, one WIP commit on top of `a5724fd`. `main` was 2 commits ahead at `c3ccd3a`. `git merge-tree` found no conflict. Nobody compiled the two together.

**It compiles**: `blood check` is good for `packages/army`, `examples/rampart`, `packages/plans`, `packages/ecs`, `packages/ways` and `packages/bloodbit`.

New on the branch:

- `packages/army`, the optional package: selection, orders, formations, sight, fog, fights, words for agents. `docs/army.md` describes it.
- `examples/rampart`: 200 against 200, and a wall with one gate. `measure.blood` measures a step with 400 and 5,000 units. It compiles, but it **never ran**.
- `packages/ways/room.blood`: `Map.free` (free floor ahead) and `Map.clear` (a straight way without a wall).
- `packages/plans/pointer.blood`: `plans.Pointer`, taken out of `Plan`, so that `army` and later the brush of #76 use the same one. It also repairs a fault that is on `main` now: the right stick moved the mark down when the player pushed it up.
- `Survey.right` in `bloodbit`: off when the right button gives orders.
- `papers.Kept` for `ecs.Entity`, so that a saved army keeps who is meant.

### Tests

No test is known to be red. These are the last runs, all in release:

| Test | Result | What had no run after it |
| --- | --- | --- |
| `packages/army/army_tests.blood` | 8 passed | the rebase onto `a5724fd`, and the repair of `Pointer` |
| `examples/rampart/rampart_tests.blood` | 4 passed | the rebase onto `a5724fd` |
| `packages/bloodbit/survey_tests.blood` | 9 passed | nothing |
| `packages/plans`, `examples/knoll` | 11 passed | nothing |
| `packages/ways`, `packages/ecs` | 18 passed, 1 did not compile | "an entity in a saved game keeps its number and its age" got a type since then, and **never ran** |

The CI never ran on the branch.

### Pictures

An agent looked at `rampart` on an RTX 3070: the start, the formation before the gate, the passage, the fight, a frame that takes all 200, and the orders on the ground. The fog ends at the wall, and the sight through the gate is a cone. The rings round chosen units are hard to see from the far camera of the start.

## Next steps for #73, in this order

1. Take the branch into a fresh worktree, bring `origin/main` in, `sh tools/setup.sh`, then run the tests of the table.
2. Write the lines that are missing. `docs/army.md` is the only page so far, and nothing links to it:
   - `packages/bit/api.blood`: `"army"` in `PACKAGES` (the size of the array grows by one).
   - `packages/bit/shelf.blood`: `("army", ...)` on a shelf.
   - `docs/api.md`, `docs/tasks.md` (select units, formation, fog of war, orders), `docs/examples.md` (after `rally`), `docs/changes.md` under "Next" (also `Survey.right`, `plans.Pointer`, `Map.free`, `Map.clear`), the list of packages in `docs/engine.md`, and `docs/plans.md` for `Pointer`.
   - `docs/roadmap.md`: an entry under "Have", and #73 out of "Action, films, vehicles, armies".
   - Then `tools/bit api --check`.
3. Make `docs/pictures/rampart.png`. An `examples/rampart/hands.txt` can choose units and send them before the picture (`press 67` is C, `press 82` is R, button 2 is the right one). Keep it near 100 turns, as in `mayor`. Then `sh tools/build.sh rampart` and `sh tools/pictures.sh rampart`, and look at it.
4. Commit without "WIP", with "(#73)", and push with `sh tools/push.sh part`. That is the small step of the issue.
5. Measure: `blood build rampart.measure.main --release -o dist/measure`, then `dist/measure`. It does each count five times and prints the middle, 95 of 100 and the best. Put the numbers with the name of the processor into `docs/army.md`.
6. Cases for the sandbox (`examples/rampart/cases.blood`, see `docs/sandbox.md`): a formation in a gate, the three formations, fog behind a hill, a fight, two bands that meet in the gate. Add a test that opens each case.
7. Try what no test and no agent tried: the groups on the cross of a gamepad, the button "Then" with fingers, a click on an enemy (attack) and on an own unit that is not chosen (follow), `army.look_again` after a wall fell, and the page (`tools/bit web rampart`, then `tools/bit browser`).
8. Close #73 when each point is done and tested.

## What is ready for the rest of #76

- `Scene.repaint_part` is there, and `Land.form` uses it.
- `plans.Pointer` (on the branch) gives the place of a brush with a mouse, a gamepad and fingers.
- `army.Fog` shows how a grid of numbers sends only its changed rectangle.
- Not begun: work on heights without a picture (`land.Field`), the brush in `plans`, colours of `spread` that follow the ground, price and undo in `knoll`, words for agents. Nobody measured a drag over 1025 x 1025 heights.

## Decisions and why

- **One way for each band, not for each unit.** `Trail` keeps the free room to the left and right at each metre, and each row takes as many units as fit. So a formation gets narrow before a gate and wide behind it without a special rule.
- **A unit looks for a way of its own only** when a wall is between it and its place. Without this, late units stood behind the wall for ever.
- **The first row waits** for those who are late or fight, so a band stays together.
- **Units that come no further push less**, so nobody blocks the others for ever.
- **Sight counts units for each square**, and views are kept as rows of bits. The rules, `Army.show` and the fog read the same numbers.
- **`Army.show(side)` gives only what that side may know**, so a bot that reads it cannot cheat.
- **Each unit looks for enemies once in 4 steps**, in a grid for each side, so a fight does not search all units for each unit.
- **`Simulation.undo` does nothing for an army**: a fight cannot be undone.
- **The fog is a box with a shader over the land**, so it also covers walls and towers.

## Traps that cost time

- `blood check` does not find all faults in the bodies of tests. Run the tests too.
- `Button.Right` has the number 2 in events, and 3 is the middle one. With 3 the camera moved and no order came.
- `input.stick` is positive for up, but the window counts down.
- An order goes to the middle of the nearest free square of the map: `move 0 -30` becomes `0.2 -29.8`. Do not test exact numbers.
- `tools/bit` plays the input again after a change of the code, but orders from `orders give` are gone then. Give them again.
- Two files of one package cannot have a constant with the same name. A `str` from a constant table needs `.clone()` when a function returns it.
- `let x = me.field` is a view, and it blocks a later call that changes `me`.
- The first build of an example took up to 14 minutes on a busy computer, later ones 1.5 to 5 minutes.
- With Mesa 26.3.2 (lavapipe) two tests of rays failed on this computer: `traces_a_cut` (`paint_tests.blood:845`), and line 394 when `traces_pictures` ran alone. Both lines are older than #76, and the CI passes them with its own Mesa. Nobody looked for the reason.

## Numbers that count

- The gate test, in a development build of an earlier state: 200 units needed 527 steps of 0.05 s. The other side saw the first one at step 256, when nobody was through yet, and all 200 were behind the gate at the end.
- There are no times of a step yet.

## What needs a true graphics card

- The comparison of `docs/pictures/rampart.png`, and the time of a frame: `tools/bit rampart fast report`.
- A late frame in a drag over 1025 x 1025 heights (#76).

## What needs a person

- How the selection and the orders feel with a mouse, a true gamepad and a phone.
