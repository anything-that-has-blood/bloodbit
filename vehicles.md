# Handover: vehicles (#72) and cars that break (#84)

## What is on `main`

- `73a797b`: `bump` has `balance`, `heft`, `middle`, `weight` and `rest`.
- `0713066`: the package `rides` with springs, tyres, gears, helps and drivers of the computer, the example `rally`, and `docs/rides.md`. This is the small step of #72.
- `docs/rides.md` on `main` has no picture yet.

## What is on the branch `handover/vehicles`

Head: `c0ee2c7`, two WIP commits on top of `0713066`. `main` was 8 commits ahead at `c3ccd3a`. `git merge-tree` found no conflict. Nobody compiled the two together.

**It compiles**: `blood check` is good for `packages/bump`, `packages/rides`, `examples/rally`, `examples/yard` and `examples/crash`.

New on the branch:

- `examples/yard`: 11 rides (cars, kart, bike, tank, lorry with wagon, helicopter, aeroplane, boat), with ramps, bumps, ice, a lake and boxes. Tab goes to the next one, R stands it up. 8 cases for the sandbox, 2 tests.
- `examples/crash`: 1, 2, 3 drive against a wall at 30, 60 and 90 km/h, 4 sends two cars at each other, N is a nail, F is fire. 6 cases, 2 tests.
- `packages/rides/harm.blood`: the rules of damage. `packages/rides/hurt.blood`: dents, glass, smoke, fire, sounds and pieces that lie about. `harm_tests.blood`: 7 tests.
- `rides.wish_of(app, form)` for aircraft, foam behind a boat, a colour for one ride, `rides broken NUMBER` for agents.
- A bike with the help `lands` stands up two seconds after a fall.
- `Space.reshape(body, shape)` in `bump`, and `Rides.press` in `harm.blood`: the body for the physics follows wide dents in steps of 5 cm.
- The documents for all of it (`api`, `bump`, `changes`, `examples`, `rides`, `roadmap`, `tasks`).

### Tests

No test is known to be red. These are the last runs:

| Test | Result | After it, these changes had no run |
| --- | --- | --- |
| `packages/rides/rides_tests.blood`, dev | 15 passed | none in the rules |
| `packages/rides/harm_tests.blood`, dev | 6 passed, 1 did not compile | the 7th, "a car with a pressed front is shorter for the physics, until it is as new", compiles now and **never ran** |
| `packages/bump/bump_tests.blood`, dev | 8 passed, 1 did not compile | the 9th, "a body with another shape is found at its new sides, and keeps its weight", compiles now and **never ran** |
| `packages/rides/air_tests.blood`, `course_tests.blood`, dev | 4 and 3 passed | `Space.reshape` came later |
| `examples/crash/crash_tests.blood`, release | 2 passed | `Space.reshape` and `Rides.press` came later |
| `examples/yard/yard_tests.blood`, dev | 2 passed | one `dbg` line went out, and `Space.reshape` came later |
| `examples/rally/rally_tests.blood`, release | 2 passed | all of the branch came later |

The other tests of `bump` (`fall`, `far`, `keep`, `land`, `none`, `walker`) did not run after `Space.reshape`.

## Next steps, in this order

### #72

1. Take the branch, merge or rebase it on `main`, run `sh tools/setup.sh`, and `blood check` for the folders above.
2. Run the tests of the table, first the two that never ran.
3. `docs/rides.md` links three pictures that do not exist: `docs/pictures/rally.png`, `yard.png` and `crash.png`. Build the examples in release, then `sh tools/pictures.sh rally yard crash`, and look at each. `examples/crash/hands.txt` presses 3 in turn 2, so frame 60 should show the crash at 90 km/h. Nobody saw that frame yet.
4. Open the cases in the sandbox: `rally.cases`, `yard.cases`, `crash.cases`. No agent opened them yet.
5. Measure `tools/bit rally feel hold Up 3`, and also the brake and the hand brake. The full run did not end.
6. Try one web run: `tools/bit web rally`, then `tools/bit browser dist/rally-web`.
7. Commit without "WIP", with "(#72)" and "(#84)" in the message, and push to `main` with `sh tools/push.sh part`.
8. Tick the points of #72. Close it when all is done and tested.

