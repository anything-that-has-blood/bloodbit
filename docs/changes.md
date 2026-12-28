# Changes

What is new in each version, the newest first. `bloodbit/tools/bit update` in a game brings its engine to the newest version, shows the part of this page between the two versions,
and names each changed name that the code of the game has.

**For the work on the engine**: a new thing that a game can use gets a line under "Next". A public name that goes away or gets another meaning gets a line under "Changed names" there, with the old
name first: ``- `Scene.old_name(...)` is `Scene.new_name(...)` now``. `sh tools/version.sh names` finds names that are gone and stand nowhere here.

Before version 1.0 the second number grows when a changed name can break a game, and the third one when no game must change.

## Next
- `app.sounds.steps(.Grass)`, `.Stone` and `.Wood` are steps of a person without a file, a key or a licence, and `tarn` and the recipe `adventure` use them. `tools/bit search` lists the figures of KayKit and Khronos with their clips, also without a key, and `tools/bit add kaykit:Knight` brings one.
- `trial.look(across, down)` looks round with the mouse, also with one that `app.catch_mouse` holds. `trial.save_tape("dist/won.tape")` writes what a test played, and `tools/bit GAME load dist/won.tape look` shows it; `trial.tape()` is the text.
- `tools/bit GAME bots` no longer paints the pictures of `pixel`, so `cave` plays about 30 times as many turns in a second. A game whose rules ask `Screen.seen` calls `screen.asks()` in `start`. `app.unseen` tells a game with a renderer of its own that a bot plays, and `same` also compares the game with and without its pictures.
- Two agents in one folder no longer share one hidden game of `tools/bit GAME`: the second one gets a game of its own and hears whose game is open. `BLOODBIT_CALLER=NAME` tells agents of one session apart, see [the loop](games.md#the-loop).
- `tools/bit GAME` says when it plays the history of the game again and how long that takes, and `again` as the first step prevents it. The steps of a call that somebody ended are dropped; before, they went on and the next call waited behind them.
- On Linux with a new graphics card of Intel (Mesa, seen on Panther Lake with 26.3), blending lost what was there before: black and white spots and hard edges of words. Pack your game again to get the repair. A light that is no number also stays in its own pixel now and no longer spreads through the rim and the next pictures.
- On Wayland, a game goes on while nobody sees its window, for example on another workspace. Before, it could stop answering until somebody killed it. A graphics card that is late no longer holds the window either: the game answers and can end. Pack your game again to get the repair.
- A game with `app.pause_menu()` also pauses when a caught mouse gets away: Escape in a browser, which gives a page no key then, or a look at another window. "Go on" catches the mouse again.
- **`bloodbit.pile`** shows stamps that stay where they are, as many as there is memory for. Stamps that come, go or change their order can tell their way (`went`), so the way `.Gathered` (the setting "Middle") leaves no ghosts of them. In **siege** all dead, parts, blood, shells and scrap stay until the life ends.
- **siege** has a mark and sounds for a hit, claws and a heartbeat for a bite, WASTED after a fall, music from code, and a saved game that goes on after a start and can be reset. Only a hit in the head takes the head, and some zombies drop scrap that the player picks up. Grenades leave smoke and go off at the first thing that they touch. A police line shows where the player stops. The horde comes from one end of the street only, and scrap also pays for rows of sandbags that it must walk round, barbed wire, a guard tower that it can pull down, and guns that aim by themselves. Later waves are faster, bite harder and also come from the left and the right. A life starts five waves before the best one, and an empty street calls the next wave at once.
- `Scene.words` has `pixels`: how high a line is in its picture. The usual 64 is right for names over heads, and 400 keeps a title sharp.
- How to make [a film of a game](film.md) with sharp frames, and [songs and effects from code](foley.md#songs-and-effects-from-code).
- Models from code: the package `build` has `bevelled` (cut or round edges, with a colour of their own), `uneven`, `softened`, `coloured`, `Solid.widths` for horns and tails, and `Clay`: balls, limbs, blocks and rings that melt into one skin. See [building.md](building.md#worn-edges) and [whittle](../examples/whittle/whittle.blood).
- **[The skill of Blood](../.claude/skills/blood/SKILL.md)** comes with the engine, in the version that the engine uses: how to write the language, its errors and its traps, for agents. Add its line from `template/AGENTS.md` to the `AGENTS.md` of your game.
- **[siege](../examples/siege/siege.blood)**, a first-person shooter against a million zombies: it shows what all threads, `scene.repaint` and shaders do together, under ray traced light from a late sun.
- A game with cases in the sandbox goes on between two calls of `tools/bit`. Before, each call played its whole tape again, because the sandbox writes `judged.txt`.
- `tools/bit credits` names a pack once, also when many of its models are in the game.
- The end of a level also takes away what `app.lay` showed in it. Before, the copies stayed in the picture of the next level.
- A type of a game with its own `impl std.Show` keeps its words in `tools/bit`, which no longer adds a second one. Use it where a type holds a hundred thousand numbers, so that the tools stay fast.
- `tools/new.sh` gives a new game the newest commit of `main` and its version of Blood, not the last release. `BLOODBIT_VERSION=0.1.0 sh tools/new.sh ../my-game` takes a release.
- **[climb](../examples/climb/climb.blood)**, a platform game in 3D: lifts, a crate to push, a bridge that breaks, rolling balls and flags where you come back. Its test climbs to the roof with the keys of a player.
- Trace a spotlight through moving glass or waves and gather its light on a floor and in fog. See [focuslight](../examples/focuslight/focuslight.blood).
- Return light lost between rough facets and check white metal and paint in a white furnace. See [furnace](../examples/furnace/furnace.blood).
- Compare a lens scattering profile with bloom at different exposures and spreads. See [glare](../examples/glare/glare.blood).
- Windows developers can opt into DLSS with `tools\bloodbit.ps1 dlss accept`. The build and game package include only the super resolution runtime. See [drawing](drawing.md#fewer-pixels).
- Trace a cut through a block, a union of balls and a rounded intersection beside a triangle mesh. See [bore](../examples/bore/bore.blood).
- Change a round ceiling light at fixed power and move a block through its penumbra. See [panel](../examples/panel/panel.blood).
- Trace absorption and single scattering through slats in a dusty room. See [dust](../examples/dust/dust.blood).
- Grow a windblown coat on a moving mesh and thin it at a distance. See [plush](../examples/plush/plush.blood).
- Compare GTAO and hemisphere SSAO on a pile of blocks. See [corners](../examples/corners/corners.blood).
- Slats cast shadows in local fog lit by sunlight and spotlights. See [shafts](../examples/shafts/shafts.blood).
- A moving spotlight can bounce once from a coloured wall. See [flashlight](../examples/flashlight/flashlight.blood).

- **Blood 0.0.25** builds the engine and its games: set `toolchain: "0.0.25"` in `workspace.blood` and run `blood pkg update`. A generic function of yours that calls `ecs.World.step` or `play_crowd` needs `std.Storable` on its part. `tools/bit` now builds its loader again when the version of Blood changes; before, a game ended with "undefined symbol".
- **F12 while you play** writes the folder `problems/GAME-DATE-TIME` for an agent: a replay, the last 10 seconds as pictures, the times of the frames and your words. `tools/bit GAME load problems/NAME` stands at that moment and says whether the scene is the same. `app.report_problem()` does it from a button, `Window.problems` keeps it in a finished game, and the game itself does not hear F12 any more unless `BLOODBIT_PROBLEMS=0`. See [problems.md](problems.md).
- Tapes know when the window changed its size. The replay of a report had the old size before.
- [The sandbox](sandbox.md): `tools/bit sandbox open` shows each model, clip, sprite, sound, material and sky of a game alone, key by key and frame by frame. A game puts its mechanics there as cases with knobs, in `cases.blood`. A person says "Good" or "Change it", and `tools/bit judged` tells an agent with the exact address.
- `tools/bit assets` lists what goes into a game: size, licence, who uses it, missing files, `unused` and `unknown`. `tools/bit describe`, and `--about`, `--made` and `--frames` of `tools/bit add`, write what an asset is and how it came to life.
- `scene.keys(node, clip)` gives the times of the keys of a clip, `scene.bones(node)` its bones, `app.copy_words(words)` puts words on the clipboard, `menu.gap(control, points)` sets the room between the parts of a row or a column.
- A picture that `app.texture` reads during the game no longer shows an older one whose place it took.
- In `tools/bit GAME "PART WORDS"` the whole line belongs to the package, also words that are steps.
- `app.hints(true, way: "Move", names: false)` takes the names of the keys away during a fight, and a phone keeps its stick and buttons. `app.hints(false)` takes both.
- A finger can press the buttons that a game adds to its page in `web/head.html`. Only a mouse could before.
- [Where the art comes from](art.md) is a new part of the documents: own art, found art, generated art and art from code, for pictures, models and sounds. The developer decides, and agents ask first.
- The package `pen` draws flat people and animals from outlines in the code, with all frames of their movements. See [pen.md](pen.md) and [pasture](../examples/pasture/pasture.blood).
- `tools/models/models.sh` also makes a 3D model from a picture, see [meshes.md](meshes.md). `tools/models/build.py` helps to build one in Blender after a picture, see [blender.md](blender.md). [hoard](../examples/hoard/hoard.blood) has the same chest in three ways.
- `rig` in `tools/models/models.sh` gives a mesh bones, with fingers, and `tools/models/walked.py` cuts one round of a walk out of motion capture, see [rigging.md](rigging.md). [limber](../examples/limber/limber.blood) shows five ways side by side.
- `scene.prowl(fox, space)` lets an animal or a creature on two, four, six and more legs walk, trot and gallop without a clip; its feet stay where they stand. `scene.trod(fox)` says when one comes down. `tools/models/straight.py` turns a generated mesh to the front, and [rigging.md](rigging.md) begins with what we recommend.
- **Movement from words**: `tools/bit add bow.poses --onto hero` makes a clip from a few poses, such as `0.8 spine forward 28, hand.r at 0.02 0.6 0.09`, for persons and animals, and shows them from the front and the side. See [poses.md](poses.md).
- **A person moves as a sentence says**: `say | sit | once | 5 | A tired person slowly sits down on the ground.` in `tools/models/models.sh` makes a clip on your own card in about 15 seconds, without an account, see [rigging.md](rigging.md#a-movement-from-a-sentence) and [mime](../examples/mime/mime.blood). `tools/models/walked.py --once` keeps a whole take.
- **An animal sits, lies or eats as a sentence says**: `say | Lie | animal | 3 | a cat lies on the ground` makes poses in words that fit each animal with `--rig animal`, see [rigging.md](rigging.md#an-animal-from-a-sentence). `scene.prowl(fox, space, share: 0.4)` changes softly between the walk and a clip.
- **Hands and feet at fixed places** in a movement from a sentence: `[2 hand.r at 0.05 0.85 0.35]`, and `[0 as sit, end as stand]` begins and ends with the pose of another line. [mime](../examples/mime/mime.blood) presses a button.
- **Poses change a clip while it moves**: `clip fist with punch` closes the fists of another clip. `hind_foot.l by 0 0.3 0.2` moves an end away from its place in parts of its own leg. See [poses.md](poses.md#over-another-clip).
- `figure` in `tools/models/models.sh` ends a list: mesh, bones and clips become one `.model`, see [all in one list](rigging.md#all-in-one-list).
- `scene.drape(..., ground: .Some(0.0))` lets a coat lie on the ground when somebody sits, see [keeper](../examples/keeper/keeper.blood).
- `rig` with `learned` names the legs of a spider or a crab and gives each one an end to stand on, and `scene.prowl` takes shorter steps with more than four legs. `straight.py` turns the corners of a mesh, not only its node.
- `scene.plant` also holds a foot that stands: it does not slide while one clip changes to another or when the figure stops; it takes a small step instead. `scene.play` fades softly at both ends. `tools/bit GAME check motion` finds feet that slide and limbs that jump.
- `scene.drape` lets the rows of a coat, a skirt or a robe swing together as one cloth, and `around` keeps it (and what `scene.sway` swings) outside of whole limbs: `around: [("upper_leg.l", "lower_leg.l", 0.12)]`. `tools/models` puts a hand and a head of their own on a figure and gives a coat its bones, see [rigging.md](rigging.md) and [keeper](../examples/keeper/keeper.blood).
- Repaired: `tools/bit add walk.glb --onto hero` let a figure walk above the ground with crossed legs when the skeleton of the recording rests with its legs apart, as most recordings do. Add such clips again.
- `tools/bit add walk.glb --onto hero` gives calm hands when the clip has no fingers: they bend a little, and the palms of hanging arms look to the body. Before, they stayed stretched out as in the mesh.
- `tools/bit add walk.glb --onto hero` also takes a `.glb` that has only a clip and no mesh.
- `tools/bit add` reads the pictures of GLB files that have empty bytes behind them. It called them broken before, and the model became dark.
- `Board.frames` cuts a sheet of the package `drawn` into its pictures.
- The package `sprites` and `tools/models/models.sh` make the pictures, animations, letters, sounds and songs of a 2D game from words, with free models on your own graphics card, in as many sizes as you want. See [sprites.md](sprites.md) and [ruckus](../examples/ruckus/ruckus.blood).
- [ruckus](../examples/ruckus/ruckus.blood) is a fight for two to four on one computer, against the computer, or over a network with a link that one player sends to the other. Its page connects two browsers without a server of its own.
- An example can keep its files in folders of any name beside its code. Only `shared` came with a finished game before.
- The package `wreck` lets any model fall down and burn: walls end at a plane that sinks, towers fall over, fire goes to the neighbours, and rubble stays. See [wreck.md](wreck.md) and [ember](../examples/ember/ember.blood).
- `scene.indirect` sets how many metres light can bounce from visible walls on Vulkan and WebGPU. [Bleed](../examples/bleed/bleed.blood) shows the floor taking their colour.
- `scene.hybrid` adds soft sun shadows and rough reflections to raster materials on Vulkan cards with ray queries. [Hybrid](../examples/hybrid/hybrid.blood) also shows the fallback on the web.
- `scene.diffuse_rays` lets light bounce from hidden walls on Vulkan cards with ray queries. [Bounce](../examples/bounce/bounce.blood) shows how ReSTIR GI shares rays across frames and neighbouring pixels.
- `scene.irradiance_cache` keeps later bounces of light in a sparse grid on Vulkan cards with ray queries. [Room](../examples/room/room.blood) compares two budgets with one bounce and path tracing.
- The optional `lightmap` package bakes diffuse bounces into a model for Vulkan and WebGPU. [Atrium](../examples/atrium/atrium.blood) keeps the sunlight and the shadow of a moving ball live.
- `scene.probes` blends up to four local reflections on glossy surfaces on Vulkan and WebGPU. Walk through the doorway in [Gallery](../examples/gallery/gallery.blood).
- A shader that a game makes after its start works on the desktop, and a page does not have it. `tools/bit GAME` tells it at once and with `check shaders`, `app.scene.shader_later(text)` names it in `start`, and a page without it leaves the thing out and goes on. It stopped before.
- `tools/bit browser mayor click 98 435 wait 3 look as hit` plays a page with the steps of `tools/bit GAME`, also with a gamepad and at the size of a phone.
- Shaders take arrays of numbers: `uniform vec4 places[8];`, given flat with `scene.give(material, "places", numbers)`. `ivec4` and `mat4` work too, and other types say what to do.
- `scene.give_node(node, numbers)` gives four numbers to one node, and its shader reads them in `vertex()` as `INSTANCE_CUSTOM`.
- `Scene.text_of`, `Scene.shader_of`, `Scene.set_shader`, `Scene.texts_of` and `Scene.give_like` read the look of a material and make another one from it.
- `Particles.upright` shows pictures with their top up, for flames. The others begin with a turn by chance, as before.
- `Scene.stretch_to` on a node with particles does not bend their ways any more.
- [mayor](../examples/mayor/mayor.blood) is a city builder with a day and a night, made from free models: a rich city by a river, seen without perspective, with a radio for the day and one for the night. A meteor, an earthquake, a tornado and a fire break it: walls fall floor by floor, towers fall over, and the land gets pits and cracks.
- `Scene.shake` moves a flat camera by a part of what it sees. It turned it before, and far above a city the picture jumped by a hundred metres.
- `Survey { flat: true, step: 1.26, sides: 4 }` looks down as the city games of old: no depth, a step of the wheel at once, and Q and E to the next side.
- `app.debug("Enemies", "12")` adds a line of the game to the panel behind F3.
- A flat camera shows the fine triangles of near things. It took the simplest shapes before when it stood far away, and houses lost their roofs and walls.
- `tools/bit add` writes the errors of simpler shapes in the units of the mesh. For models with scaled nodes the scale counted two times, so they became simple too early or too late. Bring such a model again.
- The shadows of the sun reach the edge of the picture of a flat camera that looks down. They ended at `Light.reach` before, on a line that moved over the ground with the camera.
- A shader that reads `MODEL_MATRIX` in `fragment()` or `light()` gets a message now. It read a random number before.
- `Scene.material_of(node)` and `Scene.numbers_of(material, "colour")` tell what a shape of a model looks like, so that a shader of the game can take its place.
- [Forgotten Temple](../examples/temple/temple.blood) is a whole game now: a mech in scanned ruins, more and more aliens, a small map with arrows to those behind you, gems, levels, new weapons to choose, three cameras, and a launcher that can aim and fire by itself.
- `Fog.beams` shows the light of the sun in the fog, with the shadows of leaves and walls in it.
- `app.option("rain", "Rain")` adds a check box of the game to the settings, keeps what the player chose, `app.chosen("rain")` asks for it, and `app.choose("rain", false)` switches it from the game.
- `app.show_frames(true)` shows the frames a second and the panel with the times in each start of a game, without `BLOODBIT_METER=1`.
- The frames a second of `BLOODBIT_METER=1` are there again in games with model files.
- `app.point_to(enemy, hero)` shows an arrow to a thing that the camera does not see.
- `tools/bit GAME check` names clips that carry the body away from its node, for which `scene.play` needs `travels: true`.
- `Particles.near` makes fire and smoke clear near the camera.
- `Scene.fall(..., blast: place, hard: 6.0)` throws each limb away from an explosion on its own.
- `Scene.fall` works for a skeleton whose bones do not hang on each other, as in many files from Rigify.
- The pictures of a `Particles.picture` with `across` and `down` go over softly into each other.
- `tools/bit GAME store` makes the pictures that the App Store and Google Play ask for, and [shipping.md](shipping.md#privacy-and-age) has the answers about privacy and age.
- Phones stay cooler: at most 60 frames in a second there, fewer pixels when the phone is hot, and 15 frames for a picture that stands still.
- Packed pictures stay small on a phone without BC3: they become ASTC while the game loads.
- `app.tilts()` and `app.input.tilt()` steer with the tilt of a phone, and `app.input.swung` aims with its turns ([marble](../examples/marble/marble.blood)).
- A subtitle on a narrow phone stands above the stick.

## 0.1.0

The first version with a number. It has all that [the roadmap](roadmap.md#have) lists under "Have".

- Setup compiles no C library any more on Linux (x86-64), Windows (x86-64) and macOS (Apple silicon): it gets NRI and SDL ready made, and `tools/bit` too.
- `tools/new.sh` gives a game the newest version, and `tools/bit update` brings an older game to it.
