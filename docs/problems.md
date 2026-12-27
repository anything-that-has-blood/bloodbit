# Problems: F12

You play, something looks wrong, and an agent shall find out why. Press **F12**. The game stands still, writes a folder and asks "What is wrong?". Write a line and press Enter, or press Escape. "Save and copy for an agent" puts your words
and the path into the clipboard, ready to paste.

It works in each game that runs from its sources, without a line of code. The folder is `problems/GAME-DATE-TIME` where the game was started, and Git leaves it out.

| File | What is in it |
| --- | --- |
| `state.md` | read this first: when it was, the commit, the computer, the times of the last frames, the lines of `app.debug`, and the commands that play it again |
| `note.md` | the words of the player, when there are some |
| `game.tape` | the seed, the saves, the window and all input since the start |
| `screenshot.png` | the window at that moment, without the question |
| `frames` | the last 10 seconds as small pictures, two each second, named by the turn |
| `times.csv` | the last 1,800 frames: the whole frame, the processor, and the wait for the card, in milliseconds |

## For the agent

```
tools/bit coins load problems/coins-20261227-091817 look see
tools/bit coins when lives < 0
tools/bit coins who lives
```

- `load` plays the tape in this code and stands at the moment of F12. All steps work from there: `at 3.2 look`, `follow`, `fork`, see [the loop](games.md#the-loop) and [time](judge.md#time-back-to-the-cause-several-ways-old-tapes).
- The tape has the number of the scene each 600 turns and at its end. `load` compares them. "The scene differs from that of the player between turn 600 and turn 1200" says that the replay is another game from there on: the code or the files changed (`state.md` names
  the commit), or something follows the clock, such as work on other threads that a game takes when it is done.
- After the repair keep the problem as a test: `load problems/NAME save GAME/tapes/NAME.tape`, and `tapes` plays it from then on.

## For the game

- `app.report_problem()` does the same as F12, for a button in a menu.
- `if app.debugs() { app.debug("Enemies", "12") }` gives lines that `state.md` has too. Without a condition they are always there.
- A finished game for players has it only with `bloodbit.Window { problems: true }`. Then the folder lies beside the saves, and nothing goes out by itself. It holds all that the player typed, so say that to them. The words of the question are `problems.title`,
  `problems.hint`, `problems.save`, `problems.copy` and `problems.skip` in the file of the languages.
- The game does not hear F12 while this is on. `BLOODBIT_PROBLEMS=0` turns it off, and `BLOODBIT_PROBLEMS=1` turns it on also without a window.
- After the question no key is down, as after a look at another window, and a caught mouse is free.

**Not here:** browsers and phones. A game that starts again from its pause menu begins a new tape. The tape holds up to 32 MB, some hours; after that the folder has only the pictures and the times.
For a crash there is no key to press: see [reports after a crash](shipping.md#reports-after-a-crash).