### #84

1. Look at the crashes at 30, 60 and 90 km/h again, because the body for the physics now gets shorter: `tools/bit crash again press One wait 2.6 look as slow press Two wait 1.4 look as middle press Three wait 1.3 look as fast`.
2. Look at a door that hangs and swings. The rule and the picture code are there, but no picture showed a door that hangs.
3. Look at many damaged rides, near and far: the first 12 have dents of their own, the others take the battered form. No picture showed the battered form.
4. Measure the cost in an optimised build: `tools/bit crash fast report`.
5. Tick the points of #84. Close it when all is done and tested.

## Decisions and why

- **Damage is a few numbers** (`Harm`: at most 10 dents and 12 blows, one state for each piece, motor, fire). So it stays in a save, and the same hits give the same wreck.
- **Speeds count as against a wall.** Two equal cars share the speed, and a lorry takes less than a small car.
- **Rules use only `geo.sin`, `geo.cos` and `geo.sqrt`**, so the state is the same on all systems. Picture and sound may use `std` math.
- **The physics changes in steps of 5 cm**, only for a wide dent. Weight and balance stay. `Rides.press` gives the old shape back with `space.forget`.
- **Only pieces that a new dent can reach get a new mesh** (`Dent.touches`), and `Fine` keeps the neighbours of each corner. `build.softened` looked them up again for each dent and was too slow.
- **Each example has a `rides.toml` of its own**, because only files of the example reach the finished game. The ready kinds stand in `examples/yard/rides.toml`, and the tests of the package read that file.
- **A boat uses `rides.water`**, a height from the game. Water that flows is #42.

## Traps that cost time

- Only one build of a game at a time in one checkout. A second `tools/bit GAME` or `blood build` stops the first with "source was superseded by a newer owner". Three `blood build` commands side by side left one program. `blood test` beside a build works.
- A shader or a sound that is made after `start` gives a fault. A game with `rides.breaks` calls `sight.show` once at the end of `start`.
- `tools/bit`: `look NAME` wants a node. A picture with a name is `look as NAME`. Two keys at once are `hold Up+Left 1.5`. `again` starts from the beginning.
- At 30 km/h the car reaches the wall after about 2.3 s, so `wait 1.6` shows a whole car.
- Closures that capture cannot be kept in a variable: write a function. `bump.Shape` has no `Eq`.
- World places are `geo.Place` (f64) since #41. `vec.place()` and `place.vec3()` change between the two.
- A piece that fell off can lie on the box of the car and look as if it floats. The pieces fly out faster now (2.6 m/s).

## Numbers that count

On a flat road with all helps:

| Kind | 0 to 100 km/h | Fastest | From 100 km/h to 0 |
| --- | --- | --- | --- |
| hatch | 9.8 s | 177 km/h | 40 m |
| lorry | 22.9 s | 120 km/h | 54 m |
| racer | 2.5 s | 270 km/h | 23 m |
| bike | 4.0 s | 202 km/h | 46 m |
| kart | | 87 km/h | 14 m from 72 km/h |

- One crash run each, before `Rides.press`: at 30 km/h the motor keeps 75 percent, one lamp cracks and one breaks. At 60 it keeps 37 percent, and bonnet and bumper hang. At 90 it keeps 0, bonnet and bumper are gone, glass is broken or cracked, and two tyres are flat.
- `tools/bit rally feel`, not complete: the window answers after 2 turns when the player steers less, and that has no sound.
- `crash` with 11 rides, development build on a busy computer with an RTX 3070: 5.8 ms of the processor and 0.37 ms of the card in a frame, 288 draws, 288,000 triangles.
- The slowest frame when a burning car lands after the blast: 675 ms before the new `Fine`, 188 ms after it. Other programs had 258 ms and 138 ms of these. There is no number from an optimised build.

## What needs a true graphics card

- The three pictures of the documents, if a software renderer does not give the same picture.
- `tools/bit crash fast report` and all other times of a frame.

## What needs a person

- How the cars feel with a gamepad or a wheel, and whether the crash looks and sounds right. No agent heard the sounds.
