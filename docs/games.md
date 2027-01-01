# Make a game

For a game that uses bloodbit. For work on bloodbit itself see [engine.md](engine.md). In the folder of a game, write `bloodbit/tools/bit` where this page says `tools/bit`; the game is named `game` there.

## Start

`sh tools/new.sh ../my-game` in a checkout of bloodbit makes a game of its own: a Git repository with the engine as the submodule `bloodbit`. A game does not go into `examples`: those show the engine.
`sh tools/new.sh ../my-game shooter` begins with a [recipe](#recipes) in place of an empty floor. After a fresh clone `sh run.sh` or `make` gets all that is missing, and starts it. The other commands are in the `README.md` of the game.

The engine in a game comes without the models, sounds and pictures of its examples (`tools/light.txt`): 24 MB in place of 445. Their code and all documents are there. `git -C bloodbit sparse-checkout disable` gets the rest too, for example to play an example there.

The game keeps the version of the engine that it has. `bloodbit/tools/bit update` brings it to the newest one: it shows [what is new](changes.md), names each changed call that the code of the game has with its line, and compiles the game.
It changes nothing when `bloodbit` has changes of its own, and it says how to go back. `update 0.2.0` takes that version.

## Recipes

Small whole games to begin with or to take parts from. Each has a start, a way to win and to lose, a new round, sounds from numbers, promises, tests and a page of notes. `tools/bit shooter look` shows one in a checkout of bloodbit.

| Recipe | What it is | Take from it |
| --- | --- | --- |
| [platformer](../recipes/platformer/platformer.blood) | jump and run in 2D | a level as text, hearts, spikes, a safe place to come back to |
| [shooter](../recipes/shooter/shooter.blood) | first person, a yard with cover | aim mark, gun in the hand, waves, enemies that follow and shoot, red rim after a wound |
| [defence](../recipes/defence/defence.blood) | towers beside a path | money and prices, waves and towers in text files, bars over enemies, a route of places |
| [puzzle](../recipes/puzzle/puzzle.blood) | lamps to switch | start screen, choice of levels, undo, best results that stay, pause |
| [adventure](../recipes/adventure/adventure.blood) | an animated figure in third person | hills, stairs, jumps, steps that sound, things to carry, a clock |
| [rooms](../recipes/rooms/rooms.blood) | first person in a house at night | rooms, doors and lamps from letters, a wall with an opening, a door with a key, guards that see and follow |

## The way of a game

1. **Say what it is** in `AGENTS.md` of the game: what the player does, how one wins and loses, 2D or 3D, for which systems. The next agent begins there.
2. **Let the developer decide the art**: their own, found, generated or from code, for pictures, models and sounds. [Ask it once](art.md#agents-ask-first), write the answer into `AGENTS.md`, and use plain shapes until then.
3. **Agree on [the look before the rules](#the-look-before-the-rules).**
4. **Ask before you build**: `tools/bit how WORDS`, for each part of the game, in your own words (`how enemy follows the player`, `how inventory`). It finds the ready part, its page and an example that has it.
   No word at all lists every task ([tasks.md](tasks.md)). Then `tools/bit api NAME` for the exact form of a call, and `tools/bit code NAME` for one function or type of the engine, an example or your game.
5. **Smallest whole game first**: move, one danger, win, lose, start again. Look at it. Then more.
6. **Play it yourself after each step** with [the loop](#the-loop): the keys that a player presses, then `look` and `see`. Code that compiles proves nothing about a game.
7. **Look at each asset and each mechanic alone**, in [the sandbox](sandbox.md): a case for the door, the stairs, the jump, the hit. Let the developer judge there: `tools/bit game.cases open`, then `tools/bit judged`.
8. **Write the rules down**: `fn promises` for what must always hold, with `told.goal` for how one wins, and tests with `bloodbit.trial`.
9. **Done** means that all of this is true:
   - `blood test` passes, and `tools/bit game bots 1000` finds no fault. They stop after 60 s of your time, so a large game plays fewer: that is good too, and `fast bots 1000` plays more. A session plays 60 s: `bots 200 for 300` for a longer game. When chance cannot win it, a file of steps or a test wins it.
   - `tools/bit game check` has no fault, in the menu and in the middle of the game.
   - Somebody who never saw it knows from the window alone what to do, and how to start again.
   - `tools/bit assets` names no missing file, `tools/bit assets unknown` is empty, and `tools/bit judged` has nothing left to change.
   - You looked at a picture of the start, the middle, the end, and `resize 780 1688 phone`.
   - A game for the web is played on its page too, with the same steps: [the page](#play-the-page-too).

## The look before the rules

A look that is wrong costs the whole scene again: `siege` and `mayor` were rebuilt because the picture that the developer had in mind came late, and the first dark `temple` was thrown away.

1. **Ask for two or three reference pictures**, in the same message as the questions about [the art](art.md#agents-ask-first). Suggest some yourself: games or pictures that fit the words of the developer. Keep them in the repository of the game when their licence allows it, otherwise their addresses in its `AGENTS.md`.
2. **Build one still picture**: the real camera, the light, the ground, one figure and one thing in their final quality. Nothing moves yet.
3. **Show it beside the reference pictures**, and name yourself what is still different. Repair that first.
4. **Write the rules after the developer said yes to the picture.** When the developer wants no questions or is away, compare it with the reference pictures yourself, write the choice into `AGENTS.md`, and go on.

A game of plain shapes on purpose, such as a test of rules, needs none of this.

## When the engine lacks something

A feature is missing, broken or only half there. First `tools/bit how` with other words, and the smallest case that shows it. Only this game needs it: write it in the game. Other games would need it too, or it is a fault:

1. **Suggest a pull request to [bloodbit](https://github.com/anything-that-has-blood/bloodbit) to the user**, as soon as you know it and again in your last answer: what is missing or broken, the smallest case, what you would change, and how the game goes on until then.
   Do not hide it behind a way round it, and do not open the pull request before the user says yes.
2. **Go on with the game** meanwhile. A way round it gets a line under "Decisions" in the `AGENTS.md` of the game, so that somebody takes it out later.
3. **After a yes**: get the whole engine with `git -C bloodbit sparse-checkout disable`, work in the submodule on a branch (`git -C bloodbit switch -c NAME origin/main`) by [engine.md](engine.md), until `sh tools/check.sh` there is good. Then `gh pr create`; without the right to push, `gh repo fork --remote` first.
   In a game this takes the place of `tools/push.sh`.
4. **After the merge**: `git -C bloodbit fetch && git -C bloodbit checkout origin/main`, test the game, take out the way round, and commit `bloodbit`. A commit of the game must never name an engine commit that is only on your computer: nobody else could get it.

When the user wants no pull request, suggest an [issue](https://github.com/anything-that-has-blood/bloodbit/issues) with the smallest case.

## The loop

- **`tools/bit GAME [STEP...]`** is the one to use while you work, for an example (`tools/bit coins look`) and for your own game
  (`bloodbit/tools/bit game look`). It builds what changed, takes the new code into a hidden game that stays open, plays the same input up to the
  same turn, does the steps and answers with short text and small pictures: `tools/bit coins hold Right 1 look ball see`. A changed line is a
  picture after about 3 seconds, and a step without new code takes 0.1 to 0.3 s. A new field in a struct of the game takes about ten times as long, because all that knows the game is compiled again: add the fields that you need together. The first call in a checkout compiles the engine (10 to 25 s), the first
  call for another game takes about half of that. `tools/bit` alone lists the steps: time, keys, mouse and gamepad, pictures (parts, sides, moments, several values on
  one sheet, differences), the scene as text (what is seen, what hides it, why not), values, conditions.
  After larger changes `. bloodbit/tools/env.sh; blood check game` names the mistakes sooner, without a picture.
  The game stays open and stands still between two calls: begin with `again` when the steps need the start.
  After new code or a restart it plays its whole history again before the steps, and says how long that is: `plays 96.7 s (5800 turns) again`. `again` (or `seed 7`) as the first step prevents that. Use it when the old state is not needed.
  When a call ends before its answer, for example at a time limit, the game drops its steps, and the next call says so. The game then stands where it stood before them. The same happens when only something round the call ends, such as the shell of `timeout 600 tools/bit ...`: `nohup tools/bit ...` and `setsid tools/bit ...` go on without it (write `timeout 600 nohup tools/bit ...`, because `timeout` forgets a `nohup` before it).
  **Two agents in one folder** have a game each: the second one gets `dist/live/GAME.2`, with an input, saved tapes and pictures of its own, and hears whose game is open. The name of an agent is its session (Claude Code and Codex tell it).
  Agents of one session, and programs that tell none, share a game: a second call waits and says for which process. Give each one a name to keep them apart: `BLOODBIT_CALLER=ada tools/bit coins look`. `stop` and `fresh` close only the game of the caller.
  The sources in the folder are the same for all, so new code of one agent reaches the games of the others with their next call. For work on different changes take a worktree each.
  In a game of your own only its own name works here: look at an example in a checkout of bloodbit, or read it with `code`.
- **To read code: `tools/bit code NAME`**, not a whole file: `tools/bit code Scene.place` prints one function or type of the engine or of your game, the lines that use it, and
  the heads of what it calls. `code FILE` is the outline of a file with line numbers, `code FILE:LINE` the part around a line that the compiler named. A name that several
  things have gives their places, and a wrong name the near ones. No answer of `tools/bit` is longer than 4,000 characters: `tools/bit more 2` is its next page.
- A file with steps and `expect PATH = 3` is a test of a game: `tools/bit coins examples/coins/test.txt`. Rules alone are faster to test in Blood, without a
  graphics card: `bloodbit.trial<Coins>()` in `examples/coins/coins_tests.blood`, run by `blood test coins`.
- What must always hold is said once in `fn promises` of the game ("the ball stays between the walls"). `tools/bit` stops in the turn that breaks it and names the values
  ([docs/api.md](api.md#tests-of-the-rules)). A finished game contains nothing of it.
- **A call takes longer than 120 s**, such as `check` on a computer without a graphics card: `tools/bit GAME within 900 check` waits 900 s, and all limits inside the game grow with it. When the time is over, the answer says where it was: "It was at step 2, `check`, part `jumps` in turn 60". `tools/bit GAME check jumps` tries one part alone. A page has the same as `tools/bit browser FOLDER --within 900`. It counts only the time without anything new from the page, and while the browser works the command waits up to five times as long and says what for.
- **A call gets no answer**: the text says why. `SIGTERM ended the game` or `SIGKILL` is another program or a full memory, and no line of the game; `The driver of the card does not answer` names who else is on the card.
  `tools/bit GAME soft look` goes on without the card: the driver lavapipe draws with the processor (Linux: the package `mesa-vulkan-drivers`). `soft` is the first word of each such call, and a call without it uses the card again.
- `tools/bit GAME bots 1000` plays a thousand sessions by chance on all threads, and tells crashes, turns that never end, broken promises and, when `promises` names a goal, whether and how
  fast the game was won. Each finding is a tape for `load`. Run it after a change of the rules.
- **Before you say that a game is done: `tools/bit GAME check`.** It finds what one picture does not show, in less than a minute: pixels that flicker, things that
  jump or vanish when the camera moves, actions that nothing on the window explains, words that a language does not have, words and things that some people cannot see, menus that are cut or covered in the windows of a computer, a wide screen and a phone, also those behind the first buttons, late frames, and a game that
  does not close or start again. It looks at the present moment and 1.5 s later, so bring the game first to the place in question:
  `tools/bit coins hold Right 1 check menus`. Each fault has the steps that show it. `resize 390 844` gives the window another size, and `resize 780 1688 phone` a phone with a notch and buttons for the thumbs.
  A fault that is wanted gets a line in `check.txt` beside the game: the part and a name, such as `flicker water`. The test of the check is a game full of
  faults: `tools/bit faulty checks/faulty/test.txt`.
- **After you built a level: `tools/bit GAME places`** names what floats, what sticks in something else and what has a strange size; `places plan` is the level as letters, `places reach walker coins` what nobody can reach ([judge.md](judge.md#places-what-floats-sticks-or-cannot-be-reached)).
- **When one asset or one mechanic is wrong**: look at it alone, at the exact key or frame: [the sandbox](sandbox.md#agents-when-to-use-it).
- **To try a value of the game without new code: `tools/bit GAME set speed 3 wait 1 look`**, also `set mood Wild`, `set boats[2].at 1,0,2` or `set open true`. `values speed 1 3 9` is a picture of each, a turn later. It takes numbers, words, `true`, the names of a choice, places and colours,
  in structs of the game, in a `Vec`, an `Option` and a `Map<str, T>`, but not in a fixed array and not in types of a package. The replay has the value too. A value that is good belongs into the code.
- **To try several values of a constant: `tools/bit GAME hold Right 1 values PUSH 10 22 40 then found ball.at`**, as the last step of a call. It builds the game with each value, some seconds for each, plays the same input from the start, and shows a table and one sheet of pictures. `then PATH...` names what the table has; without it, all that differs.
  A constant takes a number, `true`, words or a place as `1,0,2`. The code stays as it is. `expect values.2.found > 3` in the next call asks the second value.
- **When a value is wrong: `tools/bit GAME when lives < 0`** goes to the first turn where it is, and `who lives` names the line that wrote it. `fork hold Right 1 or do jump` tries several ways from one moment, and `tapes` tells what your change does to all saved tapes ([judge.md](judge.md#time-back-to-the-cause-several-ways-old-tapes)).
- **To see what the code does: `dbg("hit ${name} $speed")` in the game, then `tools/bit GAME hold Right 2 log hit -wall`**. `log` has the lines since the start with their time; words choose the lines, a word with a minus leaves lines out, and equal lines one after another are one.
  `at 0.5 log` ends there, `expect log.lines = 0` is a test. Take `dbg` out again before you commit.
- **When the user says that something is wrong: ask for F12.** While a person plays, it writes the folder `problems/GAME-DATE-TIME` with a replay, pictures and their words. Read its `state.md`, then `tools/bit GAME load problems/NAME look` stands at that moment ([problems.md](problems.md)).
- **Before you say that it feels good: `tools/bit GAME feel`** measures the controls, the jump and the camera, and `feel hit health` tells which hits have no sound and no movement ([judge.md](judge.md)).
- **A game may keep very long lists** (heights, cells, a crowd): `value heights[70000]`, `until`, `expect` and `feel` read only what they need of them. Only `same`, `save` and `fork` still read all of it, and a million numbers take about 0.2 s each time. `checks/large` is such a game.
- When something is slow: `tools/bit GAME report` tells what each part of a frame costs, which names have the triangles and pixels, which nodes changed, and why some
  frames were slow. `without` switches parts off and measures that, `profile` names the functions, and `profile allocations` those that ask for memory in each frame. Before a change `report as old`, after it
  `report against old`: that tells only differences larger than chance. For true numbers `tools/bit GAME fast report`. Read the lines with
  "careful": the shared computer is often busy. `expect report.draws < 20` is a limit in a test, see `examples/coins/limits.txt`.
- **To see how a picture comes about**: `layers overdraw` colours each pixel by the number of surfaces it gets, `layers wires` shows the triangles, red where they cover less than two pixels, and both name the nodes to change first
  (`expect overdraw.most < 8`, `expect wires.fine < 0.5`). `layers passes` names what the renderer does for this picture, and `layers bloom` shows what one of these passes paints, before the next ones work on it. Crowds are not in the first two.
- **A limit for a time**: `tools/bit GAME limits` tells how long it takes from a changed line in `turn` to a picture (`change`), from no open game to a picture (`start`), what the processor does for a frame (`frame`) and the memory in MB. `limits change 20000 start 3000 frame 2 memory 900` fails above that.
  A slow or a busy computer does not make it fail by chance: a time counts in pieces of a small work that never changes, measured beside it on the same computer, and one good try of five is enough. So take a limit two or three times above what you see: it finds what became several times slower, not 20 %.
- The same input gives the same state, because `tools/bit` plays with even turns of 1/60 s and a fixed seed. So the whole state is a tape of the input:
  `save NAME` and `load NAME`. `same` checks the rule for your game. After a crash, `load crash` plays into it again. A run with
  `BLOODBIT_TAPE=my.tape dist/coins` writes down what a player does, and `tools/bit coins load ./my.tape` plays it.

### Play the page too

A page can break where the desktop does not: it has only the shaders that are known after `start`. Loading it proves little, so play it with the same steps:

    tools/bit web game && tools/bit browser game click 640 400 wait 3 look as hit

The picture is `dist/browser/hit.png`, and an error of the page makes the command fail. Its steps are those of `tools/bit GAME` for time, keys, mouse, gamepad and size; `tools/bit browser --help` lists them. Without a graphics card a page leaves out pictures while it plays, and draws the turn that `look` wants. When `tools/bit GAME` says that a shader is late, name it in `start` with `app.scene.shader_later(text)`.

## What large games taught

From `mayor`, a city with 60 free models that took many rounds:

- **Put your own picture beside [the reference pictures](#the-look-before-the-rules) after each step.** Words such as "realistic" cost a round each.
- **Look at each free model at the distance of the game** before you build on it. Many look good in a preview and lack a back wall, hold a whole street or have dark pictures. One light and one tone for all of them matter more than the detail of each.
- **Test the largest case early**: the whole city, the farthest view, all disasters at once. Shadows, shapes for far things and shaders that come late fail only there.
- **Play what the player does last.** The first click on a new weapon, a disaster or the end is where shaders and files are missing.
- **Show the frames a second from the first day** (`app.show_frames()`, F3). A person who plays sees at once what a change costs.
- **Take a fault to the engine**, with the smallest case ([above](#when-the-engine-lacks-something)). A trick in the game hides it from the next game.

## By kind of game

| The game has | Read |
| --- | --- |
| Pictures, models, sounds: who makes them, and how | [art.md](art.md) |
| Assets and mechanics to look at alone, and to judge | [sandbox.md](sandbox.md) |
| Models, pictures, fonts and sounds from outside | [assets.md](assets.md#in-a-game) |
| Walls, steps, hits, weight in 3D | [bump.md](bump.md) |
| Large pixels in 2D | [pixel.md](pixel.md) |
| Ground that falls and water that splashes in 2D | [grit.md](grit.md) |
| Sharp drawings in 2D | [drawn.md](drawn.md) |
| Thousands of equal things with rules | [ecs.md](ecs.md) |
| Many lights, many nodes, large meshes | [drawing.md](drawing.md#in-a-game) |
| Menus, levels, scores, saves, sounds and all else | `tools/bit how WORDS` |

## Facts

- Labels: the last value of most calls is a struct, and you name only the fields that you change: `app.scene.sphere(0.5, at: .{ y: 1.0 }, colour: 0xe8590c)`. Which ones there are says `tools/bit api NAME`.
- At turn 0 some things are not there yet: menus have no place, a game of pixels is black, a figure has no pose. `wait 0.1` before the first `look` or `click`.

- One unit is one metre, `y` is up, and a camera or a light looks along its own `-z`. Angles are in radians, but the angle of
  a `Lens` is in degrees.
- Triangles go clockwise when you look at their front.
- A node that nobody changes costs the processor nothing: do not call `move_to`, `show` or `paint` in each turn for a thing that stands still (`examples/dominoes`).
- `start` and `turn` cannot read files, because traits in Blood are pure. `app.texture(path)` tells the engine to read a
  picture before the next frame, and `app.sound(path)` a sound (Ogg Vorbis or WAV). Paths count from the folder where the game starts.
- Files of your own go into the folder `assets` beside `game`: `pack` and `web` take all of it into the finished game, and `app.content("levels")` finds `assets/levels.toml`.
  A file from any other folder, such as `packages/...` or the model of another example, goes along when `game/along.txt` names it: [files that several games share](packages.md#files-that-several-games-share). `web`, `pack` and the step `check` name each file that is missing there, with its place in the code and the line to write.
- `app.bytes(path)` gives the bytes of a file of your own, `.None` until the engine has read it. In `start` they are there at once: the engine runs `start` a second time.
- Weapons, levels, prices: a text file and `app.content("weapons")`, no reader of your own. [`docs/content.md`](content.md) has it on one page, `examples/golf` uses it.
- Trait functions cannot have `needs`. What a game wants from the machine it asks of `app`, and the loop does it. `std.Unsafe` cannot be in a bundle, so each `main` names it beside `bloodbit.Machine`.
- The game needs the package `bloodbit` in its `package.blood`, `geo` and `stage` when its own functions name a `geo.Vec3` or a `stage.Mesh`, and one `Dep` for each optional package.
- **Before you write Blood, read [its skill](../.claude/skills/blood/SKILL.md)**: it comes with the engine and fits its version of Blood. For an error of the compiler or a trap, search `references/errors.md` and `references/traps.md` beside it.
- `blood guide` explains the language on one page, after `. bloodbit/tools/env.sh`. What it leaves out: `std.num.min` for whole numbers and `std.f32.min` for others, `bloodbit.pow` in place of `std.f32.pow` ([the same on each system](api.md)), `std.text.join(list, ", ")`,
  `list.remove(i) ?? return` because it gives an `Option`, `let _ = app.play(sound)` when a call that gives a value is the last thing in an `if` or a function, a type for a list of plain numbers (`let all: Vec<f32> = [1.0, 2.0]`), and a closure that uses a name from outside cannot be kept in a variable: make it a function.

## A finished game

- `tools/bit pack NAME` (Windows: `tools\bloodbit.ps1 bit pack NAME`) makes a finished game in `dist` that starts on a computer without tools, with its shaders compiled.
- `tools/bit NAME phone` plays it on an Android phone or its emulator, on a Mac in the iPhone simulator, and answers with a picture, the times of its frames and its log: [phones](platforms.md#phones).
- `tools/bit web NAME` makes its web page. In a game of your own, call the tools from its folder: `bloodbit/tools/bit web game`, `bloodbit\tools\bloodbit.ps1 run game`.
- `BLOODBIT_HOME` names the folder of bloodbit when a game does not find it.
- Shops, achievements, reports of players: [shipping.md](shipping.md).
