# Handover: phones and tools

Nothing is half finished. There is no branch `handover/phones`, because all work is on `main`.
The whole check (`tools/check.sh`, `blood test --release`, `tools/look.sh` for all) did not run for these commits.

## The six points

| Point | State | Commit |
| --- | --- | --- |
| 1. #156, the pause button covers a panel | done, closed | 6934a21 |
| 2. #155, models with bones and `OLD_VERTEX` | done, closed | c3ccd3a |
| 3. `tools/bit 'GAME#LEVEL' hear all` listens to the first level | done | 3703621 |
| 4. `tools/bit` lives on when only its shell ends (note on #153) | done | 36677c3 |
| 5. A switch for the gyroscope in `tarn` (left from #59) | done | e39cf29 |
| 6. #93, #95, #97 | not begun in code, open | none |

Tests that passed, all with `blood test --dev`:

- all of `agent` (56) and `packages/bit` (89), before the last changes to `tilt`, `trial` and the bones
- `examples/tarn` with the tests of `bloodbit` for menus, corners, glass, trials and turns (49)
- the tests of `bloodbit` for bones, models and figures (34 before the last rebase, 5 for bones after it)
- "all four disasters" of `mayor`, with `--timeout=200`; the usual 30 s were not enough on a busy computer
- `sh tools/calls_test.sh`
- `tools/bit api --check` before the bones, and `blood check` with each push

## Point 6: what is proved, and where

The workflow `.github/workflows/phones.yml` was green in run 52430599081. It plays `cube` and `coins` in the simulator, and its touch test plays only `coins`.
The proofs on the Android emulator were made by hand, as the comments of the issues say. The workflow only builds the Android apps.

### #93, safe area, keyboard, words

| Part | Android emulator | iPhone simulator |
| --- | --- | --- |
| Menus and buttons stay away from the notch, also turned | by hand | pictures of the touch test |
| The keyboard opens, closes and does not cover the field | by hand, `paint` | **missing** |
| Words of a good size | by hand | pictures of the touch test |
| `check` looks at menus with a notch | needs no phone: tests of `agent` | the same |

### #95, reports after a crash

| Part | Android emulator | iPhone simulator |
| --- | --- | --- |
| A report goes out without another program | by hand, to a server on the computer | **missing**, the code only builds |
| The right for the network only with `reports` | by hand, in the bundle | iOS has no such right; the workflow checks the paper for Apple |
| A game that ends in its sleep does not ask | by hand | **missing**; the touch test ends the game while it is awake |

### #97, vibration, sharing, links, reviews, notifications

| Part | Android emulator | iPhone simulator |
| --- | --- | --- |
| Vibration | by hand | not possible, it needs a true iPhone |
| Page, share sheet | by hand | **missing** |
| Notification | by hand | **missing** |
| Review | reaches the library of Google; the emulator has no Google Play | **missing** |

## Next steps

This is a plan. Nothing of it was tried.

1. `phones.yml`: play `paint` and `pocket` too, in the step "Play both games on an iPhone", so that they are installed.
2. `tools/mobile/touch/Touch.swift`: make the game a parameter, and add three tests. The apps are `org.bloodbit.paint` and `org.bloodbit.pocket`.
   - **Keyboard** (`paint`): tap the field "Give them a name", wait for `game.keyboards`, tap keys, take a picture, close it, take another one. The title of the panel shows what was typed. The field must be above the keyboard.
   - **Report** (`coins`): start with `launchEnvironment["BLOODBIT_REPORTS"] = "http://localhost:8734/"`, move, `terminate()` while it is awake, start again with the same variable, tap "Send". Then do it once more with the home button before `terminate()`: that start must not ask.
   - **Pocket**: tap "Show it to a friend" (share sheet), "How this is made" (Safari comes to the front), and "Take a coin" ten times. Allow the notification in `com.apple.springboard`, press home, and wait 60 s for "The chest is full". Twenty coins ask for the review, and a chest rests 60 s after ten.
3. `tools/mobile/touch/run.sh`: start a small server that keeps the body of the `POST`, and look for `bloodbit report 1` in it. Add an `expect` line for each new picture.
4. `tools/mobile/ios.sh`: for `ios-sim` only, add `NSAppTransportSecurity` with `NSAllowsLocalNetworking` to `Info.plist`. It has no such entry now.
5. The simulator may hide the keyboard on the screen while it counts the one of the Mac: `defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false` before it starts.
6. Try it on a temporary branch: `gh workflow run phones.yml --ref ci-NAME`. Delete the branch afterwards. Download the pictures (`gh run download RUN -n iphone`) and look at them.
7. Then close the issues, or say what is left. Update line 3 of "The order of the work" in `docs/roadmap.md`, the part "iOS from an Apple silicon Mac" in `docs/platforms.md`, and "Reports after a crash" in `docs/shipping.md`.

The touch test taps at places in points. The simulator of the last run had 1206 x 2622 pixels, three for each point, so 402 x 874 points. `tools/bit pocket resize 1206 2622 phone look see` should tell the places of the buttons on Linux; my run was stopped before its answer.

## Traps that cost time

- A renderer in a test keeps pictures by their number. Before a second stage, call `renderer.forget()` and take `old.renewed()`. Without it the test paints with the pictures of the first stage.
- `TIME` and `OLD_TIME` come from `Stage.time`, which the window counts. A test without a window must count it itself, or nothing counts as moved.
- `.Gathered` moves the camera a little in each picture. Compare only runs with the same number of pictures (64).
- After `app.start_again()` a trial gave empty saves to `start`. This is repaired in 6934a21.
- `--release` tests of several packages side by side made no progress in 30 minutes on a busy computer. `blood test --dev PATH -k WORDS` took one to five minutes.
- `blood test bit` has two meanings: write `packages/bit`.
- An argument with a default takes no label when its type is a plain value: `app.option("aims", WORDS, false)`.
- In `tools/bit GAME resize 780 1688 phone look`, `look` takes the next word as a node, unless it is a step.

## What needs more than a computer without a card

- **A graphics card**: the numbers of #155 come from an RTX 3070. Nobody measured the time of the larger picture of the bones with many figures. Nobody looked at a figure with bones under `.Gathered` or with traced rays after the change; `limber` was looked at with the usual setting.
- **A Mac or the CI**: all of point 6.
- **A true phone**: vibration on an iPhone, and the feeling of the gyroscope in `tarn`.
- **A person**: whether the switch in the bag of `tarn` is easy to find.

## Found, not repaired

- The near zombies of `siege` (`NEAR` in `examples/siege/horde.blood`) move their corners in the shader and do not tell `OLD_VERTEX`. No issue yet, not measured.
- The bag of `tarn` can become higher than the window of a phone when it holds many kinds of blocks. This is a guess from the number of kinds (25), not tried.
