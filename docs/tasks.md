# What do you want to do?

`tools/bit how WORDS` searches this list first, then the other pages, the examples and the names of the API. Each line is one task: its name, other words for it, the parts that do it, the page and an example.
The page has the exact calls; `tools/bit api NAME` shows one from the code. A line without a page needs only [api.md](api.md).

## Begin

- **A new game** (start, project, template, hello world): `sh tools/new.sh ../my-game`, see [games.md](games.md), [cube](../examples/cube/cube.blood)
- **A newer engine for my game** (update, upgrade, version, release notes, what changed, breaking changes): `bloodbit/tools/bit update`, see [changes.md](changes.md), [games.md](games.md#start)
- **A whole small game to learn from** (sample, tutorial, complete, win, lose, round, restart): one file with keys, words, a shader, saves and tests, [coins](../examples/coins/coins.blood), [its tests](../examples/coins/coins_tests.blood)
- **Work on the engine** (feature, repair, contribute, renderer): [engine.md](engine.md), a port to another system (console): [porting.md](porting.md), what is planned: [roadmap.md](roadmap.md), how well new agents do: [newcomers.md](newcomers.md)
- **A package of my own or of somebody else** (plugin, library, extension, addon): `tools/bit package new NAME`, see [packages.md](packages.md)

- **Begin with a small whole game** (recipe, starter, kit, genre, platformer, shooter, tower defence, puzzle, adventure, house with rooms, horror, stealth): `sh tools/new.sh ../my-game shooter`, see [the recipes](games.md#recipes): [platformer](../recipes/platformer/platformer.blood), [shooter](../recipes/shooter/shooter.blood), [defence](../recipes/defence/defence.blood), [puzzle](../recipes/puzzle/puzzle.blood), [adventure](../recipes/adventure/adventure.blood), [rooms](../recipes/rooms/rooms.blood)

## The player moves

- **Walk in first person** (fps, shooter, mouse look, eyes): `app.walk()`, with walls `Walk.step` and a `bump.Walker`, see [bump.md](bump.md), [walk](../examples/walk/walk.blood), whole games [shooter](../recipes/shooter/shooter.blood) and, in a house, [rooms](../recipes/rooms/rooms.blood)
- **Endless third-person shooting** (survivors, horde, upgrades, choose a weapon, gems, mouse capture, rocket launcher, monster, rain, temple): [temple](../examples/temple/temple.blood) follows a mech through an arena, `horde.blood` says who comes when, `perks.blood` what a level offers.
- **Walk in third person** (character controller, run, jump, stairs, slope, gravity, ground): `bump.Walker` with a `bloodbit.Follow` camera, see [bump.md](bump.md), [court](../examples/court/court.blood), with an animated figure [trek](../examples/trek/trek.blood), a whole game [adventure](../recipes/adventure/adventure.blood)
- **Jump and run in 3D** (3D platformer, obstacle course, obby, moving platform, lift, ferry, falling platform, rolling ball, push a crate, rope bridge, checkpoint, come back after a fall, knock back, best time): `bump.Walker` on bodies that `space.carry` moves, see [bump.md](bump.md), a whole game [climb](../examples/climb/climb.blood), a player of the test that knows the way in `climb_tests.blood`
- **Jump and run in 2D** (platformer, side scroller, jump, second jump in the air, double jump, late jump, coyote time, one way platform, ladder, slope, tiles): `pixel` paints, `flat` moves the figure, see [pixel.md](pixel.md), [cave](../examples/cave/cave.blood), a whole game [platformer](../recipes/platformer/platformer.blood)
- **Move from above in 2D** (top down, stealth, twin stick, maze): `flat.Space` and `input.way`, see [pixel.md](pixel.md), [sneak](../examples/sneak/sneak.blood)
- **Keys, gamepad and fingers at once** (controls, input, buttons, remap, touch, mobile, controller): `app.action`, `input.way`, `app.hints`, [coins](../examples/coins/coins.blood)
- **Steer with a wheel, pedals, a flight stick or a throttle** (steering wheel, racing, joystick, hotas, rudder, gas, brake, clutch, analog): `app.lever`, `input.lever`, see [devices.md](devices.md), [kart](../examples/kart/kart.blood)
- **Force feedback** (push back, road feel, vibration of the wheel, spring, damper): `app.grip`, see [devices.md](devices.md#force), [kart](../examples/kart/kart.blood)
- **A camera** (follow, orbit, top view, zoom, shake, cut, collision, cinematic): `app.orbit`, `app.walk`, `bloodbit.Follow`, `scene.shake`, see [cameras.md](cameras.md), [tag](../examples/tag/tag.blood)
- **A camera in 2D** (follow the hero, side view, scroll): `screen.follow`, see [pixel.md](pixel.md), [cave](../examples/cave/cave.blood)
- **A camera over a town** (strategy, rts, top down, bird, pan, city builder): `app.survey`, `app.look_to`, `app.look_after`, [knoll](../examples/knoll/knoll.blood), [mayor](../examples/mayor/mayor.blood)
- **Several views** (split screen, minimap, mirror, portal, security camera, two players): `scene.split`, `scene.inset`, `scene.mirror`, `scene.portal`, see [cameras.md](cameras.md), [tag](../examples/tag/tag.blood)
- **Play over a network** (multiplayer, online, coop, versus, lan, rollback): the package `peers`, see [peers.md](peers.md), [puck](../examples/puck/puck.blood)

## Others in the world

- **An enemy that follows** (chase, pathfinding, navigation, monster, ai, path, round walls, hunt): the package `ways`, see [ways.md](ways.md), [town](../examples/town/town.blood); in 2D [sneak](../examples/sneak/sneak.blood)
- **A figure goes to a place** (walk to, click to move, npc, route): `scene.go` with a path of the package `ways`, `scene.arrived`, see [ways.md](ways.md)
- **A platform that moves** (lift, raft, elevator, carries the hero): `space.carry` before the step of the hero, see [pixel.md](pixel.md), [cave](../examples/cave/cave.blood); the same call of `bump` in 3D, see [bump.md](bump.md)
- **An enemy that walks to and fro** (patrol, platform, turn round, goomba, stomp, jump on the head): the guards in [cave](../examples/cave/cave.blood) and [sneak](../examples/sneak/sneak.blood)
- **Move along a fixed route** (waypoints, track, road, conveyor, slow down, progress, creep): the metres of each one and a list of places, `Field.place` in [content.blood of defence](../recipes/defence/content.blood); a figure that only goes there `scene.go`
- **An enemy that sees** (sight, vision, cone, line of sight, guard, stealth, patrol): in 2D `space.sees`, see [pixel.md](pixel.md), [sneak](../examples/sneak/sneak.blood); in 3D `space.ray` from the eyes, see [bump.md](bump.md), a guard with a lamp [guards.blood of rooms](../recipes/rooms/guards.blood)
- **Waves of enemies** (spawn, spawner, horde, tower defence, timer): `app.every` or `app.timer` and `scene.add` in `turn`, from numbers in the code [shooter](../recipes/shooter/shooter.blood), from a text file [defence](../recipes/defence/defence.blood), for thousands entities, see [ecs.md](ecs.md), [swarm](../examples/swarm/swarm.blood), ways for many [town](../examples/town/town.blood)
- **A million enemies** (zombies, horde, massive crowd, army, stress test, impostors, vertex animation texture, level of detail): `app.beside` moves them on all threads, eight bytes for each go to the card with `scene.repaint`, shaders pose the near ones and draw the far ones as cards, see [siege](../examples/siege/horde.blood)
- **Upgrades after each death** (skill tree, tech tree, icons with tooltips and lines between them, incremental, roguelite, unlock, perks, scrap): [siege](../examples/siege/skills.blood)
- **Tell a hit and a bite** (hit marker, hitmarker, hit sound, blood on the screen, damage feedback, low health, heartbeat, death screen, wasted): [siege](../examples/siege/pain.blood), its mark, claws and last picture in [hud](../examples/siege/hud.blood), its sounds from numbers in [sounds](../examples/siege/sounds.blood)
- **Music from code with layers** (action music, riff, drums, bass, guitar, loop without a seam): [siege](../examples/siege/tune.blood)
- **Loot that enemies drop** (pick up, coins, scrap, magnet, drops, collect): [siege](../examples/siege/scrap.blood)
- **The edge of the world, and enemies that go round what bars them** (border, boundary, police tape, barrier, fence, gap, choke point, maze, shortest way round walls): [siege](../examples/siege/paths.blood), its barriers and tape in [line](../examples/siege/line.blood)
- **Skip what is too easy** (start at a later wave, best wave, checkpoint of waves, next wave early, pacing): [siege](../examples/siege/waves.blood)
- **Build a base against waves** (tower defense, sandbags, barbed wire that slows, guard tower to climb, sentry gun, turret, defences that break): [siege](../examples/siege/base.blood)
- **Body parts that come off** (gore, dismember, limbs, blood, headshot): [siege](../examples/siege/gore.blood)
- **Bodies, shells, blood or debris that stay** (corpses, gore, decals, litter, no limit, nothing vanishes): `bloodbit.pile`, see [api.md](api.md), [siege](../examples/siege/gore.blood)
- **Thousands of things that move** (crowd, bullets, swarm, ecs, entities, particles with rules): the package `ecs`, see [ecs.md](ecs.md), [swarm](../examples/swarm/swarm.blood)
- **Work that takes too long for one frame** (thread, job, async, background, parallel, stutter, lag): `app.beside` and `app.back`, see [jobs.md](jobs.md), [town](../examples/town/town.blood)
- **People with a day and needs** (npc, villager, schedule, behaviour, faction, crime): the package `folk`, see [folk.md](folk.md), [thorp](../examples/thorp/thorp.blood)

## Hits, weight and force

- **Things touch or stop each other** (collision, hitbox, trigger, overlap, wall, pickup, collect): `bump.Space` in 3D, `flat.Space` in 2D, see [bump.md](bump.md), [court](../examples/court/court.blood); for a round pickup the distance of two places is enough, [coins](../examples/coins/coins.blood)
- **Shoot and aim** (gun, bullet, projectile, weapon, raycast, laser, crosshair, aim mark, gun in the hand, hitscan): in first person a ray from `Walk.at` along `Walk.turn()` (`app.ray` is the same as long as the mouse is caught, but on a phone it goes through the finger), then `space.ray` or `scene.cast`, see [bump.md](bump.md), aim mark and gun in the hand [shooter](../recipes/shooter/shooter.blood), [breach](../examples/breach/breach.blood)
- **Bodies that fall and push** (physics, rigid body, gravity, joint, hinge, rope, motor, ragdoll, stack): `bump` with `heavy`, see [bump.md](bump.md), [tower](../examples/tower/tower.blood); in 2D [pixel.md](pixel.md), [toys](../examples/toys/toys.blood), [pinball](../examples/pinball/pinball.blood)
- **Break and dig** (destruction, voxel, blocks, minecraft, mine, explode): the package `voxel`, see [voxel.md](voxel.md), [breach](../examples/breach/breach.blood), [valley](../examples/valley/valley.blood), [tarn](../examples/tarn/tarn.blood); in 2D [underbough](../examples/underbough/underbough.blood)
- **A door that opens, with a key** (lock, room, building, house, indoors, open a wall, sliding door, window in a wall): move its node, `space.carry` its body, and give it to the `ways.Map` with `map.refresh`; the key is a field of the game, see [bump.md](bump.md), [ways.md](ways.md) and the doors in [house.blood of rooms](../recipes/rooms/house.blood)
- **Shots that run out** (ammunition, ammo, magazine, reload, boxes to pick up, second gun): numbers in the game, a box is picked up by its distance, a magazine in [shooter](../recipes/shooter/shooter.blood)
- **Click on a thing** (pick, select, mouse, drag, point and click, hover, board game, grid, chosen square, cursor on the ground, place a tower, build): `app.pick`, `app.ray`, [pick](../examples/pick/pick.blood), squares [defence](../recipes/defence/defence.blood), whole buildings [plans.md](plans.md)

## Rules of the game

- **Health, damage and abilities** (hp, life, heal, medicine, attack, mana, stats, buff, cooldown, spell, combat, fight, level up, experience): the package `rules`, numbers in a text file, see [rules.md](rules.md), [duel](../examples/duel/duel.blood)
- **Lives and a wound** (hearts, lose, hurt, red flash, invincible, blink, knock back, spikes, fall down): [platformer](../recipes/platformer/platformer.blood), the red rim is `scene.filters` in [shooter](../recipes/shooter/shooter.blood)
- **Win, lose and play again** (game over, end screen, victory, restart, round): a stage in the game, a panel with a button, `app.start_again` or a function that begins a round, [shooter](../recipes/shooter/shooter.blood), [puzzle](../recipes/puzzle/puzzle.blood)
- **Buy and upgrade** (money, price, coins, shop, tower, sell): [defence](../recipes/defence/defence.blood)
- **Carry a thing** (pick up, bring, deliver, on the back, in the hand): attach it with `scene.attach` to a limb from `scene.find`, or move it with the hero, [adventure](../recipes/adventure/adventure.blood)
- **Inventory, loot and crafting** (bag, items, equipment, recipe, drop, chest, shop): rules in [rules.md](rules.md), [duel](../examples/duel/duel.blood); the cells on the window `menu.bag`, see [menus.md](menus.md), [bazaar](../examples/bazaar/bazaar.blood)
- **Dialogue and quests** (talk, conversation, story, choice, npc speech, mission, visual novel): the packages `story` and `talk`, see [story.md](story.md), [tale](../examples/tale/tale.blood)
- **Levels, doors and switches** (next level, room, scene change, event, signal, trigger, key, lever): `app.go_to`, `app.send`, `app.heard`, [gates](../examples/gates/gates.blood)
- **Undo a move** (redo, take back, history, sokoban, puzzle, chess): keep a list of the moves in the game and take the last one back, `Board.undo` in [board.blood of puzzle](../recipes/puzzle/board.blood); with the package `orders` for a large simulation, see [orders.md](orders.md)
- **Time** (timer, countdown, clock, delay, pause, slow motion, speed up, turn based, every second): `app.timer`, `app.every`, `app.speed`, [gates](../examples/gates/gates.blood)
- **Chance** (random, dice, shuffle, seed, procedural, noise, roguelike): `app.chance`, `geo.Noise`, `geo.chance_at`, [land.blood of tarn](../examples/tarn/land.blood)
- **Numbers and levels in text files** (data, config, balance, toml, tuning, hot reload): `app.content`, see [content.md](content.md), [golf](../examples/golf/golf.blood)
- **High score and achievements** (score, best, leaderboard, trophy, statistics): `app.save("best", ..)`, `app.score`, `app.award`, see [shipping.md](shipping.md), [coins](../examples/coins/coins.blood)
- **Things for money** (purchase, in-app purchase, buy, price, restore, store, unlock, premium): `app.offers`, `app.buy`, `app.owns`, see [shipping.md](shipping.md#things-for-money), [bazaar](../examples/bazaar/bazaar.blood)
- **Save and checkpoint** (load, continue, persist, savegame, respawn, slot, test a save between two starts): a value `app.save`, the whole game `app.save_game`, see [saving.md](saving.md), [tower](../examples/tower/tower.blood)
- **A world that remembers** (persistent, open world, chest stays open, differences, mods): the package `records`, see [records.md](records.md), [homes](../examples/homes/homes.blood)

## Build and manage

- **The player builds** (city builder, disaster, placement, blueprint, snap, undo, heat map): the packages `plans` and `spread`, see [plans.md](plans.md), [knoll](../examples/knoll/knoll.blood), a whole city with zones, money, growth and disasters in [mayor](../examples/mayor/mayor.blood)
- **Houses fall down and burn** (destroy a building, collapse, demolish, destruction, rubble, ruin, fire that spreads, burn, flames, soot, firefighter, dust): the package `wreck`, see [wreck.md](wreck.md), [ember](../examples/ember/ember.blood)
- **Roads and rails** (traffic, cars, trains, junction, bridge, pipe): the package `roads`, see [roads.md](roads.md), [flyover](../examples/flyover/flyover.blood)
- **Goods and factories** (economy, production, storage, delivery, resource, factory, money): the package `goods`, see [goods.md](goods.md), [loaf](../examples/loaf/loaf.blood)
- **Orders with a price and undo** (command, strategy, simulation, fast forward, replay): the package `orders`, see [orders.md](orders.md), [hamlet](../examples/hamlet/hamlet.blood)

## Places

- **A level as text** (map, letters, ascii, tilemap, grid): `space.tiles` and `pixel.places` in 2D, see [pixel.md](pixel.md), [map.blood of platformer](../recipes/platformer/map.blood); a house in 3D [house.blood of rooms](../recipes/rooms/house.blood)
- **A level from parts** (level design, kit, curve, spline, fence, boolean, hole, prefab, tiled, ldtk, blender): the package `build`, see [building.md](building.md), [lane](../examples/lane/lane.blood)
- **Put things in their place** (on the table, beside, stack, snap to the ground, scatter trees, random positions, furniture): `scene.put_on`, `scene.put_beside`, `scene.put_down`, `bloodbit.spots`, see [judge.md](judge.md#places-what-floats-sticks-or-cannot-be-reached), [lane](../examples/lane/lane.blood)
- **Is the level right** (floating, stuck in a wall, overlap, wrong size, scale, unreachable, map of the level): `tools/bit GAME places`, `places plan`, `places reach walker coins`, see [judge.md](judge.md#places-what-floats-sticks-or-cannot-be-reached)
- **Report a problem while playing** (F12, bug report, bug reporter, replay, screenshot, feedback, debug info, share with an agent): F12, `app.report_problem`, then `tools/bit GAME load problems/NAME`, see [problems.md](problems.md), [coins](../examples/coins/coins.blood)
- **Why has a value this number** (debug, breakpoint, watch, which line changed it, when did it begin, step back): `tools/bit GAME when PATH < 3`, `who PATH`, see [judge.md](judge.md#time-back-to-the-cause-several-ways-old-tapes)
- **Try several ways from one moment** (what if, compare, branch, fork): `tools/bit GAME fork hold Right 1 or do jump then PATH`, see [judge.md](judge.md#time-back-to-the-cause-several-ways-old-tapes)
- **What does my change do to the game** (regression, replay, golden test, old recordings): `tools/bit GAME save GAME/tapes/NAME.tape`, `tapes`, see [judge.md](judge.md#time-back-to-the-cause-several-ways-old-tapes), [coins](../examples/coins/test.txt)
- **A large land** (terrain, heightmap, hills, mountains, landscape, uneven ground from noise, valley): the package `land`, see [land.md](land.md), [alps](../examples/alps/alps.blood), a small one [valley.blood of adventure](../recipes/adventure/valley.blood)
- **A world as large as a planet** (large world, far from the origin, floating origin, jitter, precision, double, space): places are exact everywhere, see [worlds.md](worlds.md)
- **A forest or a city with many things** (trees, grass, instancing, culling, performance, open world): the same shape in a loop, see [drawing.md](drawing.md), [forest](../examples/forest/forest.blood), [city](../examples/city/city.blood), 100,000 nodes that rest [dominoes](../examples/dominoes/dominoes.blood), meshes with millions of triangles [rocks](../examples/rocks/rocks.blood)
- **Load while the game runs** (loading screen, streaming, progress bar): `app.loading`, `app.ready`, `app.grow`, [arrive](../examples/arrive/arrive.blood)
- **More content than memory** (packed files, streaming, memory limit, budget, evict, asset bundle, huge world, patch size): `app.limit`, `app.prepare`, `app.clips`, `tools/bit bundle`, see [packs.md](packs.md), [convoy](../examples/convoy/convoy.blood)
- **Water** (sea, lake, shore, foam, waves): a shader that reads the depth, [shore](../examples/shore/shore.blood); water that flows in 2D [underbough](../examples/underbough/underbough.blood)

## On the window

- **Main menu, pause and settings** (title screen, options, start screen, choose a level, quit, volume): `app.pause_menu`, `app.settings`, `menu.panel`, see [menus.md](menus.md), [bazaar](../examples/bazaar/bazaar.blood), start screen and levels [puzzle](../recipes/puzzle/puzzle.blood)
- **Words and bars on the window** (hud, ui, gui, interface, label, health bar, button, slider, text, message in the middle, value of a bar): `app.label`, `app.menu`, `menu.set`, see [menus.md](menus.md), [paint](../examples/paint/paint.blood)
- **Keys after a click on a button** (focus, Enter begins, button keeps the keys, Space): `menu.focus(button)` gives a button the keys, `menu.focus(bloodbit.Control {})` gives them back to the game, see [menus.md](menus.md)
- **Menus on a phone** (tall window, portrait, upright, layout, narrow): `menu.anchor` moves a panel, `menu.text` fits its lines again, `app.size` tells the shape, look with `resize 390 844`, see [menus.md](menus.md)
- **Show the way to the goal** (arrow, marker, compass, objective, map mark): `app.map` with `app.map_mark`, and a beam of light over the thing, [adventure](../recipes/adventure/adventure.blood)
- **Show where enemies are that nobody sees** (off screen indicator, threat arrow, radar, danger behind): `app.point_to`, see [menus.md](menus.md), [temple](../examples/temple/radar.blood)
- **The body is not where the game thinks it is** (root motion, a clip slides, attack moves the character): `scene.play` with `travels: true`, and `tools/bit GAME check clips` finds it, see [api.md](api.md)
- **Signs over things** (name tag, floating text, damage number, marker, range circle, ring on the ground, decal, debug line): `app.sign`, `scene.decal`, `scene.lines`, see [menus.md](menus.md), [signs](../examples/signs/signs.blood)
- **Charts and tables** (graph, statistics, list, history): `menu.chart`, `menu.table`, see [menus.md](menus.md), [loaf](../examples/loaf/loaf.blood)
- **Languages, large words, subtitles** (translate, localisation, accessibility, colour blind, screen reader): `app.languages`, `app.subtitle`, see [people.md](people.md), [coins](../examples/coins/coins.blood)

## Look

- **Decide where the art comes from** (art direction, style, assets, own, buy, free, generate, ai, artist, licence): the developer decides, and an agent asks first, see [art.md](art.md), one chest in three ways [hoard](../examples/hoard/hoard.blood)
- **Shapes and materials** (mesh, model from code, texture, metal, glass, colour, procedural): `scene.box`, `scene.sphere`, `scene.add`, [shapes](../examples/shapes/shapes.blood), [materials](../examples/materials/materials.blood), a tree of nodes [tree](../examples/tree/tree.blood)
- **A figure that walks and fights, free and without an account** (character, adventurer, knight, skeleton, humanoid, animated, rigged, clips, cc0): `tools/bit search knight --from kaykit`, `tools/bit add kaykit:Knight`, see [assets.md](assets.md#figures-with-clips)
- **Models, pictures, sounds and fonts from the internet** (asset, download, import, gltf, fbx, obj, sprite sheet, free): `tools/bit search`, `tools/bit add`, see [assets.md](assets.md)
- **See what goes into the game** (asset browser, library, gallery, viewer, preview, model viewer, storybook, unused files, missing files, where does it come from, origin, prompt): `tools/bit sandbox open`, `tools/bit assets`, `tools/bit describe`, see [sandbox.md](sandbox.md)
- **Step through an animation** (key by key, keyframe, frame by frame, sprite sheet, onion skin, slow motion, pose, scrub): `tools/bit 'sandbox#PATH?clip=Walk&at=0.4' look`, `scene.keys`, see [sandbox.md](sandbox.md)
- **A figure that moves its limbs** (animation, skeleton, clip, rig, walk cycle, blend, attack animation): `scene.play`, `scene.stride`, see [assets.md](assets.md), [hero](../examples/hero/hero.blood), feet on the ground [trek](../examples/trek/trek.blood), a mesh without bones [golem](../examples/golem/golem.blood), faces [faces](../examples/faces/faces.blood), clothes [outfit](../examples/outfit/outfit.blood)
- **Smooth changes** (tween, ease, juice, bounce, fade, lerp, slide, smoothly): `scene.tween`, `menu.tween`, [tweens](../examples/tweens/tweens.blood)
- **Fire, smoke, sparks and trails** (particles, explosion, effect, vfx, rain, dust, magic): [sparks](../examples/sparks/sparks.blood), particles that hit things [forge](../examples/forge/forge.blood)
- **Light from walls** (indirect light, colour bleeding, screen-space global illumination, SSGI, diffuse bounce): `scene.indirect`, [bounce](../examples/bounce/bounce.blood), [api.md](api.md)
- **Soft sun shadows and rough reflections** (hybrid rendering, hardware ray queries, off-screen reflections): `scene.hybrid`, [hybrid](../examples/hybrid/hybrid.blood), [api.md](api.md)
- **Light from walls behind the camera** (ReSTIR GI, diffuse rays, temporal and spatial reuse): `scene.indirect`, `scene.diffuse_rays`, `scene.spatial_reuse`, [bounce](../examples/bounce/bounce.blood), [api.md](api.md)
- **Light bouncing around a room** (multiple bounces, world-space irradiance cache, final gather): `scene.indirect`, `scene.irradiance_cache`, [room](../examples/room/room.blood), [api.md](api.md)
- **Bake light into a static room** (lightmaps, indirect sunlight, colour bleeding, offline global illumination): `lightmap.Room.bake`, [atrium](../examples/atrium/atrium.blood), [api.md](api.md)
- **Reflect different rooms on shiny tiles** (local reflection probes, glossy metal, box projection, environment maps): `scene.probes`, [gallery](../examples/gallery/gallery.blood), [api.md](api.md)
- **Focus light through glass or water** (caustics, refracted shafts), `Light.caustics`, `stage.Mesh.refraction`, [focuslight](../examples/focuslight/focuslight.blood), [api.md](api.md)
- **Keep rough metal bright** (GGX, multiple scattering, white furnace), `scene.multiple_scattering`, [furnace](../examples/furnace/furnace.blood), [api.md](api.md)
- **Spread light around a bright lamp** (glare, lens scattering, bloom), `Bloom.glare`, [glare](../examples/glare/glare.blood), [api.md](api.md)
- **Cut a hole in a block with rays** (analytic surfaces, quadrics, constructive solid geometry, CSG), `stage.Solid`, [bore](../examples/bore/bore.blood), [api.md](api.md)
- **Cast a soft shadow from a ceiling panel** (area light, penumbra), `Light.radius`, [panel](../examples/panel/panel.blood), [api.md](api.md)
- **Trace shafts of light through dust** (path tracing, fog, scattering), `scene.fog`, [dust](../examples/dust/dust.blood), [api.md](api.md)
- **Grow fur on a moving mesh** (shells, hair, wind), `fur.Coat`, [plush](../examples/plush/plush.blood), [api.md](api.md)
- **See ambient occlusion alone** (SSAO, GTAO, hemisphere samples, edge filter), `scene.occlusion`, `scene.view`, [corners](../examples/corners/corners.blood), [api.md](api.md)
- **Shine a flashlight through local fog** (volumetric shafts, slats, mist), `Fog.spots`, `Fog.extent`, [shafts](../examples/shafts/shafts.blood), [api.md](api.md)
- **Bounce a flashlight off a wall** (indirect spotlight, colour bleeding), `Light.bounce`, [flashlight](../examples/flashlight/flashlight.blood), [api.md](api.md)
- **Light and shadow** (sun, lamp, night, torch, spot, day and night): `scene.sun`, [lights](../examples/lights/lights.blood), many lamps [relight](../examples/relight/relight.blood), a still picture without the card `scene.direct`, reflections [chrome](../examples/chrome/chrome.blood), path tracing [rays](../examples/rays/rays.blood)
- **Fog, glow and other effects** (bloom, ambient occlusion, depth of field, motion blur, outline, toon, post processing, shader): [mist](../examples/mist/mist.blood), [studio](../examples/studio/studio.blood), [speed](../examples/speed/speed.blood), [comic](../examples/comic/comic.blood), old television [arcade](../examples/arcade/arcade.blood)
- **Sharp 2D** (sprite, card game, puzzle, vector, parallax, drawing, cartoon): the package `drawn`, see [drawn.md](drawn.md), [stroll](../examples/stroll/stroll.blood)
- **Sprites from words** (generate, ai, model, animated character, sprite sheet, consistent frames, two resolutions, local): `tools/models/models.sh` makes them on your card, `tools/bit sprites` turns them into pixels, see [sprites.md](sprites.md), [ruckus](../examples/ruckus/ruckus.blood)
- **Flat cartoon people and animals from code** (flat sprite, picture book, outline, ink, vector figure, animal, herd, without files): the package `pen`, see [pen.md](pen.md), [pasture](../examples/pasture/pasture.blood)
- **A 3D model from code** (procedural model, prop, bevel, rounded edge, worn edge, sdf, metaball, blob, clay, smooth, organic, creature, jug, horn, taper, furniture, machine, crate, door, chest, bloodshot, without blender): the first choice before Blender, `build.bevelled`, `build.Clay`, see [building.md](building.md#worn-edges), [whittle](../examples/whittle/whittle.blood)
- **Build a 3D model in Blender**, when [code](art.md#code-before-blender) is not enough (blender, script, prop, furniture, machine, crate, door, lid that opens, text to 3d): a picture first, then a script that is compared with it, `tools/models/build.py`, see [blender.md](blender.md), [hoard](../examples/hoard/hoard.blood)
- **A 3D model from a picture** (image to 3d, mesh, generate, trellis, creature, statue, character): `tools/models/models.sh`, then `tools/bit add NAME.glb --rig human`, see [meshes.md](meshes.md), [hoard](../examples/hoard/hoard.blood)
- **Bones and fingers for a mesh** (rig, rigging, skeleton, skin weights, hands, armpit, motion capture, bvh, mocap): `rig` in `tools/models/models.sh`, see [rigging.md](rigging.md), five ways side by side [limber](../examples/limber/limber.blood)
- **A coat, a skirt or a robe that swings** (cloth, cape, dress, long coat, wind, legs through clothes): `scene.drape` with `around`, bones by `tools/models/skirted.py`, see [rigging.md](rigging.md#a-face-hands-and-a-coat), [keeper](../examples/keeper/keeper.blood)
- **An animal or a creature that walks** (fox, wolf, horse, dog, spider, crab, insect, four legs, quadruped, procedural walk, gait, trot, gallop, without clips): `tools/bit add NAME.glb --rig animal`, then `scene.prowl`, see [rigging.md](rigging.md#an-animal), [prowl](../examples/prowl/prowl.blood)
- **A movement from a sentence** (text to motion, animation, generate, ai, walk, sneak, dance, punch, sit down, person, without motion capture): `say` in `tools/models/models.sh`, then `tools/bit add NAME.glb --onto hero`, see [rigging.md](rigging.md#a-movement-from-a-sentence), [mime](../examples/mime/mime.blood)
- **An animal that sits, lies or eats** (rest, sleep, graze, idle, dog, cat, horse, clip for an animal): `say | Lie | animal` in `tools/models/models.sh`, see [rigging.md](rigging.md#an-animal-from-a-sentence), [prowl](../examples/prowl/prowl.blood)
- **A hand that presses a button or takes a thing** (reach, touch, grab, door, shelf, exact place, contact): `[2 hand.r at 0.05 0.85 0.35]` in a `say` line, then `scene.reach`, see [rigging.md](rigging.md#a-movement-from-a-sentence), [mime](../examples/mime/mime.blood)
- **A whole character from words** (generate, picture, mesh, bones, clips, one command, pipeline): a list with `draw`, `shape`, `rig`, `say` and `figure`, see [rigging.md](rigging.md#all-in-one-list)
- **A movement from words** (animation, clip, gesture, wave, bow, sit, point, key poses, keyframe, fist, fingers, change a clip, without Blender): write `bow.poses`, then `tools/bit add bow.poses --onto hero`, see [poses.md](poses.md), [the fox](../examples/prowl/make/fox.poses)
- **A jellyfish, a slime, a ghost, a blob** (no legs, tentacles, squash, stretch, float, wobble): `scene.stretch_to` and `scene.sway`, see [rigging.md](rigging.md#without-legs), [prowl](../examples/prowl/prowl.blood)
- **Feet that slide, a hard change between clips** (foot sliding, foot lock, tween, blend, transition, stop, jolt, inertia): `scene.stride`, then `scene.plant`; `tools/bit GAME check motion` finds them, see [rigging.md](rigging.md#from-one-clip-to-the-next), [keeper](../examples/keeper/keeper.blood)
- **A fighting game** (brawler, platform fighter, smash, versus, knockback, combo): [ruckus](../examples/ruckus/ruckus.blood), rules apart from the picture in [bout.blood](../examples/ruckus/bout.blood)
- **Pixel art** (retro, sprite, 8 bit, tilemap, 2d light): the packages `pixel` and `flat`, see [pixel.md](pixel.md), [cave](../examples/cave/cave.blood), soft light [glow](../examples/glow/glow.blood)
- **The look of old computers** (racing, road, 256 colours, chiptune, vga): the package `retro`, see [retro.md](retro.md), [drive](../examples/drive/drive.blood), [chick](../examples/chick/chick.blood)

## Sound

- **Find or generate sounds and songs** (sfx, sound effect, freesound, music, theme, voice, generate, ai): `tools/bit search --kind sound`, `tools/models/models.sh`, see [foley.md](foley.md), [ruckus](../examples/ruckus/ruckus.blood)
- **Sounds and music** (audio, sfx, song, footsteps, echo, volume, 3d sound): `app.sound`, `app.play`, `app.music`, see [sound.md](sound.md), [hark](../examples/hark/hark.blood), [bells](../examples/bells/bells.blood)
- **Steps on grass, stone and wood** (footsteps, footstep sound, walking sound, surface, ground): `app.sounds.steps(.Stone)` with `scene.stepped`, see [foley.md](foley.md#sounds-from-numbers), [tarn](../examples/tarn/sounds.blood), [adventure](../recipes/adventure/sounds.blood)
- **Sounds from numbers, without files** (synthesize, beep, noise, footstep from code, tone): `app.sounds.make`, see [foley.md](foley.md#sounds-from-numbers), steps that fit the ground `scene.stepped`, [sounds.blood of adventure](../recipes/adventure/sounds.blood)
- **A song or an effect from code** (synthesizer, compose, beat, drums, bass, soundtrack, impact, riser, loudness, lufs, master): the package `audio` of Blood, see [foley.md](foley.md#songs-and-effects-from-code)

## Test, measure, bring to players

- **A film of a game** (promo, trailer, video, mp4, record, capture, footage, teaser, title card): a picture of each frame, then `ffmpeg`, see [film.md](film.md)
- **Try one mechanic alone** (sandbox, test room, playground, case, door, stairs, knob, slider, tune a value, feedback of a person, judge, taste): `cases.blood` with `sandbox.with_cases`, `tools/bit GAME.cases open`, `tools/bit judged`, see [sandbox.md](sandbox.md), [cases of adventure](../recipes/adventure/cases.blood)
- **Two agents in one folder** (parallel, subagents, same checkout, whose game is open, stop): each has a hidden game of its own, `BLOODBIT_CALLER=NAME` names an agent, see [the loop](games.md#the-loop)
- **Test a game** (unit test, bot, promise, invariant, playtest, balance, difficulty): `bloodbit.trial`, `fn promises`, `tools/bit GAME bots`, see [the loop](games.md#the-loop), [coins_tests.blood](../examples/coins/coins_tests.blood)
- **Hold two keys in a test, look round, or play a whole game** (pilot, script, winning run, press, walkthrough, mouse look, aim, replay, tape): `trial.hold_all`, `trial.look`, `trial.save_tape` for a run that `tools/bit GAME load` shows, `trial.down` and `trial.up` for a pilot that decides in each turn, `trial.act`, `trial.turn` for other events, a file of steps for `tools/bit`, see [api.md](api.md#tests-of-the-rules), [win.txt of defence](../recipes/defence/win.txt), [the shooter that aims and wins](../recipes/shooter/shooter_tests.blood)
- **Do the controls feel good** (jump height, input lag, responsive, coyote time, buffer, camera loses the player, hit feedback, juice): `tools/bit GAME feel`, `feel hit health`, limits with `expect feel.jump.time < 0.8`, see [judge.md](judge.md), [test of court](../examples/court/test.txt)
- **Is the sound right** (loudness, clipping, too quiet, missing sound, mix, mastering, late sound): `tools/bit GAME hear all`, see [judge.md](judge.md#ears-what-a-player-heard), [sound.md](sound.md), [test of coins](../examples/coins/test.txt)
- **Play the web page by a script** (browser test, click, keys, screenshot of the page, late shader): `tools/bit browser NAME click 640 400 wait 3 look as hit`, see [games.md](games.md#play-the-page-too)
- **What large games taught** (lessons, advice, mistakes, before I begin, plan, assets, art style): [games.md](games.md#what-large-games-taught)
- **See it as on a phone** (portrait, touch buttons, thumb, small window): `tools/bit GAME resize 780 1688 phone look` with the notch, the buttons and the size of the words; the page with `tools/bit browser FOLDER --portrait`, see [platforms.md](platforms.md)
- **Find why it is slow** (performance, fps, frame rate, lag, profile, optimise): `tools/bit GAME report`, see [the loop](games.md#the-loop), [drawing.md](drawing.md), fewer pixels [wheel](../examples/wheel/wheel.blood)
- **Show the frames a second and a debug screen** (fps counter, debug bar, F3, overlay, statistics): `app.show_frames()`, with lines of the game by `app.debug("Enemies", "12")`, see [api.md](api.md#menus), [mayor](../examples/mayor/mayor.blood)
- **How fast and how small is the engine** (benchmark, numbers, download size, compare, three.js, godot): [measures.md](measures.md), [sizes.md](sizes.md)
- **Hot phone, battery, limit the frame rate** (fps cap, vsync, throttling, power saving): the engine does it, `app.menu.ui.screen.most_frames`, see [platforms.md](platforms.md#heat-and-battery), [pocket](../examples/pocket/pocket.blood)
- **Notch, safe area, keyboard on a phone, small words on a dense screen**: the engine does it, see [menus.md](menus.md#phones)
- **Tilt the phone to steer, turn it to aim** (accelerometer, gyro, gyroscope, motion sensor, motion controls): `app.tilts`, `app.input.tilt`, `app.input.swung`, see [api.md](api.md), [marble](../examples/marble/marble.blood)
- **Aim with the gamepad in the hands, its touchpad and its light** (gyro aiming, DualSense, DualShock, Switch, Steam Deck, LED, light bar): `app.tilts`, `input.swung`, `input.pad_finger`, `app.pad_light`, see [devices.md](devices.md), [breach](../examples/breach/breach.blood)
- **Draw and write with a pen** (stylus, tablet, Wacom, pressure, tilt, ink, brush, eraser, paint): `input.pen`, `input.pen_strokes`, see [devices.md](devices.md), [brush](../examples/brush/brush.blood)
- **Play a film in the game** (video, cutscene, intro, movie, clip, television, cinema, screen, webm, mp4, video texture): the package `reel`, `reel.film(mut app, "trip.webm")`, see [reel.md](reel.md), [matinee](../examples/matinee/matinee.blood)
- **Play with the voice** (microphone, record, loudness, sing, blow, shout, mic, audio input): `app.microphone`, `input.loudness`, see [devices.md](devices.md), [hum](../examples/hum/hum.blood)
- **Vibration, share, rate the game, open a link, notification** (haptics, review, reminder, push): `app.rumble`, `app.share`, `app.ask_review`, `app.open_page`, `app.remind`, see [platforms.md](platforms.md#what-a-phone-does-for-a-game), [pocket](../examples/pocket/pocket.blood)
- **Web, phone, Windows, macOS** (browser, android, ios, platform, export, build, port): `tools/bit web`, `tools/bit pack`, `tools/bit NAME phone` for an Android phone, its emulator or the iPhone simulator, see [platforms.md](platforms.md)
- **Release** (steam, itch, testflight, app store, google play, store, publish, crash report, cloud save, ship): see [shipping.md](shipping.md)
- **Name, icon and version of an app** (app id, bundle, package name, app icon, build number, sign, aab, apk): `bloodbit.Window { id, icon, version }`, see [shipping.md](shipping.md#name-id-icon-and-version)
- **Screenshots for the stores** (store page, feature graphic, app store pictures, play store): `tools/bit GAME store`, see [shipping.md](shipping.md#pictures-for-the-stores)
- **Privacy policy, data safety, age rating** (GDPR, data collection, children, privacy label): what the engine keeps and sends, see [shipping.md](shipping.md#privacy-and-age)
- **Another program talks to the game** (server, script, api, messages, remote, embed, iframe): `app.messages`, `app.post`, see [messages.md](messages.md), [errands](../examples/errands/errands.blood)
