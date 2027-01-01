# Work on the engine

For a new feature, a repair or a faster part of bloodbit itself. An example is work on the engine too. For a game see [games.md](games.md).

## The way of a feature

1. **Look first.** `tools/bit how WORDS` (is it there under another name?), [roadmap.md](roadmap.md) (is it planned, and in which order?), `gh issue list --search WORDS` (does an issue say what "done" means?).
   Then `tools/bit code NAME` for the code that comes nearest. Follow its way.
2. **Choose the place.** Useful for nearly every game: `bloodbit`. For one kind of game: an [optional package](packages.md). For one game: into that game, not here.
3. **Write the call first**, as a game would say it, in an example. When the example is a whole game for players, [agree on the look](games.md#the-look-before-the-rules) before you write its rules. Then make it work. [The loop](games.md#the-loop) of `tools/bit` shows an example as it shows a game.
4. **Test it** without mocks: `bloodbit.trial` for rules, a file of steps for `tools/bit`, a picture that you looked at. An asset or a mechanic also stands alone in [the sandbox](sandbox.md). Try the web too ([four systems](#four-systems)).
5. **Make it known**: [the rules](#rules) say which documents change in the same commit.
6. **`sh tools/push.sh part`** brings it to `main`: it tests only what you changed, in minutes. Push each finished step by itself. Then look at the CI, which tests all the rest: the work is done when that is good too.
   `sh tools/push.sh` tests the whole engine before the push, which takes 5 to 15 minutes. Take it only when the user asks for it, or as the lead of [several agents](#several-agents-at-once).

**When you come from a game** (the engine is the submodule `bloodbit` there): the user must want it, and the work goes into a pull request in place of step 6. [The steps](games.md#when-the-engine-lacks-something).

## Several agents at once

The lead gives out the work. Each other agent does one **part** of it in a worktree of its own. The CI and the lead run the long checks once for all: when six agents ran them side by side, 22 commits waited 2.5 hours.

**You do a part:**

1. Test with `blood check` and with the tests that you wrote or changed. Look at two or three examples that the change touches.
2. Run `sh tools/push.sh part` after each finished commit. It takes the work of the others, compiles, asks the linter and `tools/bit api --check` about the files that you changed, runs the tests of the packages, examples and recipes that you changed and the long tests of the games that use these packages, compares the pictures of the changed examples, and pushes. It takes the place of `tools/push.sh`, `tools/check.sh`, the whole `blood test --release` and `tools/look.sh` for all examples.
   On 4 threads without a graphics card the tests of `bloodbit` take 58 s, those of `render` 38 s, those of `bit` 15 s, and all 104 pictures 8 minutes. What does not end in 15 minutes stands under "Still to try": give these words to the lead.
   A red test or picture that also fails without your commit belongs to somebody else: tell the lead, and push again after the repair.
3. Report which tests, pictures and systems the change could alter that you did not try. In the issue, write that the whole check is still to come.

**You are the lead:**

1. Look at `uptime` and `df -h /tmp` first. Six agents fill 16 threads, and full tests need some GB for temporary files. When `/tmp` is small, name another folder for `TMPDIR` in each task.
2. Give agents that work at the same time different packages. A change that goes through the whole core, such as a new type for places, gets its turn alone.
3. An agent knows only its task. Write into it: the issue, the files that others change at the same time, and "You do a part: follow Several agents at once in docs/engine.md".
4. When all parts of a group are pushed, look at the CI of the newest `main`: it runs all tests on three systems, and `gh run view ID --log-failed` names what is red. Give each fault to the agent whose commit brought it.
   Here do only what the CI cannot, on a true graphics card: `tools/bit together`, `sh tools/build.sh entry_all`, `PICTURES=dist/pictures PROGRAM=dist/entry_all sh tools/pictures.sh`, then `tools/bit compare dist/pictures` and `tools/bit together remove`.
   Use a checkout that nobody else uses. The group is done when both are green.

## Jobs that take longer than a call

A command in the background ends at its time limit, at most two hours, and takes with it all that it started. A job that can take longer than 30 minutes (models on the graphics card, all pictures, a download) runs apart from the command that waits for it:

    setsid nohup sh -c 'COMMAND; echo "exit $?"' > dist/JOB.log 2>&1 &

Then wait in a second command, and start only this one again when it reaches its limit:

    until grep -q '^exit ' dist/JOB.log; do sleep 10; done; tail -5 dist/JOB.log

Wait for the line in the log, as here. A search for the name of the job with `pgrep -f` also finds the command that waits, and never ends. Before you start a job again, look at the log: the first one can still run.

## Commands

- `sh tools/setup.sh`: once, gets the two C libraries into `packages/*/vendor` (not in Git). `READY=OFF sh tools/setup.sh` builds them. After a change of `tools/nri.sh`, `tools/sdl.sh` or `tools/parts.ps1` the CI builds new ready ones
  (`ready.yml`); then `sh tools/ready.sh lines > tools/ready.txt` and commit it.
- `sh tools/release.sh 0.2.0`: makes a version. First `VERSION` in `packages/bloodbit/parts.blood` gets the number, and "Next" in [changes.md](changes.md) becomes its heading; push that. The script waits for the CI, writes the checksums and pushes
  the tag; `release.yml` makes a new game on three clean systems and then the release. `sh tools/update_test.sh` tries `tools/bit update`.
- `sh tools/versions.sh`: tells for each work of others the version here, the newest one, and where ours is written. **Run it before each release, and when a library has a fault that a newer version may repair.** It changes nothing and takes a minute; with words such as `SDL android` it asks only for these.
  It reads the versions from the scripts, so a new line that fetches something is found by itself. `sh tools/versions_test.sh` (a part of `tools/check.sh`) fails when `THIRD_PARTY.md` does not name a work with its version.
- `sh tools/calls_test.sh`: plays `coins` with callers of `tools/bit` that go away, and with two at the same time. It compiles the game for each of the two, so it takes a minute or more. Run it after a change of `packages/bit/live.blood`, `packages/bit/calls.blood` or `packages/agent/agent.blood`.
- `sh tools/check.sh`: compiles all, runs the linter and then the tests, in up to six groups at once. It takes 4 to 7 minutes on 16 threads, and 11 when nothing is compiled yet. The tests are optimised (`blood test --release`): for one package `blood test --release coins`.
- `sh tools/skill.sh`: copies the skill of the pinned Blood into `.claude/skills/blood`. Run it with each [new version of Blood](#a-new-version-of-blood). Do not edit the copy.
- **A test that takes more than 5 seconds gets `@tag("long")`** in the line above it. No push to the CI waits for it: `sh tools/check.sh long` runs all of these, and `.github/workflows/night.yml` does so each night on three systems (`gh workflow run night.yml` for now). `blood test --release FOLDER` and `sh tools/push.sh part` still run those of what you changed.
  Tests of `render` never get it: without a graphics card the night would leave them out too.
- `sh tools/speed.sh [COMMIT]`: runs all `bench_` functions of this commit and of an older one in turns, by itself of a day ago, and fails when one became much slower. The night does this too. Something that a game does in each turn and that took you time to make fast gets a `bench_` function in `NAME_bench.blood`.
- `tools/bit sizes`: no example may be longer than the same one in three.js (`compare/three`, [`docs/sizes.md`](sizes.md)). `tools/check.sh` runs it.
- `sh tools/push.sh part` is the usual way to `main`, and `sh tools/push.sh` the long one. The long one takes the work of others, checks, compares some pictures and those of the examples that you changed, and pushes when all is good.
  A second one on the same computer waits for the first. `sh tools/push.sh part` tries only what you changed, for [several agents at once](#several-agents-at-once).
  **When your work is done and tested, commit it and push it with this command by yourself, directly to `main`. The owner wants no question, no confirmation, no branch and no pull request.**
- `sh tools/look.sh [NAMES]`: builds examples and compares their pictures. Run it for all after a change of the renderer: more than 12 become one program, which builds in a minute or two. Without a graphics card it draws only the last frames.
- `sh tools/valid.sh [NAMES]`: plays built examples with the validation layer of Vulkan, also without a graphics card (then with `BLOODBIT_SPARING=1`). `PROGRAM=dist/entry_all` plays them all. Run it after a change of `gpu` or `render`; a message is a fault. It also names what is still on the card at the end (`has not been destroyed`): who makes something new in `render` gives it back in [`end.blood`](../packages/render/end.blood).
  `tools/bit NAME checked look` does it for one picture while you work, and each message begins with the pass and the node that were drawn: "gpu: the pass `solid`, the node `ball`: VUID-...".
- The site is automatic, and GitHub builds no example after a push. **After the push, `sh tools/push.sh` builds the pages of the examples whose own files changed here**, a minute or less for each, and puts them online. Each push that changes documents puts these online alone, in about 5 minutes (`.github/workflows/site.yml`).
  Each night GitHub builds all pages again whose engine changed, and those that a computer could not build. A change of `packages` alone is online the next morning; for one page now: `sh tools/site.sh NAMES` after the push, for all: `gh workflow run site.yml -f build=changed`.
- A broken page stops the build of the night, so try one here first when you change `web`, `gpu` or a shader: `tools/bit web cube`, then `tools/bit browser dist/cube-web --picture dist/cube.png`.
- The CI tests each push on Linux, Windows and macOS (`check.yml`, on Linux and Windows with the tests and on Windows also the pictures in jobs of their own, and `check-macos.yml` alone because a free Mac can be missing; `again.yml` then starts the run again; `speech.yml` asks each system what a screen reader finds in a menu, and presses there, when that part changed), beside the site and later than it. `tools/push.sh` is the first test: do not wait for the CI, but repair what it finds.
- `sh tools/build.sh NAME`, `sh tools/run.sh NAME`: one example.
- `. tools/env.sh; BLOODBIT_PICTURE=dist/x.png dist/NAME`: a picture without a window. Look at it.
- `tools/bit together`, then `sh tools/build.sh entry_all`: one program with all examples, in the time of one. `PROGRAM=dist/entry_all sh tools/pictures.sh` paints
  with it, `tools/bit together remove` takes its package away. The CI does this.
- `sh tools/pictures.sh [NAMES]`: paints `docs/pictures` again from the built examples.
- `sh tools/hidden.sh dist/NAME`: a real window that nobody sees (needs `weston` or `xvfb`). Use it with `BLOODBIT_WINDOW=1 BLOODBIT_FRAMES=100`.
- `sh tools/on.sh windows check|look [NAMES]|test|window`: the present commit on a hidden Windows on this computer, before a push, see [platforms.md](platforms.md#windows-at-home). Run it after a change of `window`, `gpu`, `host` or `tools/*.ps1`.
- `sh tools/hidden.sh sh tools/wine.sh [NAMES]`: plays the Windows program of the CI with Wine and compares its pictures, see [platforms.md](platforms.md#windows-programs-with-wine). Run it after a change that touches Windows.
- `sh tools/hidden.sh sh tools/shake.sh NAME`: changes the size and the state of a real window some hundred times. Run it after a change of `window`, `host` or `gpu`.
- On Windows: `tools\bloodbit.ps1 setup|check|build NAME|run NAME|pack NAME`. `docs/platforms.md` says what each system needs and how it was tried.
- `tools/bit web NAMES`: the web page of a game in `dist/NAME-web`, on each system. `--try` makes it faster, but larger and slower for the player, and `NAME.cases` is the page of the cases. Needs `wasm-ld`. One at a time in a checkout.
  A folder `web` beside the code of the game goes there too: icons, a manifest, and `head.html` with the title and what else belongs into the head.
- `tools/bit browser dist/NAME-web --picture dist/x.png`: plays it in a hidden Chrome; an error of the page makes the command fail. Steps after the folder play it: `click 640 400 wait 3 look as hit`. `--software`
  draws without a card and only the last frames, `--drag 300,0` pulls the mouse, `--portrait` is a phone held upright, `--serve` only opens the server. `--hands FILE` plays a file of hands from this computer. `BLOODBIT_BROWSER` names another browser.
- `tools/bit site NAMES`: puts pages that `tools/bit web` built into the whole site in `dist/site`. `site.yml` does this. The game goes to `NAME/game/`, and `NAME/` is the player round it. It also writes the first page, the page of all examples, the players and the
  documents: they come from `docs/examples.md`, from the examples and from `docs`, so nobody writes them by hand. The templates, the style and the script are in `packages/bit/site`. A new page in `docs`
  gets its place in the menu in `packages/bit/shelf.blood`; `tools/check.sh` fails without it.
- `tools/bit state NAMES`: plays built games for 10,000 turns, also their pages when `dist/NAME-web` is there, and says where the state differs. `tools/bit state within 600 NAME` waits longer for a page. The CI compares all systems with `tools/bit state compared`: the list `COMPARED` in `packages/bit/state.blood` has a game for each kind of rules. A new kind goes there when its 10,000 turns take less than a minute and `state` is not the same number all the time, as it is for a game without nodes.
- `tools/bit serve FOLDER port 8123 slow 100 lost 10`: a server for files on this computer with a bad network (the package `fileserver`, which the tests use too), for a game that gets its packs from a server, see [packs.md](packs.md#try-a-bad-network).
- `tools/bit compare FOLDER [NAMES]`: compares pictures with `docs/pictures`. The mean counts each square of 2 x 2 pixels as one, so the fine noise of the texture filter of another card is no fault. Without names it compares those of all examples; a picture for a guide only needs a name that no example has.
- [The loop](games.md#the-loop): `tools/bit` to see, test and measure an example.

## Rules

- **Blood first.** New code is Blood: the engine, games, tests, and the tools of this repository (as commands in `packages/bit`). Look for a Blood package before you write
  your own or take a C library. If a part ever needs a server, it uses [Bloodline](https://github.com/anything-that-has-blood/bloodline). No new Python, Node or C++.
  - Another language is only for what Blood cannot do yet: shaders, the page of a browser, calls to C libraries, scripts that run before Blood is there, and a script
    inside another program (Blender). Keep it as small as possible, and say in the commit why it is not Blood.
  - When you change an old tool in another language, move it to Blood if the step is small. First run both on the same input, also on broken input, and compare the answers.
    The old one goes in the same commit, with all places that call it. What is left stands in `docs/roadmap.md` under "More of it in Blood".
- **Rules never use the angles and powers of the system** (`std.f32.sin`, `atan2`, `pow`, `exp`, `ln` ...), because these have another last digit on each system: `geo` has its own. `tools/bit api --check` names a new use in `packages`. What only draws, sounds or makes files stands in [`packages/bit/maths.blood`](../packages/bit/maths.blood) with its reason.
- A game names only what differs: good first values everywhere, and code that repeats in the examples moves into the engine. Short is not cryptic: full words, and one way to do each thing.
- A feature is done when agents can find it: a line in [api.md](api.md) or a page of its own in `docs`, and in both cases a line in
  [tasks.md](tasks.md) in the words of somebody who wants to make a game ("inventory", "checkpoint"), because `tools/bit how` answers from there. `tools/check.sh` fails for a public name
  that nothing explains, for a call in the documents that is not in the code, for a link to a missing file, and for an example or a page that [tasks.md](tasks.md) does not name.
- **[changes.md](changes.md)**: a new thing for games gets a line under "Next", and a public name that goes away gets one with the old and the new name. `sh tools/version.sh names` finds those that you forgot.
- `recipes` has small whole games that `tools/new.sh NAME KIND` copies. A change of the API that makes a game shorter changes them too. They stay small: one of each kind, and a technique alone goes into `examples`.
- It also has an example, a test and a picture that somebody looked at. In the same commit `docs/roadmap.md` changes: the thing leaves the open lists and gets a few words under "Have" when no line there covers it, its issue is closed or says what is left, and a new example gets its line in [examples.md](examples.md).
- **`examples/tarn` shows all that the engine can do.** When a feature is done (light, ray tracing, water, sound, physics, menus, anything that a game of blocks can use), add it to `tarn` in the same work,
  or put it into the list "Next for tarn" in `docs/roadmap.md` with the reason why not yet. It must fit the game and not only stand in it. When a system cannot do it, `tarn` falls back by itself and still
  plays on the web. Afterwards look at a picture by day, by night and in a cave, and compare `tools/bit tarn report` with the one before.
- `README.md` and the first page of the site are for people and stay short: what bloodbit is, a few pictures and links. The README has the smallest program and the same order as the README of [bloodline](https://github.com/anything-that-has-blood/bloodline), but no list of examples and no instructions. Its table "What it has" is on the first page too: a feature gets at most a few words there, in the words that people search for, and only when it is large. Write no text there that a page in `docs` has already.
- Each new example gets its line in [examples.md](examples.md) with a link to its page, in the last group "One technique each". The groups above it are the choice for visitors, about 36 in all: when one comes in there, another one goes down. Before you make a new example, look whether an old one can show the technique. The program itself has a line `/// Shows: Technique. How it works in one or two sentences.` above its `namespace`: its page and its card show it. Instructions go into this file, into [games.md](games.md) or into the page of the feature.
- Most games name only `bloodbit`. Put helpers there when a game needs a value from below (`bloodbit.vec3`). A place in the world is a `geo.Place` in each new call, all that is relative a `Vec3` ([worlds.md](worlds.md)). Blood has no names for types of other packages, so a game that writes `geo.Vec3` in a function needs `geo` as well.
- `Scene` is plain data and knows no graphics card, so tests need no mocks. `sync.blood` alone hands it to the stage.
- The renderer knows only `stage`. It never sees `bloodbit` or `engine`.
- Almost no comments; `///` says what a thing is for. Short words. "Colour", not "color".
- bloodbit is under the MIT licence. Versions are exact. New work of others goes into `THIRD_PARTY.md` with its licence before it goes into the code.
- The numbers of the uniform block `Frame` are in two places: `packages/render/shaders/frame.glsl` and `Renderer.write_eye` with `push_lights`. Change both.

## A new version of Blood

All in one commit:

1. `blood toolchain install X.Y.Z`, then read `~/.blood/toolchains/vX.Y.Z/share/migrations/UPGRADE.md`.
2. Change the number in `workspace.blood`, `template/workspace.blood`, `tools/setup.sh` and `tools/bloodbit.ps1` (both also have the checksum of the installer), `README.md`, `docs/platforms.md` and `THIRD_PARTY.md`.
   `git grep -nF OLD_NUMBER` finds places that are left. Then `blood pkg update`.
3. **`sh tools/skill.sh`** brings [the skill](../.claude/skills/blood/SKILL.md) of this version, for the agents here and in each game. `tools/check.sh` fails when its version is not the one in `workspace.blood`.
4. Repair the code by `UPGRADE.md`, and give [changes.md](changes.md) a line under "Next".

## Four systems

A change must work on Linux and the web: test both here. The CI tests Windows and macOS after the push.

- A new C function needs a twin in `packages/web/page`, or the page says which one is missing. A changed struct in `packages/gpu/nri.blood`
  changes the same struct in `gpu.js`.
- Name a `Slot` for each texture of a shader (`Plain`, `Array`, `Compared`, `Exact` ...): Vulkan does not care, WebGPU does.
- WebGPU has 1 or 4 samples for a pixel, no bias for mip levels, and no way to wait for the card.
- In a browser there are no threads, no processes and no files to write. `std.os.target() is .Wasm` tells it.

## Ready for phones and consoles

Phone apps ([#61](https://github.com/anything-that-has-blood/bloodbit/issues/61)) are in progress. See [the emulator commands](platforms.md#phones). Consoles ([#60](https://github.com/anything-that-has-blood/bloodbit/issues/60)) come later. For each change of the engine:

- **Border**: C and calls to one system stay in `window`, `gpu`, `sampler` and `web`. A port replaces these and leaves all packages above as they are. [porting.md](porting.md) lists each call: a new one gets its line there, and `tools/bit api --check` looks for it. Files, time and threads go through the capabilities of Blood (`needs`).
- **Shaders**: each one is known when `tools/bit pack` runs, so that a finished game starts without a compiler.
- **Files**: a game reads through `app`, by a path from its own folder, and keeps things with `app.save`.
- **Input**: a gamepad alone can play all of it, menus too, and so can fingers. `app.action` gives both.
- **Sleep**: the system can stop the game, take its window away and wake it at any time. Keep what must stay with `app.save` when it happens, not at the end.
- **Limits**: a feature that needs much memory, many threads or a new card has a smaller form, chosen by asking the card or the system.
- **Pictures**: a new packed form has a way back to plain pixels, because most phones cannot read BC3. The renderer asks the card with `Device.reads` and packs the blocks again, see [assets.md](assets.md#pictures-on-a-phone).
- **Stores**: achievements, users and friends get one API for all stores ([#48](https://github.com/anything-that-has-blood/bloodbit/issues/48)).

When a feature cannot keep one of these, write it into the issue of the port.

## Packages

`bloodbit` is the one that games use. Below it: `geo` (places, vectors, turns, rays, colours), `ecs` (entities and rules, needs nothing else), `bump` (bodies, casts, walkers), `ways` (paths and crowds), `stage` (what is drawn, as plain data;
meshes and shapes), `render` (the renderer), `gpu` (Vulkan through NRI), `glsl` (the compiler of shaders), `window` (SDL), `sound` (mixer, Ogg Vorbis, WAV),
`web` (the page of a browser in place of the system), `assets` (models, clips and pictures in the form of the engine), `engine` (menus, text and pictures in the shape of Godot; `App.menu` is its short API), `host` (the main loop) and `hot` (new code in a running game).
`voxel` is optional, and no other package names it: worlds of voxels that break, see [`docs/voxel.md`](voxel.md). `examples/tarn` is a whole game of blocks with it.
`peers` is optional too: two or more computers in one game, which send only what the players press, see [`docs/peers.md`](peers.md) and `examples/puck`.
`realm` is optional too: a server that holds the state and sends each player only what they may see, see [`docs/realm.md`](realm.md) and `examples/cove`.
`lobby` is optional too: rooms with a code for both of these, and the window for them, see [`docs/lobby.md`](lobby.md). Its server is `servers/hall`.
`servers` has programs and packages that only a server needs, `gate`, `bridge`, `hub` and `till` (sales of phones, see [`docs/till.md`](till.md)). They stand outside `packages`, because each game takes all of `packages` into its workspace, and would then need their HTTP too.
`tally` is optional too: statistics after a yes of the player, settings from a server and experiments, see [`docs/tally.md`](tally.md) and `examples/orchard`. `ledger` has its text and its numbers without a window, for the command and for `servers/hub`.
`land` is optional too: large lands from a map of heights, see [`docs/land.md`](land.md).
`globe` is optional too: a whole planet in tiles, see [`docs/globe.md`](globe.md) and `examples/landfall`. It stands on `land` for degrees, and on `bump`.
`maps` is a tool that no game names: `tools/bit maps` makes the land of a true place from map data, see [`docs/maps.md`](maps.md).
`hunt` is optional too: guards who look for somebody by what witnesses saw, see [`docs/hunt.md`](hunt.md), `examples/thorp` and `examples/dragnet`. It stands on `folk`, `ways` and `roads`. `patrol` gives its guards the cars and people of `bustle`.
`trails` is optional too: ways through a large land, with tiles from files or other threads, see [`docs/trails.md`](trails.md) and `examples/pilgrim`.
`quarters` is optional too: a city that loads in parts, see [`docs/quarters.md`](quarters.md) and `examples/suburb`. `layout` gives its towns to it.
`vast` is optional too: a picture larger than the card, in tiles, see [`docs/vast.md`](vast.md) and `examples/atlas`. It reads its file with `App.bytes_at`.
`bustle` is optional too: the people of `folk`, the traffic of `roads` and the cars of `rides` as one town, see [`docs/bustle.md`](bustle.md) and `examples/crosstown`.
`flight` is optional too: aircraft that fly by the force of the air on each strip of their wings, see [`docs/flight.md`](flight.md). It stands on `bump`, and `rides` does not know it. [airmail](../examples/airmail/airmail.blood) uses it.
`matter` is optional too: cloth, soft bodies, water that flows, bodies that break and smoke, all of which meet the bodies of `bump`, see [`docs/matter.md`](matter.md).
`grit` is optional too: a land of cells from the side with falling ground, water of drops and things that float, on all threads, see [`docs/grit.md`](grit.md) and `examples/silt`.
`heavens` is optional too: the sun, the moon and the stars for a date and a place on the Earth, see [`docs/sky.md`](sky.md#sun-moon-and-stars) and `examples/aloft`.
`sandbox` is optional too, and a program of its own: assets and cases of a game alone in a room, see [`docs/sandbox.md`](sandbox.md). Its list comes from `packages/bit/shown.blood`.
`pixel` and `flat` are optional too: pictures of pixels and physics in two dimensions, see [`docs/pixel.md`](pixel.md). `retro` too, see [`docs/retro.md`](retro.md).
`mods` is optional too: folders of players that add content or replace it, and their code in Lua, see [`docs/mods.md`](mods.md). It stands on `packages/bloodbit/instead.blood`.
`reel` is optional too: it reads films (WebM with VP8 and Vorbis) and shows them, see [`docs/reel.md`](reel.md). `vp8` reads their pictures, in parts that fit between other work. It stands below `bloodbit`, because only a type that the engine names can be a job without a line in `Game.job`, as the ways of a crowd are. The page of a game without a film has nothing of it.
For assets: `bring` is `tools/bit add`, `look` paints its pictures, `authors` knows licences and credits, `secrets` makes the folder in which a program finds a key, and `bundle` packs files and reads `along.txt`, the [files that several games share](packages.md#files-that-several-games-share). For agents: `bit` is the command `tools/bit`, and `agent` is its part in the game. Both work in `dist/live/GAME` (`GAME.2` for a second caller at the same time): a copy of the sources, the
library, the input so far (`tape`), the last pictures and the `log`.
The copy differs from the sources, line for line in the same place: types say their fields, and each `impl` of the game only calls plain functions (`packages/bit/bodies.blood`). Blood 0.0.27 reads the whole checkout again (3 to 5 s) after a change inside of an `impl`, and only one function after a change in a plain one.

## The compiler of shaders

The package `glsl` turns the text of a shader into SPIR-V for Vulkan and into WGSL for browsers, in Blood and without another program. `gpu.Source.compile` calls it. It knows the part of GLSL 4.60 that the engine and its games use. A shader takes one or two milliseconds, and 12 to 18 in a program built with `--dev`.

- What it does not know (`double`, images that a shader writes, blocks between two stages ...) is a mistake too: "... is not in this compiler". `missing` tells it from a mistake of the writer.
- It writes the instructions of `glslang` 16.7.0 in the same order, so a card gets the same work: 590 shaders of the engine and the examples were compared in December 2026. **When you change it, keep that**, and look at the pictures. `glslang` is not in the setup any more, but a check beside it finds most faults: `glslang -V --target-env vulkan1.2`, then `spirv-val` and `spirv-dis` for both.
- The way of a text: `words` and `macros` (tokens, `#if`), `read` and `values` (declarations, statements and values as a tree with types), `fold` (what is known before), and then `spirv*` writes the module or `wgsl*` the text for browsers.
- `modf`, `frexp`, `ldexp` and the sums with a carry are GLSL themselves, in `extras.blood`. Only a shader that names one gets them.
- WGSL lacks parts of GLSL. What it can say in another way becomes a small function `engine_...` in the text or some steps before the line. What browsers do not have (ray queries, `atomic...`, a texture that one shader
  both compares and samples) is a mistake: "... does not exist in browsers". Keep such parts out with `#ifdef`, as the shaders of the engine do.
- A new function of GLSL is one line in `OFFERS` (`offers.blood`) with its instruction. `packages/gpu/numbers_tests.blood` then gets a line with the number that it must give: the test runs it on the card, and also with constants, so that `fold` gives the same.
- Mistakes have the form `ERROR: file:line: words`; `explained` in `render/texts.blood` shows them with the line of their writer. A mistake inside of a block does not hide the next ones, up to eight.
- `EDITION` in `glsl.blood` goes up when the same text gives other code. It is part of the names of the compiled files, so no cache keeps the old code.

## Readers of files

- glTF, GLB and VRM are read in Blood (`packages/bring/gltf.blood`, `scene.blood`; what meshoptimizer packed in `meshopt.blood`), OBJ (`wavefront.blood`), STL and PLY (`printed.blood`), PNG, JPEG, WebP, BMP, TGA, HDR, EXR, DDS and KTX2 pictures too (`picture.blood`, `radiance.blood`, `exr.blood` with its packings in `exr_blocks.blood` and `exr_waves.blood`, `dds.blood` and `ktx2.blood` with their blocks in `blocks.blood`, those of Basis in `basis.blood`), ZIP files (`archive.blood`), TTF and OTF fonts (`font.blood`), WAV, AIFF (`packages/sound/wave.blood`, `rare.blood`), FLAC (`flac.blood`) and MP3 (`mp3.blood`) become Ogg Vorbis in Blood too (`writer.blood`), Ogg Vorbis is only copied, and all other files of other tools, also glTF packed with Draco, are read by `bloodbit-read` (C++, `tools/reader`), a program of its own that comes with the first such file. A game has no reader but that of its own form.
  After a change in `tools/reader` run `sh tools/broken.sh`: 10,000 broken files for each format, about four minutes. A new source has no ready program until the workflow `reader` made it on `main`: wait for it, then push the lines that its last job tells into `tools/reader/ready.txt`. Until then a computer without cmake uses the last ready one, so a task that goes away here must have gone from Blood in the same commit, and a new one needs its line first.

## The renderer

- `packages/render/plan.blood` says what a frame does: each part names the pictures that it reads and paints. A part that nobody reads is left out.
- A new effect over the whole picture is one line in `Wish.plan`, one file in `shaders` (and its name in `FILES`), and its switch in `Wish`. The shader binds
  what the line reads, in that order. Its numbers go into `screen.glsl` and `Renderer.write_screen`. The rest (pictures, times, the web, finished games) follows.
- `app.scene.view = .Motion` (or `.Depth`, `.Normal`, `.Light`) shows what the renderer knows of each pixel.

## Run without a window

Each program can run hidden, for tests and for pictures. Run `. tools/env.sh` first.

| Variable | What it does |
| --- | --- |
| `BLOODBIT_PICTURE=out.png` | draws without a window, with turns of 1/60 s, and keeps frame 60 |
| `BLOODBIT_FRAMES=100` | stops after so many frames |
| `BLOODBIT_PORTRAIT=1` | begins with the size of a phone held upright: 390 x 844 |
| `BLOODBIT_LAID=1280` | lays the menus out as in a window that is 1280 wide, and draws them smaller in a smaller one: a preview looks like the game |
| `BLOODBIT_SPARING=1` | draws only the last frames and those that a hand wants: much faster without a graphics card |
| `BLOODBIT_HANDS=file` | plays the mouse, the keys and the gamepad of a file, see [`packages/host/script.blood`](../packages/host/script.blood) |
| `BLOODBIT_TAPE=file` | writes down the seed, the time and the input of each turn, also in a window, see `load` of `tools/bit` |
| `BLOODBIT_PROBLEMS=1` | F12 writes the folder of a [problem](problems.md) also without a window; `0` turns the key off |
| `BLOODBIT_SAVES=file` | keeps what `app.save` writes in this file; without a window nothing is kept otherwise |
| `BLOODBIT_SERVER=http://127.0.0.1:8124` | letters of the game (`app.send_letter`, the package [`tally`](tally.md)) go to this server; without it a hidden game sends none |
| `BLOODBIT_MESSAGES=1` | standard input and output are `app.messages` and `app.post`, see [`docs/messages.md`](messages.md) |
| `BLOODBIT_STATE=1000` | writes the number of the state each 1,000 turns, with even turns and with keys pressed by chance (use it with `BLOODBIT_FRAMES=10000`) |
| `BLOODBIT_WINDOW=1` | opens a window all the same |
| `BLOODBIT_BUNDLE=folder` | reads models, clips and sounds from the packed files in this folder, or from a server with `http://...`, see [packs.md](packs.md) |
| `BLOODBIT_STORE=1000` | so many megabytes of the packs of a server stay on the disk |
| `BLOODBIT_NET=slow` | plays a network that is `slow`, `broken` or `gone`, as the step `net` of `tools/bit` |
| `BLOODBIT_SOUND=out.wav` | writes what the player hears, and in `out.wav.txt` a line for each sound that begins |
| `BLOODBIT_MEASURE=1` | writes the frames a second, the draws, the triangles and the memory of the card, the slowest frame of each second with its parts, and at the end the mean time of the card for each part of a frame (use it with `BLOODBIT_FRAMES=1500`) |
| `BLOODBIT_METER=1` | shows the frames a second in a corner of a window, and `debug` there (or F3) opens the times of the last 5 seconds, the draws and the triangles. All examples have it, by `tools/run.sh` and on their web pages; `0` leaves it out, also behind the address of a page: `?BLOODBIT_METER=0` |
| `BLOODBIT_SAMPLES=1` | so many samples for each pixel, whatever the game asks for; `1` is without smooth edges, to see whether a fault of a card comes from the samples |
| `BLOODBIT_WORDS="--seed=4 --fast"` | the words for `app.words()`, in place of those behind the program; on a page `?BLOODBIT_WORDS=--seed=4` |
| `BLOODBIT_CALLER=ada` | for `tools/bit`: the name of who calls. Each name has a hidden game of its own |
| `BLOODBIT_CHECKED=1` | lets the graphics library look for mistakes, and for what is still on the card at the end |

## Traps

- A test that opens a device ends it: `ends_clean(mut renderer)` in `render`, `Device.end` elsewhere. Without that the program can end while a thread of the driver still makes a shader, and crash by chance.
- Depth is reversed: near is 1 and far is 0. `gl_Position.y` turns round at the end of the vertex shader.
- All colours are those of the screen, also in `stage.Lamp`, `Standard` and `stage.Corner`. Only `Mesh.numbers` and the shaders have them as light.
- The corners of a mesh have three forms (`packages/stage/form.blood`). `Mesh.push`, the readers beside it, and `records` in `packages/render/renderer.blood` must agree.
- `std.Unsafe` cannot be in a bundle, so each `main` names it beside `bloodbit.Machine`.
- Only a trait function or a plain function can run on other threads: no closure from a parameter and no stored function. Pass columns to systems, not the part: Clang makes vector code only then.
- Trait functions cannot have `needs`. What a game wants from the machine goes into a list in `App`, and the loop does it.
- `fma` of `std.simd` is a call for each lane in a browser. Write `mul` and `add`. And `f(if a { me.one } else { me.other })` copies the whole `Vec`: write two calls.
- `std.f32.min` and `max` are slow in the innermost loops, because they have rules for NaN. There write `if a < b { a } else { b }`.
