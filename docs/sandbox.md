# The sandbox: look at one thing alone

Every asset of a game, and every piece of its rules, in an empty room: a figure with its clips key by key, a sprite with its frames, a sound with its wave, the stairs with a figure that climbs them. It is what Storybook is for web pages.

**Agents change files, people judge.** The sandbox changes nothing. A person looks, turns knobs, and says "Good" or "Change it" with a few words. The words go to the agent with an exact address, and the agent brings the same moment back.

![A sprite that runs in the sandbox, with its clips, its frames and where it comes from](pictures/sandbox.png)

```sh
tools/bit sandbox open                          # a window for a person: all assets
tools/bit adventure.cases open                  # the same with the cases of a game. In your own game: bloodbit/tools/bit game.cases open
tools/bit judged                                # what the person wants changed, each with a command that shows it
tools/bit 'sandbox#examples/hero/knight.model?clip=Walking_A&at=0.4' look     # the same moment, for an agent
tools/bit assets [WORD | unused | unknown]      # the list: size, licence, who uses it, what it is, how it came to life
tools/bit describe PATH --about "..." --made "..."
```

## Agents: when to use it

| You | Do this |
| --- | --- |
| add or make an asset | [the way of an asset](#the-way-of-an-asset), before the game uses it |
| build a mechanic that a person sees or feels: a door, stairs, a jump, a hit, a pick-up | write a [case](#cases-a-mechanic-alone) with it, in the same work |
| look for a fault in an asset or a mechanic | show it alone first. Wrong there: repair the asset or the rule. Right there: the fault is in how the game uses it |
| hear "the walk looks strange" | ask for the address, or run `tools/bit judged`. Do not guess the clip and the moment |
| repaired something | look at **the same address** before and after, then ask the person to judge again |

Your own look finds what is broken. It does not say that something is beautiful: say "please judge" and give the command with `open`, and do not write "looks good" in place of the person.

## The way of an asset

1. **Ask who makes the art**, once for each game: [art.md](art.md#agents-ask-first).
2. **Bring it in with `tools/bit add`** ([assets.md](assets.md)), not by a copy. It repairs the file and writes the text file beside it. Say what you know at once: `--about` and `--made`.
3. **Say what it is and how it came to life.** The text file must answer these questions for somebody who was not there:
   - `about`: what it is, and what it is for in the game.
   - `made`: **found**: the address is enough. **Drawn or recorded**: by whom, with what. **Generated**: which model, from which words, which seed, and what was done afterwards. **From a script**: which one.
   - `licence` and `author`.
   - `frames`, for a picture that moves: `--frames "8x3 idle, run, jump"` is 8 across and 3 down, and each row is a clip. `--frames 5x5` is one clip that goes on in the next row.

   ```sh
   tools/bit describe assets/mole.model --about "The miner who sells lamps" --made "generated with Kandinsky3D from a picture that FLUX.2 klein 4B drew; words and seed in assets/make/words.txt"
   tools/bit describe assets/sounds --made "recorded by Ada with a phone" --licence CC0-1.0
   ```

   For a folder the words count for all files in it that have none of their own. **Never invent an origin.** When nobody knows it, leave it empty, tell the user, and do not publish the game with it.
4. **Keep what made it**: the words, the seed or the script, beside the game (`examples/hoard/make`). Without them nobody can make a second one that fits.
5. **Look at it alone**: `tools/bit 'sandbox#assets/mole.model?person=yes' look "sandbox now"`. Check the size beside the person, the front, that it stands on the ground, the names of the clips, holes and dark pictures. Then each clip, at its first key, in the middle and at its end.
6. **Let the person judge**, then use it in the game.

## Keep the library in order

Run these after a change of assets, and before a game is done:

- `tools/bit assets`: names in the code without a file stand at the top. Each one is a fault.
- `tools/bit assets unknown`: no licence or no origin. Write it down, or tell the user.
- `tools/bit assets unused`: files that no code names in full. A name that the code puts together (`"$FOLDER/$name.png"`) stands here too, so read the code before you delete one, and ask the user.
- Bring a file in again with the same words, or with `--name`. `about`, `made` and `frames` stay. When it was made anew in another way, say the new `--made`.
- `tools/bit credits` writes `assets/CREDITS.txt` again, `tools/bit licences` warns.

## Cases: a mechanic alone

A case is a moment of the game that begins at once: the figure stands before the stairs, the door is shut, one enemy is left. The file `cases.blood` beside the game holds them, and `tools/bit GAME.cases` plays them. [The cases of adventure](../recipes/adventure/cases.blood) are a whole example. `tools/bit web GAME.cases` makes a page of them, for a person who has only a browser. Models of other examples come along with [a line in `along.txt`](packages.md#files-that-several-games-share).

```blood
namespace game

const CASES: [(str, str); 2] = [
    ("door", "It opens without a jolt, and the figure does not stick in it")
    ("stairs", "The feet stand on the steps")
]

struct Cases { box: sandbox.Sandbox, play: Option<Play> = Option.None }

impl bloodbit.Game for Cases {
    fn start(mut app: bloodbit.App) -> Cases { Cases { box: sandbox.with_cases(CASES) } }
    fn parts(mut me: Cases, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.box, mut app) }

    fn enter(mut me: Cases, mut app: bloodbit.App, level: str) {
        me.play = .None
        if level == "door" { let play: Play = bloodbit.Game.start(mut app); play.walker.at = BEFORE_THE_DOOR; me.play = .Some(move play) }
    }

    fn turn(mut me: Cases, mut app: bloodbit.App) {
        let play = std.mem.replace(mut me.play, Option.None) ?? return
        play.door.speed = me.box.number(mut app, "speed", 1.5, 0.2, 5.0)
        if me.box.press(mut app, "open") { play.door.opens = true }
        bloodbit.Game.turn(mut play, mut app)
        me.play = .Some(move play)
    }
}
```

- `package.blood` gets `Dep { name: "sandbox", allow_ffi: true }`. The file has no `main`: `tools/bit` gives it one, and the finished game has nothing of it.
- **Use the rules of the game itself**, as here, and not a copy of them. A copy is right while the game is wrong.
- The words beside the name say what a person shall see there. Write them so that somebody can answer yes or no.
- A case is a level: what `enter` makes goes away with it. `enter` also gets the names of assets, so leave those alone.
- **A game with packages in `fn parts`**: call `app.start_parts(mut play)` at the end of `enter`, and give the parts on in `parts` of the cases, as [the cases of rampart](../examples/rampart/cases.blood) do. Without it a package starts only the first time that a case hands it on. A package that a case makes itself, as [borough](../examples/borough/cases.blood) makes its houses, needs only `parts`, and then it is a step too: `tools/bit borough.cases level inn "layout faults"`.
- A file of `app.content` is there only for `start`. Read it in `start` of the cases, keep it, and hand a copy to the game in `enter`, as [rally](../examples/rally/cases.blood) does.
- Knobs: `number`, `yes`, `choice`, `press`. The first line that asks makes the knob, and each turn gives its value. `turned("name")` is true once after a change, for a case that must build something again. Give a knob to each number that you are not sure of. When the person found the right value, write it into the game.
- `me.box.orbit(mut app, target: ..., distance: 5.0)` in `enter` gives a camera that the mouse turns, for a case without the camera of the game.
- A test opens each case, so that none of them breaks silently: `trial.app.go_to("door")`, see [the tests of adventure](../recipes/adventure/adventure_tests.blood).
- A case also shows a fault: write the case that has it, repair the rule, and leave the case there.

## In the window

- **List** at the left: all cases and assets. Green is judged good, orange shall change. "Find" leaves only names with these letters.
- **At the right**: what it is, where it comes from, its licence, its size, and the knobs.
  - A model: clip, a second clip `beside it`, `key before` and `key after`, the time in the clip, bones, a person of 1.8 m, shapes of the face.
  - A picture: columns and rows, clip, frames a second, `one frame back` and `one frame on`, the frame before as a faint shadow, sharp pixels, the whole picture.
  - A sound: play, again and again, pitch, volume. Its wave is orange where it is too loud.
  - A material on a ball, a box and a wall. A sky round three balls: a mirror, a smooth one and a rough one.
- **Below**: "Time stands", one turn, slower, again from the beginning, the address to copy, and the verdict. F1 hides all of it.
- **On a phone held upright**, and in each window with fewer than 640 points across, the case has the whole window. The button `Sandbox` at the top opens the bar with the verdict, and from there the list and the knobs, one at a time.
- `Good` and `Change it` write a line into `judged.txt`. It stays on your computer (`.gitignore`), and for each thing and clip the last word counts.

A fault that shows only in the middle of the game is a case for [F12](problems.md): it keeps a replay. Make a case here when you know which mechanic is wrong.

## For agents, as words

`tools/bit sandbox "sandbox now"` tells the address, the facts and all knobs with their limits. `"sandbox list knight"`, `"sandbox go ADDRESS"`, `"sandbox set at 0.4"`, `"sandbox press key after"`. Put each of them into quotes: a line belongs to the sandbox as a whole. What changes something is on the tape, so `hear all`, `check` and a saved tape play it again.

An address is `PROGRAM#CASE?KNOB=VALUE&KNOB=VALUE`. Knobs that stand where they began are not in it, and `view` is the place of the camera. `at` or `frame` in it makes the time stand.

    tools/bit 'sandbox#assets/hero.model?clip=Walk' "sandbox set at 0.1" look full as a "sandbox set at 0.5" look full as b

Limits: fonts and the `.toml` of an atlas have no room yet. Two clips stand side by side, they are not mixed. Animations from code, such as those of `pen` and `drawn`, need a case of the game.

## From outside: a studio round the game

A page with the game in a frame can show the knobs in its own way, and the sandbox hides its panels. `tools/bit web --try game.cases` makes the page of the cases. It takes 4 s after a changed line, and is larger and slower than the one for players.

```js
const say = (text) => frame.contentWindow.postMessage({ bloodbit: `sandbox ${text}` }, "*");
say("outside");                      // hides the panels. From now on each change comes as a message `sandbox {...}`
say("go stairs?pace=2.5");           // the same address as everywhere
say("set pace 3");  say("press open");
say("still");  say("step");  say("still no");  say("again");
say("pace 0.25");                    // slower
say("to 2.5");                       // again from the beginning, and the time stands after 2.5 s: two versions show the same moment
```

- The answer is JSON: `case`, `address`, `about`, `facts`, `gone`, `still`, `seconds`, `faults`, and `knobs` with `name`, `kind` (`number`, `yes`, `choice`, `press`), `value`, `first`, `low`, `high` and `all`. A mistake comes as `{"error": "..."}`.
- `gone` counts the messages `go` that the open case has followed. A page that sent as many knows that it sees the right one, also when it is the same case as before: a `set` sent earlier would be lost.
- The game can stand in a frame that is closed to the page round it: `<iframe sandbox="allow-scripts allow-pointer-lock">`. Its server then needs `Access-Control-Allow-Origin: *`.
- A small frame shows the menus of a large window, only smaller, with `index.html?BLOODBIT_LAID=1280`. It draws no more points than it shows.
- A case begins with `app.time` at 0 and the same `app.chance` each time.
- The same moment gives the same picture, byte for byte on one computer: `index.html?BLOODBIT_PICTURE=page&BLOODBIT_WINDOW=1&BLOODBIT_SPARING=1&BLOODBIT_FRAMES=90`, with the messages sent in the event `bloodbit` of the document. `lastPicture` has it.
- A game gets these messages in `app.messages()` too. They all begin with `sandbox `.
