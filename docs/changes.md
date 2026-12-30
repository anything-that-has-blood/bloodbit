# Changes

What is new in each version, the newest first. `bloodbit/tools/bit update` in a game brings its engine to the newest version, shows the part of this page between the two versions,
and names each changed name that the code of the game has.

**For the work on the engine**: a new thing that a game can use gets a line under "Next". A public name that goes away or gets another meaning gets a line under "Changed names" there, with the old
name first: ``- `Scene.old_name(...)` is `Scene.new_name(...)` now``. `sh tools/version.sh names` finds names that are gone and stand nowhere here.

Before version 1.0 the second number grows when a changed name can break a game, and the third one when no game must change.

## Next

- **The moves of `feats` for a fight with rules of its own**: `feats.answering`, `feats.within`, `Move.strikes` and `feats.moves_faults`. The two fighters of `steel` stand in a file of moves now, where a new value needs no compiler ([feats.md](feats.md#the-moves)).
- **One list of events for all fights**: `feats.Deed` has `Clash`, `Blow`, `Sever`, `Bash`, `Scrape`, `Thump` and `Step` too, for rules of your own ([feats.md](feats.md)). A `match` over all deeds needs an arm for them, or `_ =>`.
- **One sweep for all blades**: `feats.swung` takes a blade along the arc of an arm through the bodies of a space ([feats.md](feats.md#nothing-is-missed)).
- **Soft 2D light on four threads**: `screen.radiance_beside` in `turn` and `screen.light_back` in `worked` ([pixel.md](pixel.md)).
- **`app.back` gives a value of another thread back without a copy.** Before, each large job cost some milliseconds more in the turn that took it.
- **Several games share one copy of a file**: a line in `along.txt` beside the code, such as `examples/tram/people.model`, brings it into the page, the packed game, the app and the packs under the path that the code says, with its licence in the credits. A game of its own says `packages/...` and `examples/...` for the files of the engine ([packages.md](packages.md#files-that-several-games-share)).
- **The page of the cases**: `tools/bit web GAME.cases` makes it ([sandbox.md](sandbox.md#cases-a-mechanic-alone)).
- **One limp arm while the legs walk**: `scene.fall(hero, mut space, part: "upperarm.l")` lets only this limb and what it carries hang and swing, `scene.tow` takes it along, and `scene.soften` gives it back to the clip ([balance.md](balance.md#one-limp-arm)).
- **Stained glass in soft 2D light**: `screen.haze(pane, 0.9, 0xff4030)` colours the light that passes ([pixel.md](pixel.md)).
- **Water that flows**: `matter.Water` runs down over the bodies of a level, fills basins, goes over their edges, floats boxes, bowls and cushions and takes them along. Gates and dams can open ([matter.md](matter.md#water-that-flows), [dyeworks](../examples/dyeworks/dyeworks.blood)).
- **Things that break anywhere**: `matter.shatter` cuts a box, a stone or a jar into pieces round the place where it was hit, with the weight kept ([matter.md](matter.md#things-that-break-anywhere)).
- **Smoke that goes round things**: `matter.Smoke` spreads under a ceiling and goes with `scene.wind` ([matter.md](matter.md#smoke-that-goes-round-things)).
- **Cloth and soft bodies**: the new package `matter` has flags, curtains, sails and rugs that feel `scene.wind`, hang from points and bodies, lie over bodies and tear, and cushions, tyres and jelly that a player pushes, stacks and drops. The same numbers come on each number of threads and after a save ([matter.md](matter.md)).
- **Shadows of lamps in sharp 2D**: `board.shade`, `shade_disc` and `shade_line` of `drawn` stop the light of `board.lamp` ([drawn.md](drawn.md#light)).
- **Figures from DragonBones**: `board.dragon(mut app, "bat")` reads its JSON with meshes, curves and pictures that change ([drawn.md](drawn.md#figures-from-dragonbones)).
- **Drawn limbs that bend**: `bend = ["cape-middle", "cape-end"]` in the file of a figure lets one picture follow several joints, as the cape in `stroll` does ([drawn.md](drawn.md#figures-made-of-limbs)).
- **A round world**: the new package `globe` shows a planet from space to the ground in tiles from your rules, with latitude and longitude for the true shape of the Earth, seas, lakes and bodies ([globe.md](globe.md), example `landfall`). `kind = "Globe"` in `place.toml` lets `tools/bit maps` put a true place on it, from the disk or from a server.
- **The air from far out in space**: above 100 km the haze over the ground of a planet has no rings any more, and `Heavens.show` takes `up` for the eye on a round world.
- **A land of voxels without an end**: `voxel.World.follow` keeps the player in the middle of the grid, and `World.first` says which part of the land that is ([voxel.md](voxel.md#a-land-that-is-made-while-the-player-walks)).
- **Voxels that break under their load**: with `Paint.strong` a beam reaches out only so far, and a bridge falls after its post is shot ([voxel.md](voxel.md#what-breaks-under-its-load)).
- **Light that walls stop**: after `voxel.World.light_up()`, caves are dark, and voxels with `Paint.lamp` shine in their colour round corners and not through rock. `World.bright` tells the rules how bright a place is. `COLOR.rgb` in a look of your own for voxels is the light of lamps now and no longer white ([voxel.md](voxel.md#light-that-walls-stop)).
- **Free convex shapes**: `space.hull(points)` is a stone, a wedge or a barrel that falls, rolls and stacks, alone or as a part of a `group`, and `scene.stone(node, mut space, 40.0)` makes one from a model. `space.volume`, `space.flats` and `space.corners` tell its form. The numbers of games without a hull stay the same ([bump.md](bump.md#free-convex-shapes)).
- **Models as voxels**: `voxel.Grid.of_model(bytes, metres)` turns a whole model with its pictures, bones, glass and glow into one grid, and `Grid.of_mesh` takes a picture ([voxel.md](voxel.md#files-of-magicavoxel-and-meshes)).
- **Aircraft that fly by the forces on each part**: the new package `flight` cuts wings, tails and propellers into strips, so lift, stall, spin and the pull of the propeller come from the form of the aircraft. Four kinds are ready, a trainer, a glider, a jet and one on floats, each in a text file with the numbers of its book, and `tools/bit GAME flight fly trainer` flies a test beside them. Helps for the player have a switch each, `flight.Sight` builds the picture and the sound from the same numbers, and **[airmail](../examples/airmail/airmail.blood)** brings letters to five islands ([flight.md](flight.md)).
- **A throttle begins where the game puts it**: `app.put_lever("throttle", 0.6)` ([devices.md](devices.md)).
- **A body gets another weight while it moves**: `space.set_weight(body, heavy, middle, swings)`, for fuel that burns and a load that falls off ([bump.md](bump.md)).
- **Walls of voxels without dots of light**: where a large face met small ones, single pixels showed what is behind the wall. A look of your own needs the lines of `voxel.TIGHT` at the end of `vertex()` ([voxel.md](voxel.md)).
- **Glass, water and pictures on voxels**: `voxel.Paint` has `clear`, `soft` (one walks through it), another colour for `top` and `bottom`, and a `picture` for each side, with `World.pictures`. Glass in files of MagicaVoxel is clear now ([voxel.md](voxel.md#pictures-tops-glass-and-water)).
- **Shapes smaller than a voxel**: steps, slabs, fences that join, panes and doors, or any form of 8 x 8 x 8 parts, with `voxel.Paint { form: voxel.Form.steps() }`. Walkers climb them, lines go past them ([voxel.md](voxel.md#shapes-smaller-than-a-voxel)).
- **No hint is cut in a low window**: when the lines of `app.hints` do not fit into its height, for example with very large letters, they take turns of 8 seconds. The way to move and the pause always stay. No game must change.
- **The land of a true place**: `tools/bit maps new GAME LATITUDE LONGITUDE` and `tools/bit maps GAME` make a land from map data, 20 x 20 km in some seconds. Lakes and runways become level, holes and seams go away, and the answer is a list of repairs and a picture from above.
  With `lines = ["overture"]` it has roads, rails, rivers and houses too, with bridges, tunnels and room in the ground. **[engadin](../examples/engadin/engadin.blood)** is a walk through 20 x 20 km of the true Alps.
  With `pictures = ["sentinel"]` it has a picture from above without clouds, and the colours of its woods, meadows and rocks. `tools/bit maps GAME town X Z METRES FILE.toml` gives true houses and streets to the rules of `layout`.
  `land.Terrain` and `land.Chart` read it in a game, `roads.read_drawn` and `Net.add_drawn` make a net of any drawn places and ways, `land.Frame` knows latitude and longitude. The page says what each source wants from a game that uses it ([maps.md](maps.md)).
  `land.Terrain` and `land.Chart` read it in a game, `land.Frame` knows latitude and longitude. The page says what each source wants from a game that uses it ([maps.md](maps.md)).
- **Light from walls outside the picture on every card**: `scene.diffuse_rays` and `scene.irradiance_cache` work in a browser, on macOS and on cards without ray queries now, with probes in the world that stop at thin walls. It takes 6.5 MiB of the card and what the rays read. No game must change; one that wants the old light there sets both off ([api.md](api.md)).
- **A changed line in `fn turn` is as fast as one anywhere else**: `tools/bit` shows it after 2 to 3 s, before it were 7 to 18 on a busy computer. The same holds for `start` and each other function in an `impl` of the game. No game must change.
- **Who asks for memory, and a log with a filter**: `tools/bit GAME profile allocations` names the functions with their pieces and bytes in a frame, on Linux. `tools/bit GAME log hit -wall` shows what `dbg` in the game wrote, with the time of each line ([games.md](games.md#the-loop)).
- **Several values of a constant at once**: `tools/bit GAME hold Right 1 values PUSH 10 22 40` plays the same input with each value and shows a table and one sheet, without a change of the code ([games.md](games.md#the-loop)).
- **More views of a frame**: `tools/bit GAME layers overdraw` counts the surfaces in each pixel, `layers wires` shows the triangles and which are too fine, `layers bloom` what one pass of the renderer paints ([games.md](games.md#the-loop)). `tools/bit GAME checked look` plays with the validation of Vulkan and names the pass and the node of each mistake.
- **`fork` late in a session is as fast as at its start** on Linux: ways without a picture play in copies of the process ([judge.md](judge.md#time-back-to-the-cause-several-ways-old-tapes)).
- **Bots go on from what nobody saw**: one half of `tools/bit GAME bots 1000` begins where another session came to a new place, level or button, also in a game without a goal ([api.md](api.md#tests-of-the-rules)).
- **A file that the finished game will not have**: `tools/bit web`, `pack` and `check` name each path in the code outside of `assets` and the folder of the example, also in the packages that the game takes ([games.md](games.md)).
- **Materials, light, sky, fog and bloom as text**: `Standard`, `Light`, `Sky` and the other structs of the look can stand in a content file, so that a new value needs no compiler ([content.md](content.md#the-look-of-a-game-as-text)).
- **Players send what went wrong, not only crashes**: with `Window { problems: true, reports: "https://..." }` the question after F12 has the button "Send", also on a page, and on a phone with `app.report_problem()` ([problems.md](problems.md#players-send-it-to-you)). A tape goes on when the game starts again from its pause menu.
- **How hard a game is**: `tools/bit GAME bots players 16` lets a clumsy, a normal and a good player play it and says how many of each win and how fast ([api.md](api.md#tests-of-the-rules)).
- **Limits for times in the checks**: `tools/bit GAME limits change 20000 start 3000 frame 2 memory 900` watches how long an agent waits for a changed line and for the start, what a frame costs, and the memory, and a busy computer does not make it fail ([games.md](games.md#the-loop)).
- **A town goes on after a save exactly as without it**: the traffic of `roads` keeps its jams and the ways of its cars, and `folk` keeps who walks where, who talks and who thinks next ([saving.md](saving.md#the-rules-alone)).
- **Police for a living town**: the new package `patrol` does what a search of `hunt` wants with the cars and people of `bustle`: cars that drive through the traffic, shut a road of any width and ram who flees, and officers on foot who keep to the pavements ([hunt.md](hunt.md)). `hunt.lose(who)` takes a guard out of a search, and the post sends another one, so a wrecked car of the police is replaced. `bustle.Cast.groups` gives a group of people a look of its own, such as a uniform.
- **Quays, avenues of trees and parks from rules**: a `row` of `layout` puts lamps, trees and benches in a line on the pavements (`line`, `every`, `off`) and houses at one side of a street (`side`), and `[green.NAME]` is a park without streets of its own ([layout.md](layout.md#the-rules)).
- **An agent gives the fields of a game other values**: `tools/bit GAME set speed 3 wait 1 look` and `values speed 1 3 9` need no new code, and `click` finds a field for words by its hint ([games.md](games.md#the-loop)).
- **The same picture on a busy computer**: a hidden game waits for the simpler shapes and the clusters of all meshes before it paints. When other threads finished them late, `look` and `BLOODBIT_PICTURE` showed coarser ones, as in `rocks`.
- **A window that changes its size takes no memory of the card for good**: shaders for what hides, layouts and the work of a second camera go back when nobody uses them any more, and a finished game frees all that it has on the card.
- **A picture with a shape of its own**: `app.shape_picture(16.0 / 9.0)` keeps the picture 16:9 in a window or on a screen of any shape, with black bars at the sides or above and below. The menus and the mouse count in the picture. 0 fills the window again.
  The settings of each game with `app.pause_menu()` have "Screen ratio" now, so that the player chooses one: automatic, 16:9, 16:10, 21:9, 32:9 or 4:3. Words in another language: `ratio` and `automatic` in `[de.settings]`.
- **New ways for a crowd in one line**: `bloodbit.Ways` looks for them on another thread and has them after the same number of turns on each computer, so the same input gives the same game. A game needs no job of its own for it ([jobs.md](jobs.md#new-ways-for-a-crowd)).
- **Bodies of a game with entities on all threads**: `fn bodies(mut me, mut world, mut app, step)` of `bloodbit.Crowd` comes before the step of the world ([ecs.md](ecs.md#in-a-game)). `tools/bit state` counts the entities now, and a game adds what it wants with `fn state_beside(me: Self) -> u64`.
- **A city of fine meshes**: up to 1,024 copies of meshes with more than 100,000 triangles are cut into clusters in one picture, before it were 64, and 16 of one mesh. When there are more, those that need the most triangles come first and the others take simpler shapes, so nothing goes missing ([drawing.md](drawing.md#now-meshes-with-millions-of-triangles)).
- **A program with a main loop of its own becomes a web page**: `tools/bit wrap FROM TO`. The new package `page` has the files, the clock, the log and the variables of a page, which the package `web` had for itself before. Large files stay beside the page and come when the program reads them, and `Clock.sleep` lets the browser paint meanwhile ([platforms.md](platforms.md)).
- On a page `Fs` can throw files away and name them anew, a folder is there when a file is in it, `stat` tells when a file was written, and `Clock` knows the time zone of the player. Browsers get pictures with one number of 16 bits (`Half1`) and with four of them (`Whole16`).
- A shader for a browser gives each value that its corners name, also one that nobody writes: Chrome refused such a pair of shaders.
- **Mountains that water wore, also without threads**: `geo.Wearing` does the work of `geo.wear` in steps, so that a page can show how far it is, and `Wear.coarser` has the rules for a grid of fewer places ([land.md](land.md#mountains-that-water-wore)).
- **A part of a pack comes from the server only once**, also when several models need it in the same moment, and nothing between two parts comes along. `convoy` brings 238 KB in place of 371 KB ([packs.md](packs.md#from-a-server)).
- **A whole city builder as an example**: **[balsa](../examples/balsa/balsa.blood)** is a town of card on a table with zones, power, water, land to shape, services, taxes, loans, traffic and wares. Each building says why it grows or stands empty. Its town can be saved (K) and comes back (L), also on a page. The grown town comes in small parts, so that the picture goes on and shows how it grows.
- `Simulation.change` of the package `orders` puts another world in the place of this one ([orders.md](orders.md)), and `papers.Kept` knows lists `[T; 2]` and `[T; 3]`.
- `Sight.anchor` of the package `spread` moves the legend of a map to another edge.
- **A city of `quarters` that grows**: `homes.change` is cheap now. New houses near by are there at once, far parts stay until another thread made them again, and nothing else moves ([quarters.md](quarters.md#the-numbers)). Before, each change made all far parts again and waited for them.
- **How far it is along the roads**: `net.reach(goals)` of the package `roads` is the reach of a service, and `net.path` a way for somebody on foot. Pipes and cables pass each other in the ground now ([roads.md](roads.md#how-far-it-is-along-the-ways)).
- **A town whose cars change their form**: with the new package `bustle` a car is a number far away, a box that can be touched near a player, and a body with wheels, dents and weight when somebody hits it. Later it is a number again, with the same place, speed, colour, damage and driver.
  Its people do the same: a line in a list, somebody who waits at the light, a body that falls. They park, get out and drive on, and a shot, a crash or a fire makes them run, look, film or call for help. Who matters to the player is remembered.
  How many are where at which hour stands in a text file. **[crosstown](../examples/crosstown/crosstown.blood)** has 180 cars and 300 people, see [bustle.md](bustle.md).
- **People in other hands**: `hold` and `let_go` of the package `folk` take somebody out of their day, `stay` lets them wait on the way, `lead` sends them to a place, a noise can send them away, and `goes = "stroll"` leads from one place of their own to the next ([folk.md](folk.md#somebody-else-says-where-they-are)).
- **One wind for the scene**: `scene.wind = .{ way: geo.vec3(6.0, 0.0, 0.0), gusts: 0.5 }` moves cloth, hair, plants, particles with `wind`, clouds with `drifts` and, with `space.blow`, bodies, all with the same gust at the same place, also in shaders of a game (`bloodbit.WIND`).
  Fans, whirls and calm places are `scene.wind.draughts` ([sky.md](sky.md#wind)). **[moonlet](../examples/moonlet/moonlet.blood)** shows it.
- **Gravity of a place**: `space.pulls` lets things fall to the middle of a small planet or to the wall of a room. A `bump.Walker` turns its feet there by itself, and `bloodbit.Follow` and `Walk` have an `up` ([bump.md](bump.md#gravity-of-a-place)). Without `pulls` nothing changes.
- **Joints that bend like those of a person**: `space.limb(shin, thigh, at, bump.Bends.KNEE)` of `bump` has ends of its own to the front, to the side and round the limb, and the words `KNEE`, `ELBOW`, `SHOULDER`, `HIP`, `NECK`, `SPINE`, `WRIST` and `ANKLE` are ready ([bump.md](bump.md#the-limbs-of-a-person)).
  `scene.fall` and `scene.act` use them, so figures fall a little differently: no arm turns round itself without an end, and one more push is caught.
- **The same state on macOS as on Linux, also with figures**: `geo` and `bloodbit` have `atan2`, `exp` and `pow` of their own (`geo` also `tan`, `atan`, `asin`, `acos`, `ln`, `cbrt`), because those of the system give another last bit on each. All ready parts that a state goes through use them, such as `scene.act`, `scene.prowl`, tweens and walkers.
  Take them in place of `std.f32` for everything that decides where something is.
- **Joints and lands of `bump` keep hold**: a hinge between two bodies that both turn got faster by itself, joints with arms of some metres could fling their bodies away until the places were no numbers, and long or thin bodies that hit a `space.land` fast could get out below it.
  Worlds with such hinges (also the knees and elbows of `scene.fall`) end a little differently now, all others give the same numbers as before.
- **Cars see what is on the road**: `traffic.things` of the package `roads` says where people, wrecks and boxes are. Cars wait, go round on the other lane, let each other through, or turn back. `traffic.may_walk` says whether somebody can cross in peace,
  `take` and `join` give a car to the game and back, and `hold` lets one wait ([roads.md](roads.md#what-stands-on-the-road)). Where a small road meets a wide one, cars now stop before the crossing, so the white line there lies a little farther back.
- **Guards who look for somebody**: with the new package `hunt` a witness knows only what they could see, guards search along ways and roads from the last known place, cut off the way, shut roads and come from their posts, and another coat behind a house helps ([hunt.md](hunt.md)). In **[thorp](../examples/thorp/thorp.blood)** a coat hangs on a line for that, and in **[dragnet](../examples/dragnet/dragnet.blood)** the police look for a red car with roadblocks and a helicopter. You can take a car there yourself: who sees you get in tells its colour, police cars have weight and ram you (they are cars of `bustle`), and a car breaks through a roadblock.
- A figure close to the camera no longer loses an arm that is far from its rest pose: things on bones are drawn when their box and the reach of the scene are in sight.
- After "start again" the hints still name the buttons of the gamepad.
- The first picture after "again" in `tools/bit` or in a game shows the game and not white, because its files are read before that picture.
- Who falls with `scene.fall` lies flat: the tendons of a knee lay down a lower leg that points up.
- `tools/bit GAME feel hit PATH` counts a new shake of the camera also while an older one still runs, and always names a hit without a sound or a jolt. `Scene.shake_of(camera)` says how strongly a camera shakes.
- **Hints for the mouse**: `app.hints(true, way: "Walk", aim: "Sword", mouse: true)` says what the mouse or the right stick does, and names the button of the mouse before the key.
- **A city that loads in parts**: with the new package `quarters` near houses are houses, and far ones are blocks and districts, each one mesh with one picture. The change is soft, the speed of the player decides what comes first, and there is never a hole.
  **[suburb](../examples/suburb/suburb.blood)** rides through a thousand houses at 200 km/h, and [quarters.md](quarters.md) has all about it.
- **Rooms that are there only while somebody can look in**: houses of `quarters` get their rooms with lamps, sounds and ways when the player comes near, doors open by themselves, and from outside each window shows a painted room. In the rules of `layout` a room has a `lamp` and a `sound`.
- **A walk over each world**: `tools/bit GAME survey` works without rules of `layout` too, also in a land or a city that loads in parts. It finds missing ground, holes, land that is closed off and what floats, each with a picture, and names the heaviest place; `survey 200 frames` measures a picture at each one ([judge.md](judge.md#a-whole-world-on-foot)).
- **Far parts of a city in files**: `tools/bit layout GAME far` makes them once, only those that changed, and `homes.from_files(folder)` reads them ([quarters.md](quarters.md#far-parts-in-files)).
- `app.limit` counts what a game keeps too: `app.weighs` puts shapes and pictures under it with a name, and `app.has_room` asks whether more fits. `Part.report` lets a package add lines to `tools/bit GAME report`.
- `bloodbit.packed(width, height, bytes)` makes a picture of the game a quarter as large on the card, in a job. `town.shell(house)` is a house of `layout` from outside with its door shut.
- **Bodies with weight cost less than half**: `space.step` solves eight contacts at once and remembers which bodies are near each other. 1,000 boxes and balls that fall on a heap take 2.4 ms in place of 5.8 ms on one thread ([bump.md](bump.md#measured)).
  No game must change and saved spaces stay good, but a heap falls a little differently than before.
- **Ground that the player changes**: `land.Edits` raises, digs, levels and smooths the land and makes level ground for a building, as plain data with a price and an exact undo. `Land.follow` and `Tiles.follow` bring it into the picture, the bodies and the plants, also in a land that loads in parts ([land.md](land.md#ground-that-the-player-changes)).
  `plans.Way.Brush` is the brush at the pointer with a size and a strength, for a mouse, a gamepad and fingers, and the colours of `spread.Sight` follow the ground with `Sight.follow` ([plans.md](plans.md)).
- **Ways over a large land**: `ways.Atlas` holds only the tiles near the walkers, and they are one map. `ways.Form.begin` makes a tile alone, on another thread ([ways.md](ways.md#a-large-land-in-tiles)).
  A coarse map of all tiles stays: `atlas.journey` goes many kilometres and makes only the next part exact, `ways.Travellers` does it for hundreds with one limit for each turn, and `atlas.why` and `atlas.cut_off` say what nobody reaches.
  The new package `trails` ([trails.md](trails.md)) does all of it for a game: tiles from files or from other threads for people, dogs and carts, and a wall that falls makes only its own tile again. `tools/bit trails GAME` writes the files. **[pilgrim](../examples/pilgrim/pilgrim.blood)** is a country of 4 km with 300 travellers, carts, a bridge that breaks and a ferry.
- **Links between floors**: `map.set_links` with doors, ladders, lifts and jumps, each with a price and with what a walker must be able to do. `map.shut` closes one ([ways.md](ways.md#links-doors-ladders-lifts-jumps-crossings)).
  `net.crossings` of the package `roads` has places where people cross a road, and `net.may_walk` says when the cars have red ([roads.md](roads.md#people-who-cross)).
- **A new game starts with one command**: `sh run.sh` or `make` gets the engine, Blood and the libraries when they are missing, and `make check` runs the tests and the linter. An older game can take `setup.sh`, `run.sh` and `Makefile` from `template`.
- **`tools/bit` says why a hidden game gives no answer**: the signal that ended it with the free memory, or what it waits for and who else uses the card. `tools/bit GAME soft look` draws with the processor when the card or its driver does not answer ([games.md](games.md#the-loop)).
- **`tools/bit add` is fast after a change of the engine**: it keeps the program that paints the small picture, builds it again only when the form of the files changed, and says what it builds.
- `tools/bit GAME feel` follows the hero and not the weapon in the hand, and `feel hero` names the thing to follow ([judge.md](judge.md#feel-controls-jumps-camera)).
- **The sandbox on a phone**: in a narrow window its panels are folded behind one button, so that the case is seen ([sandbox.md](sandbox.md#in-the-window)).
- **A package that the game makes later**, as a case of the sandbox does, starts in the first turn that hands it on, and is a step of `tools/bit` from then on. A wrong step names the packages that can be asked.
- **Pages without a graphics card**: `look` of `tools/bit browser` shows the game and not an empty page, a page leaves out pictures before it falls behind, `--hands` takes any file of this computer, and the command waits as long as the browser works.
- **Single black dots** on lit things are gone. They came where the sun stood exactly behind the eye, most often on open ground.
- **Packed files on phones**: `tools/bit pack NAME android` and `ios` make packs too, and the game reads their parts in the app. With `packs` in `Window` they come from a server, as on a computer.
  A region waits for a network that costs the player nothing: `app.download_waits("coast")` says so, and `app.download_anyway("coast")` is the yes of the player. `tools/bit GAME net paid` plays such a network ([packs.md](packs.md#which-systems)).
- **Settings from a server on phones**: `tally` and `app.send_letter` get a text there too. `app.collects([.ProductInteraction])` says what a game tells its server: `pack` gives an Android app the right to use the network, and writes the paper for Apple. `tally` says it by itself.
- **Models in fine detail from a sentence**: the new line `sculpt` in `tools/models/models.sh` makes a dragon with single scales or an inn with single roof tiles, in 30 to 50 minutes on a card with 8 GB, and games that are sold can use them ([sculpt.md](sculpt.md)).
  `straight` turns a creature to the front, and `rig` names the bones of four legs with toes, wings and a long tail, also of a stiff body such as a tortoise. Skin that followed a bone far away follows its neighbours now.
- `scene.prowl` takes a foot whose toes have bones as one foot.
- **Samples**: `app.menu.ui.screen.samples = 2` on a card that knows only 4 (lavapipe is one) asked for pictures that the card cannot make. It takes 4 there now.
- **An empty check box** has a line round it, so that a player sees it on a dark menu too.
- **After the release**: the new package `tally` ([tally.md](tally.md)). A game notes where players stop, how long they need and how many pictures come late, and `tools/bit tally GAME` shows it.
  Nothing goes to a server before the player says yes, a no stays, and a page shows and deletes all that is kept. Settings from a server change values while people play, and experiments with two groups say whether a difference is larger than chance.
  `servers/hub` is the program for the server. **[orchard](../examples/orchard/orchard.blood)** has all of it, and `coins` notes its rounds.
- `app.send_letter` sends a short text to a server or asks it for one, and the answer comes as a message. `app.give_content` gives `app.renew` a text from elsewhere.
- **A sky with true air**: `scene.air = .Some(.{})` counts the colours of the sky from the height of the sun and of the camera, from the beach to the edge of space. Mountains 200 km away fade into it, the sun gets red in the evening, and the same sky lights all things.
  A game that does not name it looks and costs the same as before. **[aloft](../examples/aloft/aloft.blood)** flies from a coast into space, `alps` turns the hours of the day with T, and [sky.md](sky.md) has all about it.
- **The sun, the moon and 2,061 stars for a date and a place on the Earth**: the new package `heavens`. The moon has its phase and lights the night ([sky.md](sky.md#sun-moon-and-stars)). `Light.disc` takes the disc of a sun out of the sky of `scene.air`.
- **Clouds to fly through**: `scene.clouds = .Some(.{ cover: 0.4 })` in a scene with `scene.air`. They throw shadows on the land and on each other, and `scene.weather` is a map with the cover, the heights and the thickness for each place, so a game can let a storm come.
  `steps: 1` makes a flat layer for slow cards. The stars and the moon of `heavens` are solid things now, so that clouds hide them ([sky.md](sky.md#clouds)).
- `scene.ray_tracing`, `scene.hybrid` and `scene.diffuse_rays` see the sky of `scene.air` with its clouds, and not `scene.background` any more. Far things fade into the air there, clouds throw their shadows, and a picture of only rays has the stars and the moon.
- `scene.probes` and `scene.surroundings` with a place see the clouds of `scene.air`.
- **Thousands of lamps in one picture**: `scene.many_lamps = true` in `start` lets 4,096 shine in place of 64, on all platforms, and the shadows go to the most important ones. `bulb: 0.1` of a lamp or a spot shows it as a dot of light, also from kilometres away.
  `city` has a night with the key N: 1,152 street lamps and 200 cars with their lamps ([api.md](api.md)). A game without `many_lamps` paints as before, and the engine says when more than 64 lamps are on.
- **Shadows of the sun as fine as the picture, near and far**: `pages: true` of `scene.sun` paints one very large shadow picture only where the camera sees it, and keeps it as long as nothing changes there. Things that move keep the four steps, and so do browsers, phones and flat cameras.
  The key 1 of `city` shows it beside the steps, `tools/bit city.cases open` has a fence, a ball and a way for it, and [pages.md](pages.md) says when to take it and what it needs. No true card measured it yet. A game without it paints as before.
- **A picture larger than the card**: with the new package `vast` only the tiles of a picture that the camera sees lie there, up to 65,536 x 65,536 pixels, from a file, from packs or from a rule that paints them on other threads. A coarse form is always there.
  **[atlas](../examples/atlas/atlas.blood)** has a map of 16,384 x 16,384 pixels with 18 MB on the card, and [vast.md](vast.md) has all about it. No true card compared it yet.
- `app.bytes_at(path, at, size)` reads a part of a large file, also out of a pack. `scene.repaint_layer` works for layers that came as `ready`. `scene.camera_from(middle, aspect)` gives a package the camera that shows the scene.
- **Lamps with a surface**: `scene.panel` for windows, signs and screens, and `scene.tube`. Rough and smooth things mirror their true shape, on all platforms. **[neon](../examples/neon/neon.blood)** shows them beside points ([api.md](api.md)).
- **Soft shadows of all lamps by rays**: with `scene.hybrid` and a card with ray queries each lamp throws a shadow, also the thousands of `scene.many_lamps` and those of panels and tubes, and also things outside of the picture throw them. `scene.sampled_lights` get them too, and their pixels learn from their neighbours, so there is less noise. The ray tree of a mesh that `scene.reshape` changes in each picture changes in place ([api.md](api.md)).
- **Rays in a large world**: `scene.ray_tracing`, `scene.hybrid` and `scene.diffuse_rays` do not end at 65,536 things or 700,000 triangles any more. Rays find what is near the camera, with simpler shapes farther away, and `scene.ray_reach` sets how far.
  With ray queries 262,144 things and 2,000,000 triangles fit at once ([api.md](api.md)).
- **Light that goes through things**: `through` and `through_depth` of a material for leaves, paper, skin, wax and marble, on all platforms. **[wax](../examples/wax/wax.blood)** shows it. A leaf with `BACKLIGHT` does not hide the light of the sun or of a lamp from itself any more ([api.md](api.md)).
- **Rain on all things**: `scene.wet` with puddles and `scene.drops` with rings in them, and `dry` for what stands under a roof. `neon` has it with the key W.
- **A world from rules**: with the new package `layout` a text file says what a district must have, and a seed makes its streets, houses, rooms and furniture. What somebody changed by hand lies in a file of its own and stays when the rules run again.
  `tools/bit layout GAME survey` walks into each room and names the door that somebody walled up, with the line that did it. [borough](../examples/borough/borough.blood) has twenty houses from it, and [layout.md](layout.md) all about it.
- **Assets in parts**: with the new package `kiln` a text file says what is made from what. `tools/bit kiln GAME` makes only what changed, on all threads, takes from a shared folder what another computer made, and leaves alone what somebody changed by hand.
  `tools/bit kiln GAME count` tells what is large and what is there twice ([kiln.md](kiln.md)).
- `tools/bit layout GAME survey` walks only through the streets that changed, and `tools/bit layout GAME plan FILE.svg` draws a map. The rules know plants, things round a house, signs and a file for each district, and `sight.near` shows only what is near in a large world.
- **Rooms above the ground floor**: `upstairs = ["landing", "bedroom"]` in the rules of `layout` gives a house rooms on each floor and stairs that a walker climbs, and the walk of `survey` goes there too ([layout.md](layout.md#floors-and-stairs)). `sight.open` shows a house from above the floor on which the player is. Worlds without the new line stay as they are.
- **A district on a hill**: `[hill.NAME]` in the rules of `layout`, or the heights of a game with `layout.Ground.of`. Streets climb as much as their kind can, houses stand level on a base with steps at the door, and what does not fit has a name ([layout.md](layout.md#ground-that-is-not-flat)). In [borough](../examples/borough/borough.blood) H lets the ground rise and fall below the streets. Worlds without a hill stay as they are.
- **`tools/bit GAME survey` goes through the whole world** of `layout`: a car along each lane, somebody on foot over all the land and into each room. It names blocked streets, holes, land that is closed off, things that float, and places with too many triangles or too much memory, each on a map and with a picture, and walks only where something changed ([layout.md](layout.md#the-walk-through-all-houses)).
- **Many people, no two the same**: `scene.vary(node, seed, looks)` gives each figure of a crowd a head, clothes, colours and a height by chance, without a mesh for each person. `tools/bit mingle` puts the shapes of several models with the same limbs into one.
  **[square](../examples/square/square.blood)** has 500 people, and [crowds.md](crowds.md) all about it.
- **Hair of strands**: `fur.Hair` grows thousands of strands on a head. They hang, swing, stay out of the skull and the shoulders, shine along the strand and have three forms by distance ([hair.md](hair.md)). `examples/tress` shows it.
- **Bodies that keep their balance**: `scene.fall(hero, mut space, acts: true)` and `scene.act` let a figure that is pushed sway, take a step, hold on to a rail, and fall with its hands first and a soft head. Its muscles follow the clip ([balance.md](balance.md)).
  **[tram](../examples/tram/tram.blood)** has six passengers and a brake.
- The people of `square` walked backwards. They look where they go now.
- The card picks figures with bones one by one, as all other things: those outside the picture and its shadows cost no corners, and each one is as fine as its size needs ([drawing.md](drawing.md#now-the-card-picks-the-copies)).
- **Cheap clips far away**: in a scene with more than 64 figures those that are small in the picture take a new pose in every 2nd, 4th or 8th turn, while their place is new in each picture. 500 figures need less than half of the time. `scene.sparing` sets it, and `report` tells it ([crowds.md](crowds.md#far-figures)).
- The places of all nodes that moved, such as the limbs of a crowd, are counted on all threads ([jobs.md](jobs.md#what-the-engine-does-on-all-threads-by-itself)).
- **Bodies with weight on all threads**: `fn bodies(mut me, mut app, step)` of a game comes after `turn`, and `step(mut me.space, seconds)` gives the same numbers as `space.step(seconds)`. Thousands of bodies that rest and long chains cost less on one thread too ([bump.md](bump.md#bodies-with-weight-on-all-threads)).
- Figures with bones cost less: a figure keeps its place among the bones as long as it is seen, only the rows that changed go to the card, and one that stands still or that nobody sees costs nothing.
- **A figure whose clip stands still** no longer tells the rays in each picture that something moved, so their light gathers and its noise goes away again.
- **Screen readers outside of the browser**: a game in a window says its menus on Linux, Windows and macOS, as pages do, with nothing to do for it ([people.md](people.md#screen-readers)). Only Orca on Linux was tried so far; NVDA, Narrator and VoiceOver were not.
- **A server that decides**: with the new package `realm` one program holds the world and sends each player only what they may see, in small differences. The own figure moves at once, and a player who comes back is the same one.
  **[cove](../examples/cove/cove.blood)** hides chests from the other players with it, and [realm.md](realm.md) has all about it.
  `servers/gate` makes the program of the server from it: WebSockets, the pages of the game, and a world in a file that stays after a restart. It needs no window and no graphics card. `servers/bridge` connects a game that is no page.
- **Players find each other by a code of five letters**: the new package `lobby` with its window, for games of `peers` and of `realm`. The server is a small ready program, `servers/hall`, which each developer runs; without one the game says so and goes on.
  In a page an invitation is a link, and strangers find each other by the part of the world and by how well they play. They can write to each other and speak, with a volume for each one, when the game and the server allow it, block somebody for good and report them. Names, codes and messages of strangers cannot do harm, and one address gets only so many tries, connections and bytes. [lobby.md](lobby.md) has all about it, with what a server knows of a player. **puck** and **cove** have it.
- `app.private_messages()` has what other people said: lines that begin with `private `, which no tape and no report of a problem keeps.
- `papers.difference(old, old_at, now, now_at)` writes the difference between two papers in a line, and `paper.changed(at, line)` makes the new one from it.
- **Film scenes as text**, the optional package `cutscene` ([cutscene.md](cutscene.md)): who goes where, says what and is seen by which camera, with cameras such as `close on Ada` and `over Ben to Ada`. It begins where all stand, and played or skipped it leaves the same world. It says talks of a `story` with a camera that goes to who speaks, moves faces and mouths, and `"cutscene play NAME"` lists its cuts and tells who is not seen in them. [farewell](../examples/farewell/farewell.blood) shows it. New for it, and for all: `app.sounds.length`, `app.input.any()`, `scene.head(node)` and `story.line_of`.
- **[vale](../examples/vale/vale.blood)**, a drawn valley, shows what is new for games that look drawn:
  - Fog by the distance: `Fog.begin`, `Fog.end` and `Fog.curve`. `Tone.Aces` with `scene.white`, and `Occlusion.sunlight`.
  - Filters with `first: true` come before all other effects, and `note` hands a number for each pixel to the next filter ([packages](packages.md#filters)).
  - `scene.everywhere` gives numbers to all shaders (`global uniform`), `scene.layers` and `scene.repaint_layer` make pictures with layers (`sampler2DArray`, also of `R32` numbers), and `scene.range` shows a node only from a distance to a distance.
  - Pictures that are packed as BC5 or BC7 already: `Picture.pixels` is `.Bc5` or `.Bc7`, and `ready` has the blocks.
  - `scene.many` is one node with many copies of a shape: a patch of wood, a row of lamps. It goes with its parent, can have a range, and can give only its shadow. A scene can have ten thousands of them, also with ranges.
  - `scene.only_shadow` works for each shape, not only for nodes of `scene.many`.
  - `scene.set_order` says which clear things are drawn after the others.
  - `stage.Mesh.exact`: the engine makes no simpler shapes of this mesh.
  - `stage.Mesh.card_only`: main memory forgets the corners when the card has them. A city of 22 million triangles needs 1.5 GB less.
  - `scene.roots()` gives the nodes that hang on no other.
  - `render_mode stays_near`: the card also leaves out copies outside the picture when their shader reads `INSTANCE_CUSTOM`.
  - Shaders know `IRRADIANCE`, `AO_LIGHT_AFFECT`, `BACKLIGHT`, `CAMERA_POSITION_WORLD`, `MAIN_CAM_INV_VIEW_MATRIX`, `NODE_POSITION_WORLD` and `MODEL_NORMAL_MATRIX`.
  - `Surroundings { backdrop: true }` captures only the sky, also one of your own shader, which knows this moment as `AT_CUBEMAP_PASS`. `energy` and `share` mix it with `scene.ambient`, and `scene.ambient_energy` makes that brighter. `Fog.sky` gives the fog the colour of the sky behind it.
- `scene.keeps_middle = true`: shaders always count places from the middle of the world, for drawn patterns in a world up to some kilometres ([worlds.md](worlds.md#shaders)).
- **Much new for the card in one turn** (large pictures, many layers of `scene.repaint_layer`, thousands of copies) needs only the room that it takes. From 32 MB on each write made a new buffer, so some hundred MB took ten GB and more.
- A camera with its own light (`Studio`) stopped the game when the scene had `surroundings`. It draws now, without them.
- **Ten thousands of `scene.many` nodes and of ranges cost almost no time of the processor** while they stand still. Before, each picture looked at all their copies and places again.
- **A plain rectangle of a menu is painted once.** It was painted two times, so a half-clear shade was too dark: a shade of 45 % took 70 % of the light.
- `app.keep_picture(path)` writes the window of this turn into a PNG file.
- `app.count_cost()` and `app.cost()` tell a game what each picture costs on the processor and on the card.
- `app.stay()` keeps the window open that the player just closed.
- `input.any_pressed()` is the key that was pressed now, for a menu that changes keys.
- `app.show_folder(name)` shows the player where a file of `app.write_file` lies.
- **Corners at the rim of the picture**: `scene.occlusion` made a dark band along the upper edge over flat ground, because it took the last row for what is beside the picture. The band is gone.
- **Reflections** come from the exact table of rough facets, no longer from a formula near it: rough dark things get a little brighter along their rim. A surface with `SPECULAR = 0.0` mirrors nothing, also not at a flat angle.
- `Light.wide` gives the sun a width: a shadow is sharp at the foot of a house and soft at the end of a tower.
- `Occlusion { drawn: true }` counts corners another way (after ASSAO), milder where things touch, with `power`, and from `fades` to `ends` metres it goes away.
- The engine compiles shaders itself, in one or two milliseconds each. A new look is there at once, and a finished game can compile one too, without another program. `tools/bit web` needs no Rust and no naga any more, and the shaders of a page are half as large. The setup does not get `glslang` any more: when your game starts it itself, install it yourself.
- `app.lever("steer")` and `app.input.lever("steer")`: a game asks for `steer`, `gas`, `brake`, `clutch`, `handbrake`, `roll`, `pitch`, `yaw` or `throttle`, and a steering wheel, pedals, a flight stick, a throttle, a gamepad, keys or fingers pull it. `tools/bit GAME lever steer -0.5 for 1` does it for an agent.
  The settings have a page where the player says which axis or button does what, and how it feels. A game with its own languages needs the words `gear.title` and those that `tools/bit GAME check` names. `app.settings` gives a column round the lines of the settings now.
- `app.grip("steer", push: -0.3, spring: 0.2, damper: 0.1)` pushes a wheel or a stick with motors, and the player sets how strong. **[kart](../examples/kart/kart.blood)** shows it, and [devices.md](devices.md) has all about wheels and sticks.
  The ready SDL has the part for motors now: run `sh tools/setup.sh` once in the engine to get it. Without it a game works, but nothing pushes.
- `app.tilts()` turns the gyroscope of a gamepad on too: `input.swung` and `bloodbit.Walk` aim with it. `input.pad_finger()` is the touchpad and `app.pad_light(colour)` the light. A game with `Walk` that calls `app.tilts()` for a phone must not add `input.swung` to it a second time.
- `input.pen()` and `input.pen_strokes()`: a pen with its pressure and its tilt, also in a page. **[brush](../examples/brush/brush.blood)** draws ink with it.
- `app.microphone(true)` asks the player for the microphone, then `input.loudness` tells how loud it is and `app.microphone_sound()` has the numbers. No tape has the sound. **[hum](../examples/hum/hum.blood)** is played with the voice.
- `reel.film(mut app, "assets/trip.webm")`: a film with sound on a screen in the scene or on the whole window, from the new package `reel`. **[matinee](../examples/matinee/matinee.blood)** is a small cinema, and [reel.md](reel.md) has all about it.
- `Playback` has `begin`, so many seconds into the sound, and `waits`, for a sound that is silent while the pause menu is open. `app.sounds.at(voice)` tells where a voice is, and `app.sounds.from_bytes(bytes)` makes a sound from the bytes of an Ogg or WAV file.
- `scene.repaint_part(texture, bytes, x, y, width, height)` sends only the changed rectangle of a texture to the card. `Land.form` and `Land.cover_near` do this now, so a brush on a large land does not send whole maps any more.
- Things to drive, fly and sail: the new package `rides` moves cars, lorries with trailers, bikes, tanks, aeroplanes, helicopters and boats from the numbers of a text file, with helps for the player, drivers of the computer, dust, marks and sounds. **[rally](../examples/rally/rally.blood)** is a race in the hills, **[yard](../examples/yard/yard.blood)** has one of each kind to try, and [rides.md](rides.md) has all about it.
- **Cars that break**: with `rides.breaks = true` a hit bends the body where it was and as deep as it was hard, doors hang and fall off, glass cracks, tyres burst, and motors smoke, burn and blow up. **[crash](../examples/crash/crash.blood)** shows it, see [rides.md](rides.md#things-that-break).
- Fights and ways over walls: the new package `feats` has blows with their times in a text file, zones that a blade cannot miss between two turns, combos, block, parry, dodge, a lock with its camera, weapons that shoot from a text file, and a walker that finds ledges by itself, hangs, pulls itself up, jumps over low walls, climbs ivy, swims, slides and takes cover. **[bailey](../examples/bailey/bailey.blood)** is a yard with two warriors, and [feats.md](feats.md) has all about it.
- A body can say where the middle of its weight is: `space.add(shape, at, heavy: 900.0, balance: .Some(geo.vec3(0.0, -0.4, 0.0)))`. `space.heft`, `space.middle` and `space.weight` tell what a push must move, and `space.rest(body)` lets a body sleep at once.
- On a phone a panel at `.TopRight` keeps away from the pause button, and `app.thumbs()` tells where the stick and the buttons lie. `tools/bit GAME check menus` names what is still under one of them.
- `tools/bit GAME "PACKAGE WORDS"`, such as `"sandbox go door"`, is on the tape now when it changes the game. So `hear all`, `check`, `save` and all else that plays the game again hear and see the level that `'GAME.cases#LEVEL'` names, and not the first one.
- A call of `tools/bit` ends when the shell round it ends, and the game drops its steps. With `nohup` it goes on.
- **A call that was stopped stops its work in the open game, however it was stopped**: also when only the shell round `timeout 600 tools/bit ...` or round a script ends, or when nobody asks for the end of the call. A call that waits says for what: another call, a suspended one with the way to end it, or a build of another game.
- **The open game, `bots`, `web` and builds beside each other**: the packages that `tools/bit web` makes for its build no longer break the open game with "not a workspace member", a second `web` waits and says so, and calls at the same time after a change of `tools/bit` build it once.
- **Long work without a graphics card**: `tools/bit GAME within 600 check` and `tools/bit browser FOLDER --within 600` wait 600 s for the answer in place of 120. When the time is over, the answer names the step, the part of `check` and the turn that were running, and so does the next call after one that somebody ended.
- **A sky with another light than its colours**: `Sky { horizon: 0xff7a1c, light: .Some(.{ horizon: 0x9aa0a6 }) }` is an orange evening over grey streets. Water, glass and smooth metal still mirror the orange. Without `light` all looks as before.
- **Things far away cost nothing**: `scene.sphere(1.0, drawn_to: 80.0)` draws a thing only while the camera is near, and `beyond: post` gives it a simpler shape from there on. All shapes and `scene.many` take both, copies and saved games keep them, and no turn of the game has to look at them.
- **A game with very long lists stays fast for `tools/bit`**: `value`, `until`, `expect`, `when`, `who`, `follow` and `feel` read only the list on the way to the value, so a million numbers beside it cost nothing. `game` shows the first 100 of a list with more than 10,000 numbers, its `len`, and `rest`, a number that changes with the others.
- **[Mods](mods.md)**: the new package `mods` takes folders of players into a game. They add entries to its text files or put other models, sounds and levels in the place of its own, in a clear order. They can have code in Lua, in a closed box with only the calls that the game names and limits for steps and memory. A broken one is named and left out, and a tape names those that were there.
- `app.files_in(folder)` lists the files of a folder, `app.instead(path, other)` lets the game read another file in the place of one, `app.on_tape(words)` writes words for a package on the tape, and `app.own_folder()` is where the files of the player are.
- `app.bytes(path)` in `start` gives the same file as often as somebody asks. Before, only the first call got it.
- `app.tilts(false)` stops the turns at once: a phone or a gamepad in the hands changes no `input.swung` and no `input.spun` until `app.tilts()`. [tarn](../examples/tarn/tarn.blood) has a switch for it in the bag, off at first.
- Models with bones are sharp in motion with `.Gathered` (the setting "Middle"), `.Learned` and motion blur: these know now where a bone was in the picture before. Your game changes nothing.
- **On an iPhone** a game stands still in its sleep, as on Android. Before, it played on for some seconds, and the next start asked for a report although nothing was wrong. A report from there says `iOS`, and "Save Image" in the sheet of `app.share` does not end the game any more. A phone no longer corrects the words in a field.
- **`tools/bit GAME feel` works in a game with large tables**: before, it measured only the window there, or stopped with "the game hangs". It follows the nodes that the fields of the game name.
  `value`, `expect`, `see` and all else that reads the fields are much faster there too: of a list with more than 2,000 things and no nodes `game` shows the first ones and how many there are, and `value heights[400000]` still finds each.
- `trial.app.start_again()` gives the saves to `start` of the new game, as the real game does.
- **All keys of a keyboard** are in `Key`: Home, End, Insert, the marks (`Equal`, `Minus`, `Comma`, `LeftBracket`...), the pad of numbers (`Pad0`, `PadPlus`...), `Meta`, `CapsLock`, `Pause`, `PrintScreen`. `input.repeated(key)` hears a held key again, `Key.shown` gives its name, and files keep a key by its name.
- **`app.beside(move world, next: true)`**: the picture of this turn does not wait for the job, the next turn does. So a world can take its steps while its picture is drawn, without a copy ([jobs](jobs.md#when-it-is-done)).
- **The window on the desktop**: `app.desk` tells, also in `start`, where it is, how it stands, whether it has the keys, and what each screen leaves free. `app.place_window`, `app.largest_window` and `app.cover_screen` (without a frame) change it, and `app.quitting()` is true in the last turn after the player closed it, for a last save.
- **The picture of the game in its code**: `app.snap()` and `app.snapped()` give it without the menus, and nothing waits for the card. `picture.resized`, `picture.png` and `bloodbit.pixels_of` make a file of it and read one.
- **Files of your own** beside the saves: `app.save_file`, `saved_file`, `saved_files`, `unsave_file`, and `write_file` for photos ([saving](saving.md#files-of-your-own)).
- **The clock of the player**: `app.now` and `app.zone`.
- **Sounds from anywhere**: `app.sound_at(path)` reads a file once, `app.sounds.group_of(name)` finds a group by its name, `count_in` counts its voices, and `since` tells how long ago a sound began ([sound](sound.md#from-anywhere-in-the-game)).
- **`Style { outline: 2.0, outline_colour: 0x1d3350 }`** draws a line round the letters of all menus or of one panel, so words need no box to be readable ([menus.md](menus.md#a-look-of-your-own), **[caption](../examples/caption/caption.blood)**).
- **`app.menu.under_mouse()`** is true while the mouse is on a panel or a list, and `app.menu.writes()` while the player writes in a field ([menus](menus.md)).
- **More for the settings of the picture**: `screen.quick` softens edges in one pass (FXAA), `screen.sharpness` goes up to 2 for a picture that is painted larger than the window, and `screen.softness` tells how much of its sharpening FSR takes back.
- **[Portraits](cameras.md#more-cameras-in-a-frame)**: a film can have its own light and tone (`Film.studio`), no background (`clear`), things that nobody else sees (`apart`), and can be painted
  one time when all of it is ready (`once`, `scene.film_ready`). Cards of vehicles and houses in a menu need it.
  `scene.bounds(geometry)` is the box round a shape, so a camera can stand where all of it is in the picture.
- **[Menus built by hand](menus.md#a-menu-built-by-hand)** with `app.menu.ui`, the tree of controls in the shape of Godot's:
  - Flat boxes have a rim of its own width on each side, a shadow and a soft edge of any width (`style_box_flat_set_border_widths`, `_shadow`, `_anti_aliasing_size`), and their edges are those of Godot. `new_style_box_line` is the look of a separator.
  - `style_box_share` makes one box of all that look the same, for panels that are made again and again.
  - A theme has a font, a size and pictures for each kind of control (`theme_set_font_of`, `theme_set_font_size_of`, `theme_set_icon`), and a control its own font (`control_add_theme_font_override`). Fonts come from bytes (`font_file_set_data`), and can stand on parts of pixels (`font_file_set_subpixel`).
  - A control with all in it can have a colour (`canvas_item_set_modulate`, `_self_modulate`) and another size round a point (`control_set_scale`, `control_set_pivot_offset`), and pictures can come from their smaller copies (`canvas_item_set_texture_filter`).
  - Rows that go on below, middle and margin boxes, separators and plain colours (`new_h_flow_container`, `new_center_container`, `new_h_separator`, `new_color_rect`), anchors and offsets by number, places for words and icons, long words with points at the end, buttons that stay down, fields with a limit and with all words marked.
  - Any control tells that the mouse came, went or pressed (`control_on_mouse_entered`, `_exited`, `_pressed`), and a slider that it was let go. A button feels the mouse through what lies in it and lets it through.
  - Drawings have words with an outline, pictures, style boxes, lines through points and many lines at once (`engine.Stroke.Words`, `.Picture`, `.Frame`, `.Path`, `.Lines`).
  - Icons come from the bytes of a file, SVG in any size, with smaller copies (`image_load_svg_from_buffer`, `image_load_from_buffer`, `image_generate_mipmaps`). An attribute that a tag gives two times counts with its last value. SVG files know a `mask` on the things that lie directly in the file.
  - The line of a separator is at least one pixel wide, also when the menus are small.
- `app.start_parts(mut play)` starts the packages of a game that a case of the sandbox begins, see [sandbox.md](sandbox.md#cases-a-mechanic-alone).
- Armies: the new package `army` has selection with a mouse, a gamepad and fingers, orders one after the other, formations that go through a gate, fights, and fog over land that a side does not see. **[rampart](../examples/rampart/rampart.blood)** has 200 against 200, and [army.md](army.md) has all about it.
- `Survey.right: false` leaves the right button to the game. `map.free(at, way, most)` of `ways` tells how much floor lies ahead before a wall, and `map.clear(from_, to)` whether a straight way is free. An `ecs.Entity` can be a field of a saved game.
- `plans.Pointer` is the pointer of `plans.Plan` alone, for other tools: `pointer.part(app)` is the point of the window that a mouse, a finger or the right stick means, and `pointer.ray(app)` the line through it. Before, the stick moved the mark of a plan down when the player pushed it up.
- `tools/bit add` needs no other program for ZIP files, DDS pictures, and KTX2 pictures that are not of Basis. ZIP files with names in the letters of old computers come in too.
- `land.Tiles`: a land of any size that loads in parts while the player walks, from rules or from files, with plants in the wind, wet ground and snow. **[fells](../examples/fells/fells.blood)** is a walk of 4 km, and [worlds.md](worlds.md#land-that-loads-in-parts) has all about it.
- **`app.desk` is known in each `start`**, also when the game waits there for a file. Before, such a game found no screens and could not put its window back or fill the screen.
- `scene.repaint_piece(texture, bytes, x, y, width, height)` puts a small picture into a large one without the bytes of the rest. An optional package can have `worked`, which comes after the jobs of the turn.

### Changed names

- `fray.Event` is `feats.Event` now, and `fray.Deed` is `feats.Deed`: `side` is `to`, `by` is new, and `limb` is the name in `zone` (`fray.limb_of(event.zone)`).
- `feats.pass(...)` is `feats.swung(...)` now, or `space.swing` alone. `feats.Pass` is `bump.Swung`. `feats.line_to_line` and `feats.line_to_triangle` are gone: ask `space.touches` with `spare`.

### What your game must do

- **Blood 0.0.26** builds the engine: set `toolchain: "0.0.26"` in `workspace.blood` and run `blood pkg update`. Your `package.blood` lists every package that your code uses, also those that came through another one. A generic function over a game, a crowd or a world needs `std.Storable` on its part: `G: bloodbit.Game + std.Storable`. A package that another one lists cannot be a program: the command of a package `NAME` is `command` in `command.blood`, and a package `NAME_command` beside it calls it.
- **Pack a finished game again.** On new cards of Intel with Linux (Mesa) blending gave black and white spots, and on Wayland a game could stop while nobody saw its window.
- **Bring these models again** with `tools/bit add`: clips with `--onto` from recordings that rest with the legs apart (crossed legs, a walk above the ground), models with scaled nodes (levels of detail too early or too late), and GLB files whose pictures were dark.
- **The key F12** belongs to [problems](problems.md) now: the game does not hear it unless `BLOODBIT_PROBLEMS=0`.
- **A crowd that moves** in a `Sheet` and keeps the number of each copy needs `steady: true` in its stamp. Before, the engine took each order as steady, and one that changed left ghosts with `.Gathered` (the setting "Middle"). Without it there are no ghosts, but rough edges in motion.
- **A place in the world is a `geo.Place`** with three `f64` ([worlds.md](worlds.md)), so a world can be as large as a planet. Literals stay: `at: .{ x: 1.0 }`. What the compiler names in your code:
  - `scene.position`, `scene.world_position`, `space.at`, `walker.at`, `Hit.at` and `Touch.at` are places. A field or an argument of yours that holds one becomes `geo.Place`, and `bloodbit.vec3(...)` as a place becomes `bloodbit.place(...)`.
  - `place.add(way)` is a place, `place.sub(other)` a `Vec3`. `way.place()` and `place.vec3()` change one into the other. `x`, `y` and `z` of a place are `f64`: `.to_f32()` for a number that is one.
  - `scene.world(node)` is a `geo.Where`: `.seen(place)` in place of `.inverse().apply(place)`. `app.ray()` and `scene.ray` are a `geo.Sight`: `.from_place(geo.Place.ZERO)` is the `geo.Ray` from before.
  - `bloodbit.around(...)` is a place: `.vec3()` when you need the way.
  - `app.scene.camera`, `at:` of all things and `Survey.update { at => ... }` take and give places. The ground of `Survey` answers with an `f64`.
  - Old saves and tapes load as before. Bodies round their moves in another way, so a pile that falls can lie differently than before: tapes that count on it, and numbers of a state in a test, need a new recording.
- **A shader that takes a place of the world** as a number gets it from `app.scene.picture_middle()` when the camera goes farther than 4096 m from the middle ([worlds.md](worlds.md#shaders)).
- **`Scene.shake`** moves a flat camera by a part of what it sees, and does not turn it any more.
- **A shader made after the start** is not in a page. Name it with `app.scene.shader_later(text)` in `start`; `tools/bit GAME check shaders` finds it.
- Add the line of [the skill of Blood](../.claude/skills/blood/SKILL.md) from `template/AGENTS.md` to the `AGENTS.md` of your game.

### New for games

- **Two sword fights** show the two ways to do that: [steel](../examples/steel/steel.blood) by clips and [sinew](../examples/sinew/sinew.blood) by muscles and weight. [fighting.md](fighting.md) compares them.
- **Muscles in `bump`**: `space.hold(joint, haste: 18.0, force: 90.0, aim: .Some(turn))` turns a limb to a pose, a limb of `space.limb` takes the same muscle and stops at its ends, `pulls` lets a joint give way, and `space.strain` says how hard it works. A row of joints under load stays whole. See [bump.md](bump.md#muscles-blades-and-fighters).
- `quick: true` stops a thin fast body also at bodies with weight, and `space.swing` sweeps a shape that turns, for a blade that a clip moves.
- **`scene.sever(hero, "lower_arm.r")`** takes a limb off a figure with bones, with what it holds. The cut goes through the triangles in one plane, and both wounds are closed. Call `scene.severable(hero)` in `start`.
- **`tools/bit GAME`** hides all fields with a type of the kind `[f32; 2]` in one build, not one field for each build; `tools/bit GAME.cases#CASE again` opens the case after the new start.
- **`scene.stain(hero, at, 0.1)`** puts blood, mud or paint on a figure or a thing, and it moves with the skin. Call `scene.stainable(hero)` in `start`.
- **`scene.jolt` and `scene.give_way`**: a limb gives way to a blow over any clip and springs back.
- **`scene.ease(hero, 0.1)`**: the pose that a figure shows now goes softly into its clips, whoever made it.
- **`scene.plant` takes steps** for a figure that a game pushes along while it stands in a clip, as a fighter in guard: a foot that stayed behind goes up and stands again ahead. One foot goes after the other, and a foot that stands keeps its direction while the body turns. Before, both feet slid.
- `geo.angle_between(from, to)` gives no whole turn any more when `to` lies a hair before `from`. A figure that looked at a place could shake by some degrees.
- **Poses in words** know where a held thing points (`hand.r holds 0 0 1`) and where the back of a hand or a shield looks (`hand.l shows 0 0 1`), and a clip can begin `over` one that the same file made before. See [poses.md](poses.md).
- **Steps of a person** without a file, a key or a licence: `app.sounds.steps(.Grass)`, `.Stone` and `.Wood`, see [sound.md](sound.md).
- **Sounds that go**: `app.free_sound(sound)` gives the memory of a sound back. Files with more than 512 KB, such as music, are read in parts while they play and no longer lie in memory.
- **More content than memory**: `tools/bit pack` puts models, clips and sounds into packed files that are read in parts, `app.limit(memory, card)` holds a limit, `app.prepare` says what is needed soon, `app.clips` and `tools/bit apart` have clips in files of their own, `report` tells what has the memory. See [packs.md](packs.md).
- **Packed files from a server**: `Window { packs: "https://...", store: 4000 }` gets them part by part and keeps them on the disk, `app.download("coast", files)` keeps a region for a journey without a network, `app.traffic()` and `report` tell what came from where. `tools/bit GAME net slow` plays a bad network, `tools/bit serve` is a server for tests. See [packs.md](packs.md#from-a-server).
- **Light**: `scene.indirect`, `scene.hybrid`, `scene.diffuse_rays`, `scene.irradiance_cache`, `scene.probes`, the package `lightmap`, a bounce of a flashlight, area lights, caustics, path traced fog, analytic solids, `scene.multiple_scattering`, lens glare, `Fog.beams`, fur. [api.md](api.md) has each one with its example.
- **Rays** are cheap where few of many things change: one that moves between 50,000 takes 0.01 ms in place of 110 ms without ray queries, for example in a browser.
- **Many things**: `bloodbit.pile` shows stamps that stay, as many as memory holds. Stamps that come and go tell their way (`went`) for smooth edges with `.Gathered`. `scene.give_node(node, numbers)` gives four numbers to one node, and shaders take arrays (`uniform vec4 places[8];`).
- **Materials**: `Scene.text_of`, `shader_of`, `set_shader`, `texts_of`, `give_like`, `material_of` and `numbers_of` read the look of a thing and make another one from it.
- **Shaders** read `MODEL_MATRIX` and `MODELVIEW_MATRIX` in `fragment()` and `light()` too, take arrays of each type of number (`uniform vec2 lamps[8];` takes 16 numbers), know `specular_disabled`,
  and read `TANGENT`, `BINORMAL` and `CUSTOM1` to `CUSTOM3` of a mesh in the form `Rich`.
  A shader without `global uniform season` can use the name `season` for a thing of its own.
- **Mountains that water wore**: `geo.wear` cuts valleys and ridges into rough heights, each mountain on a core of its own: a map of 4097 x 4097 places in seconds, see [land.md](land.md#mountains-that-water-wore).
- **Colours as in Godot**: `Tone.Hable` is its tone Filmic, `Scene.contrast` and `Scene.saturation` change the finished picture, and `Light.falls` says how fast the light of a lamp ends.
- **A studio with lamps**: a `stage.Studio` has its own lamps, sky, background, effects and filters, so a second world with its own light needs no second stage.
- **Pictures with 16 or 32 bits** for each colour (`Half1`, `Whole16`) go to the card as a tool made them.
- **Shaders** that move corners in `vertex()` tell where they were with [`OLD_VERTEX` and `OLD_TIME`](drawing.md#the-old-place-of-a-corner). With `.Gathered` such things stay sharp then.
- **Many sheets**: `app.lay` can show many sheets in one turn. All of them count for the shadows, and a sheet whose stamps are known already costs only its own copies.
- **Particles**: `Particles.upright` and `near`; pictures of a sheet go over softly.
- **Figures**: `scene.prowl` lets animals walk without a clip, and `share` mixes it with one; `scene.trod`, `scene.keys`, `scene.bones`. `scene.plant` holds a foot that stands, `scene.play` fades softly at both ends. `scene.drape` swings a coat as one cloth, with `around` and `ground`. `Scene.fall` takes a `blast`.
- **Clips from words**: poses in a text file ([poses.md](poses.md)), or a sentence for a person or an animal ([rigging.md](rigging.md#a-movement-from-a-sentence)).
- **Models**: from code with `bevelled`, `uneven`, `softened`, `coloured`, `Solid.widths` and `Clay` ([building.md](building.md#worn-edges)), from a picture ([meshes.md](meshes.md)), in Blender ([blender.md](blender.md)), and bones for them ([rigging.md](rigging.md)). [art.md](art.md) helps to choose.
- **Packages**: `pen` for flat figures ([pen.md](pen.md)), `sprites` for 2D art and sounds from words ([sprites.md](sprites.md)), `wreck` for houses that fall and burn ([wreck.md](wreck.md)). `Board.frames` cuts a sheet of `drawn`.
- **Window and menus**: a game with `app.pause_menu()` and hints shows "Escape Pause" beside them, so an action only for that hint can go (its word is `PauseWords.hint`, and `hint` in `[de.pause]`); `app.option`, `app.chosen` and `app.choose` for settings of the game, `app.point_to` for an arrow, `app.copy_words`, `menu.gap`, `app.debug` and `app.show_frames` for the panel behind F3, `pixels` in `Scene.words`, `app.hints(true, way: "Move", names: false)`.
- **Cameras**: `Survey { flat: true, step: 1.26, sides: 4 }` looks down as old city games did.
- **Phones**: `app.tilts()`, `app.input.tilt()`, `app.input.swung`; at most 60 frames, fewer pixels when it is hot, and small pictures without BC3 ([platforms.md](platforms.md#phones)).
- **DLSS on Windows** for developers who accept it: `tools\bloodbit.ps1 dlss accept`, see [drawing.md](drawing.md#fewer-pixels).
- **The recipe [rooms](games.md#recipes)**: a house in first person from a map of letters, with doors, a key, walls with openings, and guards that see what their light shows. `sh tools/new.sh ../my-game rooms`.
- **Whole games to learn from**: [temple](../examples/temple/temple.blood), [siege](../examples/siege/siege.blood), [mayor](../examples/mayor/mayor.blood), [ember](../examples/ember/ember.blood), [climb](../examples/climb/climb.blood), [ruckus](../examples/ruckus/ruckus.blood).

### New for agents

- The engine names a lamp that gets no shadow because all 24 shadow pictures are taken: its light goes through walls. `lamp.views()` tells how many a lamp takes.
- `tools/bit search` lists the figures of KayKit and Khronos with their clips, also without a key, and `tools/bit add kaykit:Knight` brings one.
- `trial.look(across, down)` looks round with the mouse, also with one that `app.catch_mouse` holds. `trial.save_tape("dist/won.tape")` writes what a test played, and `tools/bit GAME load dist/won.tape look` shows it; `trial.tape()` is the text.
- `tools/bit GAME bots` does not paint the pictures of `pixel`, so `cave` plays about 30 times as many turns in a second. A game whose rules ask `Screen.seen` calls `screen.asks()` in `start`. `app.unseen` tells a game with a renderer of its own that a bot plays, and `same` compares the game with and without its pictures.
- Two agents in one folder have a game each. `BLOODBIT_CALLER=NAME` tells agents of one session apart, see [the loop](games.md#the-loop).
- `tools/bit GAME` says when it plays the history of the game again, and `again` as the first step prevents it. The steps of a call that somebody ended are dropped.
- **F12** writes a folder with a replay, pictures and the words of the player, and `tools/bit GAME load problems/NAME` stands at that moment. `app.report_problem()` does it from a button, `Window.problems` keeps it in a finished game.
- **[The sandbox](sandbox.md)** (`tools/bit sandbox open`) shows each asset and each case of the rules alone. `tools/bit judged` tells what a person wants changed.
- `tools/bit assets` lists what goes into a game, with licences and what is unused. `tools/bit describe` says what an asset is.
- `tools/bit browser NAME-web` plays a page with the steps of `tools/bit GAME`.
- `tools/bit GAME check motion` finds feet that slide and limbs that jump, and `check` names clips that carry the body away from its node.
- `tools/bit GAME store` makes the pictures for the App Store and Google Play.
- [A film of a game](film.md), and [songs and effects from code](foley.md#songs-and-effects-from-code).
- `tools/new.sh` takes the newest commit of `main`; `BLOODBIT_VERSION=0.1.0 sh tools/new.sh ../my-game` takes a release.
- An example or a game can keep its files in folders of any name beside its code.
- `tools/bit add` reads KTX2 pictures of Basis (ETC1S, UASTC) without another program, alone and in glTF files.
- `tools/bit add` reads glTF files packed with meshopt without another program, also those with the new name `KHR_meshopt_compression`.
- `tools/bit add` reads EXR pictures without another program, and faster.
- `tools/bit add` takes sounds in AIFF, and those and the rare kinds of WAV come in without another program.
- In `tools/bit GAME "PART WORDS"` the whole line belongs to the package. A type with its own `impl std.Show` keeps its words.

### Repaired

- In `balsa` the arrow keys and Space belong to the camera and the time again after a click on a tool, and the first panel keeps them until a town begins. Before, they went through the buttons, and the bots found a town in which nothing moved.
- A pile of bodies that is saved and read goes to sleep in the same step as the first one, also when a body lay turned.
- A menu whose picture came back with another size showed parts of other pictures, or stopped the graphics card.
- A shader of a finished game that reads a picture inside a choice (`a ? texture(...) : b`) could be refused by a card.
- `scene.occlusion` painted a side black when its normal looked away from the camera, for example in a model whose normals are turned inside out.
- Bold words (`"[b]...[/]"`) no longer touch, and lines break by their true width. They are a little wider, so look at narrow buttons and panels with bold words.
- `app.pause_menu()` also pauses when a caught mouse gets away. A finger can press the buttons of `web/head.html`.
- The end of a level takes away what `app.lay` showed. `Scene.stretch_to` does not bend the ways of particles.
- A flat camera shows the fine triangles of near things, and the shadows of the sun reach the edge of its picture.
- `app.texture` during a game does not show an older picture. `Scene.fall` works for skeletons from Rigify.
- A `uniform sampler2D` in a shader of a game can have a name that the engine also uses, such as `light`.
- A computer without a graphics card paints a picture with many small things faster: **forest** needs about half the time.
- A light that is no number stays in its own pixel. A subtitle on a narrow phone stands above the stick.
- **Tracks that stay**: `land.press(mut scene, from, to, mark)` presses feet, tyres and skis into a land. All of them are still there when the player comes back, and `pressed` gives them for a save ([land.md](land.md#tracks-that-stay), **[sled](../examples/sled/sled.blood)**).
- **`land.look(mut scene, text)`** gives a ground a look of your own: one function `ground` changes colour, slope and roughness after the paints, and `land.material` takes its numbers. No game must copy the shader of the land any more ([land.md](land.md#a-look-of-your-own), **[dunes](../examples/dunes/dunes.blood)**).
- `tools/bit` goes on with the tape of a game that has cases in the sandbox, and a tape knows when the window changed its size.
- A game in a browser can use more than 2 GB of memory: an address above that no longer stops the page.
- `BLOODBIT_WORDS` gives a game the words for `app.words()`, also behind the address of a page: `?BLOODBIT_WORDS=--seed=4`. A page names each shader that it lacks.
- `tools/bit` opens a game with types that have `@repr(u8)` before their `@derive`.

## 0.1.0

The first version with a number. It has all that [the roadmap](roadmap.md#have) lists under "Have".

- Setup compiles no C library any more on Linux (x86-64), Windows (x86-64) and macOS (Apple silicon): it gets NRI and SDL ready made, and `tools/bit` too.
- `tools/new.sh` gives a game the newest version, and `tools/bit update` brings an older game to it.
