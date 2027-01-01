# Roadmap

The conditions for version 1.0 are in [release.md](release.md).

**The rule of the design: agents make games with this engine, and agents work on the engine. It has no editor. One
window is for people: [the sandbox](sandbox.md), where a person judges one asset or one mechanic alone and changes no file. What counts is how fast an agent sees the result of a change, as text and as a picture.** Labels, buttons and menus for the
players of a game stay possible, but they are not a focus.

**Each game decides where it runs, not the engine.** The engine has all options, for native programs and for the web, and says what each one costs:

- A game for both gets the best picture that each system can show, and its code stays the same.
- A game can say that it needs something, such as ray tracing. Then it may build its rules on it. The web build, or the start on a card that cannot do it, ends with a clear text.
- The limits of the web never stop a feature for native programs, and a native feature never breaks the web.
- `tools/bit` tells an agent before the choice which features of a game are missing or simpler on which system.

The second and the last point are open work.

**The core comes before optional packages.** The core is what each game has: `bloodbit` and the packages below it, such as `render`, `bump`, `ways` and `sound`. An optional package is one that only
some games name, and the core never names it ([packages.md](packages.md)). Each issue has a label that says where its work goes: [`core`](https://github.com/anything-that-has-blood/bloodbit/issues?q=is%3Aopen+label%3Acore),
[`optional package`](https://github.com/anything-that-has-blood/bloodbit/issues?q=is%3Aopen+label%3A%22optional+package%22), [`tools`](https://github.com/anything-that-has-blood/bloodbit/issues?q=is%3Aopen+label%3Atools) or [`example`](https://github.com/anything-that-has-blood/bloodbit/issues?q=is%3Aopen+label%3Aexample). When a package needs something from the core, its issue has both.

The order of the work:

1. "Made for agents", because it makes all other work faster.
2. The core that much other work builds on: work on all threads ([#78](https://github.com/anything-that-has-blood/bloodbit/issues/78)).
3. Phones: all that needs no true phone is done, also in the iPhone simulator. True phones are next ([#61](https://github.com/anything-that-has-blood/bloodbit/issues/61)).
4. The rest of the core, in the lists below and in the large goals. Time and difficulty are no reason to leave a large goal out.
5. Optional packages and the large examples, when a game needs them.

Measured against [Shallot](https://github.com/dylanebert/shallot) (small) and [three.js](https://threejs.org) (complete).
This page lists only open work below the list "Have". A finished thing leaves the open lists in the same commit, and gets a few words under "Have" when no line there covers it.
"Have" means: with an example that ran and a picture that somebody looked at.

## Have

[tasks.md](tasks.md) has the part, the page and the example of each of these, and `tools/bit how WORDS` searches there.

- **Shapes and looks**: ready shapes, own meshes, shapes from code with bevels and soft joins, solids and cuts of the path tracer without triangles; physically based materials with textures, unlit, clear, cut out, lacquer, cloth, drawn light, outlines, fur; own shaders that can tell their motion (`OLD_VERTEX`) and read the depth and the light of the screen. In rays: the paint in the corners of voxels, and a word from `tools/bit` when a shader looks otherwise there. Up to 256 sampled lamps that also shine on metal and lacquer.
- **A round world**: a planet from space to the ground in tiles from rules or from files, with latitude and longitude, seas, lakes, rivers, roads, plants, bodies, and ground that players change ([globe.md](globe.md)).
- **The ground of a large land**: a look of your own over its paints, and tracks that stay ([land.md](land.md#a-look-of-your-own)).
- **Light and shadow**: sun in up to four steps, point, spot, sky and area lights, all with shadows; 256 lamps by sampling; a sky with another light than its colours, HDR panoramas, reflection probes, baked lightmaps; beams in fog.
- **A sky with true air**: its colours from the height of the sun and of the camera up to the edge of space, far mountains that fade, views of 200 km without flicker, the sun, the moon and the stars for a date and a place, and clouds to fly through from a map of the weather ([sky.md](sky.md)).
- **Light from walls**: one bounce on the screen; also from walls outside the picture on every card and in a browser, with probes that thin walls stop, or with ray reuse (ReSTIR GI) and an irradiance cache where the card has ray queries; one bounce of a flashlight, soft light in two dimensions.
- **Path tracing** on Vulkan and WebGPU, with and without ray queries: moving things, which cost little between many that rest, figures with bones, textures, glass, caustics, fog, a filter over time. Stills on the processor (`Scene.direct`).
- **The picture**: tone mapping (neutral, filmic, and the curves of Godot), exposure, contrast, saturation, an eye that adapts, colour tables, bloom, lens glare, fog, ambient occlusion, contact shadows, depth of field, motion blur, SMAA, 4 samples; the motion of each pixel, also of crowds whose order changes; filters of your own; fewer pixels with FSR 1, from many pictures, or with DLSS (RTX cards, a developer adds it).
- **Drawn looks**: ink from filters in a chain that know edges, roughness and places, light from all round that a shader counts itself, fog by the distance, the curve of ACES, numbers for all shaders, pictures with layers ([vale](../examples/vale/vale.blood)).
- **Effects**: particles on the card that meet the scene and start others, trails, sprites, decals, words and lines in the world.
- **A compiler of shaders of its own**: GLSL to SPIR-V and to WGSL in one or two milliseconds, so that a finished game can make new looks, and nobody installs `glslang`, naga or Rust ([engine.md](engine.md#the-compiler-of-shaders)).
- **Speed**: many copies in one draw, culling and levels of detail on the card, things with a distance and a simpler shape beyond it, clusters for millions of triangles, nothing to pay for what rests, memory that comes back, models and shaders that load while the game runs.
- **More content than memory**: packed files with parts, clips and sounds that come in pieces, a limit for main memory and for the card, small updates ([packs.md](packs.md)).
- **Packed files from a server**: parts come while somebody plays and stay in a store on the disk with a limit, regions for a journey without a network, a slow, broken or missing network for tests ([packs.md](packs.md#from-a-server)). Also in the apps for phones, where the player decides about a network that costs money; only the emulator and the simulator tried it.
- **Cameras**: orbit, first person, follow, high over a town; split screen, small map, mirrors, portals, a camera as a texture.
- **Bodies**: casts, weight, free convex shapes, joints with motors, limbs that bend as those of a person, muscles that turn a joint to a pose, legs that walk and catch a push by their muscles ([stride.md](stride.md)), blades that never jump over a thing, a walker for steps and slopes, in 3D ([bump.md](bump.md)) and in 2D with water and belts ([pixel.md](pixel.md)); ways and crowds ([ways.md](ways.md)), also over a land of many kilometres that loads in parts ([trails.md](trails.md)).
- **Entities and threads**: tight arrays with rules on all threads ([ecs.md](ecs.md)), jobs with the same result on each number of threads ([jobs.md](jobs.md)).
- **Figures**: clips that mix, a walk in guard to all sides, feet on the ground, a hand that reaches, a head that looks, faces, clothes, capes and coats, falls as a ragdoll, blows over a clip, limbs that come off, stains on the skin, states as text, motion matching, animals that walk without clips, bodies that keep their balance after a push and single limbs that hang limp ([balance.md](balance.md)), hair of single strands ([hair.md](hair.md)), and crowds in which no two look the same ([crowds.md](crowds.md)).
- **Art from tools**: bones for a mesh, clips from another skeleton, from poses in words, from a sentence or from a video ([rigging.md](rigging.md)); models from pictures ([meshes.md](meshes.md)), in fine detail from a sentence ([sculpt.md](sculpt.md)), sprites, sounds and songs from words ([sprites.md](sprites.md)); search and download with licences ([assets.md](assets.md)); one copy of a file for several games ([packages.md](packages.md#files-that-several-games-share)).
- **Two dimensions**: pixels, tiles, light that walls stop, a land to dig in; sharp pictures with atlases, layers and limbs ([drawn.md](drawn.md)); figures from outlines ([pen.md](pen.md)); shaded machines and rock to dig in, painted by code ([stipple.md](stipple.md)); 256 colours ([retro.md](retro.md)).
- **Sound**: from a place, echo, muffled by walls, Doppler, music in layers, sounds made from numbers or while the game plays.
- **Wheels, sticks and pens**: steering wheels, pedals, flight sticks and throttles by names, with force and settings of the player; the gyroscope, the touchpad and the light of a gamepad; pens with pressure and tilt; the microphone as loudness and as numbers, after the player agreed ([devices.md](devices.md)).
- **Fights and ways over walls**: moves from a text file, zones, combos, block, parry, dodge, a lock on an enemy; weapons that shoot; hang on a ledge, pull up, jump over a low wall, climb, swim, slide, take cover ([feats.md](feats.md)).
- **A living town** (`bustle`): each person and car is a number far away and a body with weight when somebody hits it, with the same looks, damage and driver afterwards. People drive, park and get out, what happens spreads, and one limit holds for all ([bustle.md](bustle.md)).
- **Vehicles**: cars, lorries with trailers, bikes, tanks, aeroplanes, helicopters and boats from the numbers of a text file, with drivers of the computer. Hits bend them, tear pieces off, burst tyres and set them on fire ([rides.md](rides.md)).
- **Flight**: aircraft from a text file that fly by the force of the air on each strip of their wings, with stall, spin, propellers, jets, floats, fuel and helps for the player, a body and sounds made from the same numbers, and a test flight beside those of a book ([flight.md](flight.md), [airmail](../examples/airmail/airmail.blood)).
- **Film scenes as text**: who goes where, says what and is seen by which camera, with a skip that leaves the same world, talks from a story, faces, and a check of each cut ([cutscene.md](cutscene.md)).
- **Films**: WebM (VP8 and Vorbis) on a screen in the scene or on the whole window, with sound that stays with the pictures, read on another thread ([reel.md](reel.md)).
- **Menus and people**: panels, words with an outline, lists, bags, charts, tables, signs over things, a pause menu; keys, gamepad and fingers with one line; languages, large words, subtitles, colours for all eyes, screen readers in the browser and in a window ([people.md](people.md)).
- **Rules and data**: content files, also for light, sky and materials with their pictures by name, levels, timers, signals, slow motion, tweens, chance and noise that repeat, saves as text; abilities and loot ([rules.md](rules.md)), stories ([story.md](story.md)), a world that remembers ([records.md](records.md)), orders with undo ([orders.md](orders.md)), mods with content and code in a closed box ([mods.md](mods.md)).
- **Worlds**: levels from curves, kits, Tiled and LDtk ([building.md](building.md)); large lands that the player raises, digs and levels with a price and an undo ([land.md](land.md)), cities that load in parts ([quarters.md](quarters.md)), a town that grows by itself and tells why ([balsa](../examples/balsa/balsa.blood)), lands of any size that load in parts, with plants, wind and weather, one wind with gusts for all that hangs, grows and flies ([sky.md](sky.md#wind)), a gravity for each place ([bump.md](bump.md#gravity-of-a-place)), and places that are exact on a whole planet ([worlds.md](worlds.md)), the land of a true place from map data ([maps.md](maps.md)), voxels that break ([voxel.md](voxel.md)), cloth, soft bodies, water that flows, things that break anywhere and smoke ([matter.md](matter.md)), houses that fall and burn ([wreck.md](wreck.md)); build tools ([plans.md](plans.md)), roads and rails without roundabouts, slip roads and level crossings ([roads.md](roads.md)), goods with one load for each carrier ([goods.md](goods.md)), people with a day ([folk.md](folk.md)), and guards who look for somebody by what witnesses saw ([hunt.md](hunt.md)); streets, houses with stairs, rooms and furniture from rules and a seed, also on hills, with changes by hand that stay and a walk that finds shut doors, blocked streets, holes, floating things and dear places ([layout.md](layout.md)); assets made in parts, with a store that computers share ([kiln.md](kiln.md)).
- **A land of cells from the side**: ground that somebody digs and that falls, water of drops with jets and splashes, things that float, for lands of a million cells ([grit.md](grit.md)).
- **Armies**: units that a player chooses and sends with a mouse, a gamepad or fingers, formations that go through a gate, fights, and fog over land that nobody sees ([army.md](army.md)).
- **Together**: two to eight computers with rollback ([peers.md](peers.md)); a server that holds the state, tells each player only what they may see and keeps the world in a file ([realm.md](realm.md)); rooms with a code of five letters or a link, or with strangers who play as well, with messages and voice, block and report, and a direct way between two pages, on a server that each developer runs ([lobby.md](lobby.md)); a program or a page round the game ([messages.md](messages.md)).
- **To the players**: finished games for four systems, achievements, cloud saves, things for money, reports after a crash, statistics after a yes of the player, settings from a server and experiments ([tally.md](tally.md)), upload to itch.io and Steam ([shipping.md](shipping.md)); on phones a limit for frames and heat, which only the emulator tried ([platforms.md](platforms.md#phones)); a list of each call to the system for a port to a console, compared with the code ([porting.md](porting.md)).
- **For agents**: one command that builds, plays, looks and measures; new code in an open game; record, play again, `when`, `who`, `fork`; feel, sound and places in numbers ([judge.md](judge.md)); bots, promises, tests without a window; F12 for a problem ([problems.md](problems.md)); [the sandbox](sandbox.md); an API page that is checked against the code; [six recipes](games.md#recipes), small whole games to begin with; optional packages with one contract ([packages.md](packages.md)); versions with one command to update; the Windows program with Wine on Linux ([platforms.md](platforms.md#windows-programs-with-wine)).
- **Whole games**: [temple](../examples/temple/temple.blood), [siege](../examples/siege/siege.blood) with a million zombies, [mayor](../examples/mayor/mayor.blood), [downtown](../examples/downtown/downtown.blood) with a square kilometre of a living city, [tarn](../examples/tarn/tarn.blood), [underbough](../examples/underbough/underbough.blood), [climb](../examples/climb/climb.blood), [ruckus](../examples/ruckus/ruckus.blood).

## Made for agents

What works is in the table above. Open:

- **A RenderDoc capture on request**, if RenderDoc is installed. Overdraw, wires, one pass alone and the validation with names are there ([games.md](games.md#the-loop)).
- **A tape that a player sends from a true phone** ([problems.md](problems.md#players-send-it-to-you)): the page and Linux were tried, a phone was not.

## Assets from online platforms

`tools/bit search` and `tools/bit add` find an asset, download it, check it, repair it and write the form of the engine; [`docs/assets.md`](assets.md) has the
formats, the platforms with their terms, and what is repaired. Still missing:

1. **Clips for another animal**: `--onto` knows persons only. `scene.prowl` walks without clips; sitting, lying and eating come [from a sentence](rigging.md#an-animal-from-a-sentence), jumping you write [in words](poses.md).
2. **Poly Pizza**: its API needs a key, and a person must read its terms first.

## Windows without a computer with Windows

We have no computer with Windows, so [Wine](https://www.winehq.org) stands in for it: `sh tools/wine.sh` plays the Windows program of the CI on Linux ([platforms.md](platforms.md#windows-programs-with-wine)). Open:

- **A gamepad with Wine, and a window on a true card** ([#39](https://github.com/anything-that-has-blood/bloodbit/issues/39)): a person with a gamepad and a visible display runs `sh tools/wine.sh open coins`.
- What Wine cannot tell: faults of the Windows drivers of NVIDIA, AMD and Intel, and of Windows itself. The CI tests Windows itself with software drawing
  ([#29](https://github.com/anything-that-has-blood/bloodbit/issues/29)). Both together on one computer stay open until somebody with such a computer plays a game.

## More of it in Blood

The engine is written in Blood, but not all of it. In December 2026 `packages` has 37,700 lines of Blood, 5,600 of GLSL (shaders), 1,000 of JavaScript (the page of a browser) and 800 of C (calls to SDL
and NRI, and the profiler). The tools have 1,750 lines of C++ (`bloodbit-read`) and 900 of shell, PowerShell and Python. SDL and NRI come from others.

Less of that means fewer things to install, one language to read and repair, and the checks of Blood everywhere. A step counts only when nothing gets slower, all pictures stay the same,
and it works on all four systems. In this order, because the first ones cost little and help most:

1. **The tools of this repository**: `tools/bit` has `api`, `sizes`, `together`, `compare`, `site` and `web`, so nobody needs Python for the engine any more.
   The two tools for the web are Blood too: `tools/bit browser` plays a page in Chrome, and a game compiles its shaders for browsers itself (`bloodbit.web_shaders`), so nobody needs Node either.
   `tools/bit web` makes the page of a game on Windows too, where the shell script before it could not.
   `tools/bit pack` makes a finished game on Linux, macOS and Windows; before it a shell script and a PowerShell one did the same twice. The apps for phones are still made by shell scripts (`tools/mobile`), and `tools/versions.sh` asks for new versions of libraries in shell and awk.
   `bricks.py` goes when somebody paints that picture again.
2. **The readers of `tools/bit add`**: formats move from C++ to Blood one by one. PNG, JPEG, WebP, BMP and TGA have: progressive JPEG is now the same as in libjpeg, which it was not.
   WAV has too, with a writer for Ogg Vorbis: its files have about two thirds of the size of those before, with no more noise.
   glTF, GLB and VRM have: 135 sample files, nearly all of Khronos, give the same shapes, bones and clips as before, and their JPEG pictures are now exactly those of libjpeg. OBJ, STL and PLY have too.
   FLAC and MP3 have: 64 test files of the IETF give exactly the same numbers as before, and those of MPEG the same to a hundred thousandth. The rare kinds of WAV (ADPCM, RIFX) and AIFF have too,
   so `bloodbit-read` knows no sounds and fonts any more. TTF, OTF and HDR have too: 126 fonts and skies give exactly the same files.
   DDS and ZIP files have, so a folder of pictures needs no other program: 452 DDS files of each kind and many sizes give exactly the same pixels, or the same fault. KTX2 without Basis has too. The C++ readers of both stay for textures in FBX files and in packed models.
   EXR has: 2,700 files of each packing, kind of number and many sizes, and 81 pictures of the OpenEXR project give exactly the same numbers as before, and faster (4096x2048 in 0.1 to 1.6 seconds
   in place of 0.8 to 1.9 on a Xeon with 2.3 GHz). Only files packed with HTJ2K go to `bloodbit-read`: that is a whole JPEG 2000 reader (about 5,000 lines) for a packing that OpenEXR has since 2025 and hardly a file uses. DWA has no reader, as before.
   meshopt has: 1,680 packed buffers of all kinds give the same bytes; only directions of 8 bits differ by one step now and then, because the old reader took a rough root of the processor. Three samples of Khronos and four packed ones
   come in faster (0.04 to 0.8 seconds in place of 0.06 to 0.9), files with `KHR_meshopt_compression` and its colours, which had no reader, come in too.
   KTX2 of Basis has, in the two kinds that glTF knows (ETC1S and UASTC): 140 files with random blocks of all kinds and 46 pictures of four Khronos models give the same pixels, and the models come in as fast or faster. The kinds
   that Basis Universal added since (UASTC with light of any strength, XUASTC, XUBC7) go to `bloodbit-read`, no file of glTF may hold them.
   What stays in `bloodbit-read`, and why:
   - **FBX**: `ufbx.c` has 33,000 lines, because each program writes FBX in its own way, and no text says what is right. Mixamo and most shops give FBX, so a fault here meets many makers of games. It is by far the largest reader, and one in Blood gives a player nothing new.
   - **Draco**: about 19,000 lines of C++, with two ways to pack a mesh, seven guesses for the next number, and the forms of old versions. It is rare in files that a maker gets (Blender writes it only when asked), and all of it is needed before the first file comes in.
     It is the next one, if any: its text is public and glTF uses only a part of it.
   - **GIF and PSD**: small, but few games need them, and stb_image has to stay for the pictures in FBX files anyway.
3. **The C between Blood and the libraries**: `sdl.c`, `nri.c` and `sampler.c`. Blood can call SDL itself: the test of the gamepads does it. NRI gives tables of pointers to functions.
   The profiler works inside of a signal, where Blood may not be allowed to run.
   - Done: the gamepads (`packages/window/pads.blood`), with their seats, how they turn, shake and shine. A turn of a game with 18 events of a pad takes 4.6 microseconds (4.1 to 5.2 before, Xeon with 2.3 GHz), and the same movements give exactly the same turns.
     Blood has no variables that outlive a call, so SDL keeps what must stay from one call to the next, as properties. That is good for a few numbers. The wheels, the pens and the glass of a phone keep more, so they wait until the window of the host carries such things itself.
   - Small step: one table of NRI. Blood can call a pointer to a function (`@indirect` in `blood guide ffi`), so `nri.c` could shrink call by call.
4. **Shaders written in Blood itself**: they need help from the language. Today they are GLSL, and the package `glsl` ([engine.md](engine.md#the-compiler-of-shaders)) compiles them.
5. **Vulkan called from Blood, without NRI**: the largest step. It fits together with ray tracing and mesh shaders, which need more of Vulkan than now.
   - Small step: `cube` through it, beside NRI.

What stays: the drivers of the card, the JavaScript that a browser demands (as little as possible), and SDL, because windows, keys and sound on three systems are much work and give a player nothing new.

## Missing, by value for a small game

- **bloodbit without a submodule**: a plain Git dependency in `package.blood`. Today that could give a game two copies of the engine when a package of somebody else names it too. And Clang, which Blood needs to link a game, is still installed by a person.
- **Touch**: the stick and the buttons of `app.touch` work on the web and in the apps for phones. A true phone and true gamepads must still try them.
- **More weight**: the part of a step that one thread still does: the places in the tree, and the pairs and contacts in their order. Bodies, free convex shapes, joints, motors and a step on all threads work, see [`docs/bump.md`](bump.md).
- **Screen readers with a person** ([#174](https://github.com/anything-that-has-blood/bloodbit/issues/174)): NVDA, Narrator and VoiceOver were not tried yet, and what Orca says was only read in its log. A person must also try whether their own commands walk through a menu, press a button, switch a check box, move a slider, write into a field and hear its caret: the code is there, and only programs used it. The CI asks each system for the controls, and presses ([people.md](people.md#screen-readers)).
- **Phones** ([#61](https://github.com/anything-that-has-blood/bloodbit/issues/61)): [apps](platforms.md#phones) for Android ([#90](https://github.com/anything-that-has-blood/bloodbit/issues/90)) and the iPhone ([#91](https://github.com/anything-that-has-blood/bloodbit/issues/91)) come first. `cube` and `coins` run on the Android emulator and in the iPhone simulator with one command (`tools/bit coins phone`), and `pack` makes the apps for both stores with the name, the icon and the version of the game. Menus keep away from the notch, have the size of the system on a dense screen, and open the keyboard ([#93](https://github.com/anything-that-has-blood/bloodbit/issues/93)). A game can shake the phone, share, ask for a review and remind the player ([#97](https://github.com/anything-that-has-blood/bloodbit/issues/97)), and sends its report after a crash by itself ([#95](https://github.com/anything-that-has-blood/bloodbit/issues/95)). `tools/bit GAME store` makes the [pictures for the stores](shipping.md#pictures-for-the-stores) ([#96](https://github.com/anything-that-has-blood/bloodbit/issues/96)). Next: true phones.
- **The web page on a phone**: true phones, limits for memory and heat, and a button for the whole screen that lays the game on its side. Two-dimensional games fit a phone that stands (`Screen.fit`), but `drive` is still a strip there.
- **HDR screens** ([#74](https://github.com/anything-that-has-blood/bloodbit/issues/74)): a picture with more than 8 bits and menus that stay readable. It waits for a person with such a screen.
- **Other shops**: Epic, GOG and consoles have no achievements and no cloud here; only Steam, Apple and Google have ([docs/shipping.md](shipping.md)).

In optional packages, when a game needs it:

- **In two dimensions** ([pixel.md](pixel.md)):
  - soft light (`screen.radiance`) on the graphics card pays only for pictures that are much larger than those of `pixel`: on four threads 480x270 takes 3 to 8 ms, and the light would have to come back, because the game and the walls read it;
  - a step on many threads does not pay: a heap of 3,000 bodies that all move takes 8 ms on one thread, and the [whole space can step beside the picture](pixel.md#limits). With 10,000 it is 41 ms, and threads could share only a part of that, the search for contacts. It waits for a game with so many.

## Worlds that live

For large role-playing games, colonies, cities and factories. **Optional packages**, and the rules of a game stay in the game. The order counts.

- **A whole city builder** ([#77](https://github.com/anything-that-has-blood/bloodbit/issues/77)): [balsa](../examples/balsa/balsa.blood) has all of these together. Left: the time of a full town on a true graphics card.

## Action, films, vehicles

**Optional packages** too, with the [contract for packages](packages.md).

- **Action** ([#70](https://github.com/anything-that-has-blood/bloodbit/issues/70)): blows, weapons that shoot, ledges, climbing, swimming, sliding and cover work ([feats.md](feats.md)). Open: a person must judge how it feels, and fair hits over a network ([#43](https://github.com/anything-that-has-blood/bloodbit/issues/43)).
- **Film scenes** ([#71](https://github.com/anything-that-has-blood/bloodbit/issues/71)): the package is there. Lips follow the sound of a voice, and people find their own way round walls and each other. Left: a person must judge the lips on a face of a human, and how people make room.

## An open world the size of a large city

What stops a game such as Grand Theft Auto VI when all other lists here are done. The first two stop it today, so they come first. The limits were measured in December 2026; the numbers are in the issues.

Core:

- **Work of a game on all threads** ([#78](https://github.com/anything-that-has-blood/bloodbit/issues/78)): jobs, their order, parts, one job on all threads, poses, bones, the places of all nodes in the world, the step of `bump`, also of one large heap, and new ways for a crowd are there, see [jobs.md](jobs.md).
- **Many people near and far** ([#82](https://github.com/anything-that-has-blood/bloodbit/issues/82)): 500 people who all look different share one model ([crowds.md](crowds.md)), only bones that changed go to the card, small ones move less often, near ones have bones only for the shapes that are seen, very far ones share poses, also those of their clothes, and have no bones of their own, and the card picks those that a picture needs. Hair of strands swings and shines ([hair.md](hair.md)). Who is pushed keeps the balance, takes a step, grabs a rail or falls with the hands first ([balance.md](balance.md)).
- **A city that loads in parts** ([#81](https://github.com/anything-that-has-blood/bloodbit/issues/81)): far blocks, rooms, what comes first, a limit for memory, the shadows of the lamps in rooms, and light that stays in its room without one, are there, see [quarters.md](quarters.md).
- **Light for a whole city** ([#83](https://github.com/anything-that-has-blood/bloodbit/issues/83)): 6 and 9 of the large goals. Rays know as much of a large world as fits (`scene.ray_reach`). Thousands of lamps, their dots far away and lamps with a surface are there.

Optional packages:


An example:

- **Downtown** ([#87](https://github.com/anything-that-has-blood/bloodbit/issues/87)): one district as an example that uses all of these together, with the limits that nobody measured yet. [downtown](../examples/downtown/downtown.blood) has them. Left: 60 pictures in a second at 2560 x 1440 on a true graphics card, and long sessions of bots.

## A world the size of a planet

What a game such as Microsoft Flight Simulator needs when all other lists here are done. Aircraft systems, navigation, air traffic, live weather and the map data itself stay in such a game.

Core, because many games use them:

- **Steering wheels, pedals, flight sticks and throttles** ([#104](https://github.com/anything-that-has-blood/bloodbit/issues/104)): `app.lever` reads them, also several for one player, on the desktop and in browsers, the player sets them, and `app.grip` pushes back ([devices.md](devices.md)). Open: a person who tries it with a true wheel, also the force.
- **Wind and gravity for each place** ([#107](https://github.com/anything-that-has-blood/bloodbit/issues/107)): there, with a small planet to walk on ([moonlet](../examples/moonlet/moonlet.blood)). Left: walls do not stop the wind by themselves.
- **A sky with true air** ([#105](https://github.com/anything-that-has-blood/bloodbit/issues/105)): the air, the clouds and the stars work ([sky.md](sky.md)), also in a picture of only rays and in probes. On an RTX 3070 `aloft` takes 2.6 ms. Open: phones.

Optional packages and a tool. They wait until a game needs them:

- **A round world** ([#108](https://github.com/anything-that-has-blood/bloodbit/issues/108)): the package `globe` goes from space to the ground, with seas, lakes, rivers, roads, degrees and bodies, from rules, from true map data and from a server ([globe.md](globe.md)). Left: the roads and rivers of map data in its ground, a picture in place of a forest that is far away, and the times on true cards.
- **Flight** ([#109](https://github.com/anything-that-has-blood/bloodbit/issues/109)): the package `flight` has propellers, jets, gliders and floats, tested beside the books of four aircraft, and [airmail](../examples/airmail/airmail.blood) is a game with it ([flight.md](flight.md)). Open: a person who judges its cases in the sandbox, also with a true stick.
- **True land from map data** ([#110](https://github.com/anything-that-has-blood/bloodbit/issues/110)): `tools/bit maps` has heights, uses of the ground, runways, roads, rails, rivers, houses, also for `layout`, and pictures from above ([maps.md](maps.md)). Also in degrees for a round world. Left: bridges that no map marks.

## Useful for fewer games

Core:

- **Devices** ([#59](https://github.com/anything-that-has-blood/bloodbit/issues/59)): the microphone of phones. A person must still try a true gyroscope and a true pen ([devices.md](devices.md)).

Optional packages:

- **Mods** ([#56](https://github.com/anything-that-has-blood/bloodbit/issues/56)): the Steam Workshop. [Content and safe code](mods.md) are there.
- **Online services** ([#57](https://github.com/anything-that-has-blood/bloodbit/issues/57)): [a direct way](lobby.md#a-direct-way) between two pages is there, and waits for a try between two homes, in Firefox, in Safari and on phones. Friends from a store are [#48](https://github.com/anything-that-has-blood/bloodbit/issues/48). The state of the game over a network is 14 below.
- **Live games** ([#58](https://github.com/anything-that-has-blood/bloodbit/issues/58)): `tally` works ([tally.md](tally.md)). A server checks sales of Apple and Google, and subscriptions of Apple ([till.md](till.md)). Open: a true transaction of either shop, the phone hands its proof to the game (StoreKit 2, the purchase token), subscriptions in the game, and purchases on Steam.

## Next for tarn

[`tarn`](../examples/tarn/tarn.blood) shows all that the engine can do ([the rule](engine.md#rules)). Each of these goes into it when the engine has it, or is only missing there:

- **Lamps in rooms whose light stays behind the walls** ([drawing.md](drawing.md#shadow-pictures-of-lamps-stay)): the torch of the player is the only lamp in Tarn, and it throws no shadow. First decide with a picture whether a shadow that sways with each step is pleasant.
- **A sky with true air** ([sky.md](sky.md)): Tarn has a day, a night and thick fog in colours of its own that hide the end of its land. First decide with a picture whether its blocks look good in true colours.
- **One wind and gravity of a place** ([sky.md](sky.md#wind)): nothing in Tarn hangs, grows or flies for long, only the dust of digging. First decide with a picture whether its leaves of blocks may bend in a shader with `bloodbit.WIND`. Its land has one "down".
- **Cloth, soft bodies, water that flows and smoke** ([matter.md](matter.md)): all in Tarn is made of blocks, and its land is a grid of voxels, not a `bump.Space`. First decide with a picture whether a flag or a cushion looks good beside its blocks, and let `matter.Water` read its ground from a grid of voxels, so that its water runs into a mine.
- **Light from walls outside the picture** (`scene.diffuse_rays`): rays see the colours of its blocks now. First measure on a card what it costs while the land comes and goes, and compare a mine with a torch.
- **Ways over a large land** (`trails`) need somebody who walks far. In Tarn only the player walks, and its blocks change under the feet, so first measure how long a tile of blocks takes.
- **True land** ([maps.md](maps.md)): Tarn is made of blocks and of no true place. `examples/engadin` shows it.
- **A sky with another light** (`Sky.light`): tried with two pictures of the same evening. With a neutral light the grass turned cold and the ground darker, and the warm evening on grass and trees was gone. Tarn keeps the light of its sky.
- **A round world** ([globe.md](globe.md)): the land of Tarn is made of blocks in straight rows, which do not fit on a ball. `examples/landfall` shows it.
- **A town with zones, taxes and services**, as in `balsa`: the villages of `tarn` are made of blocks and nobody rules them.
- **Its village and its far hills in parts** ([quarters.md](quarters.md)): a village of `tarn` has few houses, and all of them are blocks of the world. It fits when a world of blocks can give its far parts as one mesh.
- **Villages from rules** (`layout`) need houses of blocks that a player can break. `layout` knows the height of the ground under streets and houses now, but it makes walls of boxes.
- **Land that loads in parts** ([worlds.md](worlds.md#land-that-loads-in-parts)) is made of heights, and Tarn is made of blocks with caves. Its blocks need tiles of their own before it can lose its rim.
- **Statistics and settings** (`tally`): Tarn has no levels to end. First decide what its maker wants to know, such as when somebody finds the first cave.
- **Local reflection probes** could show caves in polished ore. First choose bounded rooms as the player travels and refresh only the captures affected by digging or a change of light.
- **Muscles, limbs that come off and stains** ([fighting.md](fighting.md)) could let the things of the night fall apart. They are made of blocks and have no bones, so give them bones first.
- **Models from code** (`build.bevelled`, `build.Clay`) could give Tarn its tools and animals. Its look is made of blocks, so first decide with a picture which things may be round.
- **Fog by the distance and ranges**: Tarn hides the end of its land with thick fog already, and `scene.range` or `Thing.beyond` can show simpler plants far away when its pieces of land have a second form.
- **Focused light** needs a small emitter and refracting surfaces. Tarn uses a raster water shader and the extra paths would cost too much on a phone.
- **A look of your own and tracks for a large land** (`land.look`, `land.press`): Tarn is made of voxels and has no `land`. A far land behind its last blocks could use it. Tracks on blocks need squares of a texture for each piece of the voxels.
- **Multiple scattering** changes the balance of sky light and shiny ore. Check Tarn’s material values before enabling it there.
- **Lens glare** dims the source as it spreads. Keep the existing bloom on Tarn’s small glowing blocks until the cave lighting is retuned.
- **Analytic solids** give exact curved edges on small assemblies. Tarn already cuts its terrain into editable triangle meshes.
- **Area emitters** soften shadows indoors. Tarn uses raster lighting and has no ceiling panels.
- **Traced fog** adds shadow rays to the full path tracer. Tarn uses raster lighting and moving terrain.
- **Shell fur** needs a close view of an animal to justify the extra layers in Tarn. Hair of strands ([hair.md](hair.md)) needs a head.
- **Fights** (`feats`) need somebody to fight. Its walker could hang on the ledges of the caves, but Tarn shows no figure, only what its eyes see.
- **A living town** (`bustle`) needs streets. Tarn is an island with one digger.
- **Vehicles** (`rides`), **steering wheels and force** (`app.lever`, `app.grip`) need something to drive. Tarn has nobody who drives or flies.
- **Hemisphere SSAO** should be compared with the existing corner shading on blocks before adding a second layer of darkening.
- **Local mist** can fill a cavern when its bounds are known. The outdoor fog must still cover the whole island.
- **A flashlight bounce** could light a mining lamp when Tarn has a directional torch. Its current torch shines in all directions.
- **Baked lightmaps** suit a future fixed interior. Digging and the moving sun would invalidate a bake of the island.
- **Camera framing** can fit a future overview of the island. Walking keeps the camera at eye level so it cannot back through walls.
- **Hybrid shadows, reflections, diffuse rays and the irradiance cache** need a way to keep only nearby chunks in the ray trees. Check the mesh budget and the cost of rebuilding trees when digging before turning them on for the island.
- **Many lights**: `scene.sampled_lights` for all lamps and for glowing ember and crystal, in place of the nearest 12 lamps without shadows.
- **Ray tracing** and **light from walls** (5 and 4 below): caves that are dark by themselves, sun that comes in through a hole, lamps that colour the rock.
  Rays do not run the shader of its blocks yet (8 below).
  Try `scene.indirect` as a quality option after measuring caves on phones. A lamp behind the player must keep lighting the rock when its wall leaves the picture.
- **Air and water** (9 below): beams of light in the morning fog, water that mirrors the trees and bends light.
- **Shadows and views without a limit** (3 below): a view of more than 200 metres.
- **Already in the engine, not yet in the game**: `scene.occlusion`, `scene.surroundings` for copper and crystal (both are matt blocks now, so first give them a smooth material and look at a cave on a true card), `ways` for creatures that go far (its maps stand on bodies, and Tarn makes those only 2 m round the player; puffs find berries over the blocks themselves),
  models with clips for the creatures.
- **No end** (`World.follow`): the land is an island of 4096 x 4096 blocks now, and its rim, its villages and its saved games know that size.
- **Timber that breaks under its load** (`Paint.strong`): it changes how one builds and mines there, so a person should judge first how far a beam may reach.
- **Fire that spreads**: the package `wreck` breaks models, and the houses of `tarn` are blocks of the land. A fire there must take blocks away one by one.
- **Together over a network** (14 below): build with friends.
- **The game itself**: more creatures.

Known problems of `tarn`:

- **Memory**: about 380 MB at the start and 410 MB after a long way on Linux (it was 510 and 840 MB). The driver of the card has about 200 MB of it, the grid 10 MB. A corner has 36 bytes (it was 60);
  places in whole voxels could make it smaller still. `tools/bit` needs some hundred MB more for the same game, not examined yet.
- **Water** stands still.
- **Not tried yet**: a computer with Windows or macOS, a true phone, and the sounds and the tune by a person who listens.
- **Words from the clipboard** ([menus.md](menus.md#copy-and-paste)): Tarn could give away its land as a line of words and take one in. First decide how a land with all its changes becomes short enough.
- **Shaded pixel art and rock from code** ([stipple.md](stipple.md)): it is for games seen from the side in large pixels. In Tarn it could only paint the icons of the bag.

## Large goals

Each one is a project of its own. They come after the list above; only the first small steps and the choices that keep them possible come
earlier. One rule for all: the game asks for a feature, the engine asks the card at the start, and falls back by itself, unless the game says that it
needs the feature. The API stays the same on all platforms.

What the platforms can do (read in December 2026):

| | Vulkan (Linux, Windows) | macOS through MoltenVK | macOS through KosmicKrisp | Web (WebGPU) |
| --- | --- | --- | --- | --- |
| Compute, storage buffers, indirect draws | yes | yes | yes | yes |
| Many indirect draws with a count from the card | yes, `VK_KHR_draw_indirect_count` | [yes](https://github.com/KhronosGroup/MoltenVK/blob/main/Docs/MoltenVK_Runtime_UserGuide.md) | [yes](https://gitlab.freedesktop.org/mesa/mesa/-/blob/main/docs/features.txt) | no, [still a proposal](https://github.com/gpuweb/gpuweb/issues/2315) |
| Mesh shaders | newer cards, `VK_EXT_mesh_shader` | not in its list | not in its list | no, [an open wish](https://github.com/gpuweb/gpuweb/issues/3015) |
| Ray queries | newer cards, `VK_KHR_ray_query` | not in its list | not in its list | no, [a proposal](https://github.com/gpuweb/gpuweb/issues/11056) |

Metal itself has mesh shaders and ray tracing. To use them, the engine needs the Metal part of NRI in place of Vulkan on macOS. Nobody tried
that here.

**The star to reach: a world with any number of triangles and any number of lights, where light behaves as in nature, and where a game that wants it still runs in a browser.**

### Shapes without a limit

1. What stands behind something is not drawn: done, see [drawing.md](drawing.md).
2. Virtual geometry: done, see [drawing.md](drawing.md). Open: parts of a mesh that load while the game runs.
3. **Pictures and shadows without a limit** ([#40](https://github.com/anything-that-has-blood/bloodbit/issues/40)) (virtual textures, virtual shadow maps).
   - Shadows of the sun are there: `pages: true` of `scene.sun`, see [pages.md](pages.md). Still open: their time on a true card, a sun that moves in each picture, things that bend in the wind, a second camera, and browsers.
   - Pictures larger than the card are there: the package `vast`, see [vast.md](vast.md). Still open: a true card, phones, a file that a page reads from its server, bumps and roughness beside the colour, and the pictures of ordinary materials, which are on the card as a whole.
   - First: 1. Loading while the game runs is there.

### Light as in nature

The ordinary renderer can add one bounce from visible walls to the sky and environment light. The separate path tracer already follows light between walls. Use it as a reference for steps 4 to 7.

4. **Light from walls** (global illumination, [#162](https://github.com/anything-that-has-blood/bloodbit/issues/162)): a red wall makes the floor beside it red, and a room is bright from one window.
   - Gives: light that comes back from walls, without baking.
   - There on all systems: `scene.indirect` for visible walls, `scene.diffuse_rays` and `scene.irradiance_cache` also for those outside the picture, with rays of the card or with a lattice of probes (`packages/render/lattice.blood`). The probes were tried on a Mac: 0.3 ms of an M4 Pro while things move ([api.md](api.md)).
   - Still open: the time of the probes on a card of a PC, and in Chrome.
   - Next: the dark line where a small thing stands on the floor, which the probes are too far apart for. The depth in the picture could give it.
   - Another way to try: [radiance cascades on surfaces](https://aevyrie.github.io/surface-cascades/), which run in a browser without cards for rays. In two dimensions they work already (`packages/pixel/cascade.blood`).
5. **Ray queries for moving objects and raster shadows** ([#163](https://github.com/anything-that-has-blood/bloodbit/issues/163)).
   - The path tracer has one structure for each mesh and one over the copies, with cards for rays and without. A move writes only the copies that changed.
   - The card moves the triangles of models with bones by itself. The sun and all lamps have ray shadows in the raster renderer (`scene.hybrid`), and the tree of a mesh that `scene.reshape` changes in each picture changes in place.
   - A large world is there as far as it fits, with simpler shapes far away, and parts of it come and go with the camera (`scene.ray_reach`).
   - On an RTX 3070 ray shadows of all lamps add 1.1 ms in `city` at night and 1.8 ms in `neon`, and a tree in place takes a quarter of the time of a new one.
   - Still open: the noise of the shadows of lamps in motion, ray shadows on glass, and far bodies with bones, which keep all their triangles.
6. **Any number of lights with shadows** ([#83](https://github.com/anything-that-has-blood/bloodbit/issues/83)). Lamps with a surface (windows, tubes, screens) are there: `scene.panel` and `scene.tube`. The ordinary path has 64 lights, or 4,096 by cells of the picture with `scene.many_lamps`, and 24 shadow pictures for the most important ones, or 48 with `scene.lamp_pictures`. They [stay while nothing moves](drawing.md#shadow-pictures-of-lamps-stay), so the limit is their room and no longer their time. A lamp in a house that gets none [keeps its light in its room](drawing.md#lamps-that-know-their-room). The sampled path adds 256 diffuse point lights. With ray queries (`scene.hybrid`) all lamps have shadows from rays.
   - How: each pixel tries a few lights by chance and learns from its neighbours and from the last frame (ReSTIR, [MegaLights](https://dev.epicgames.com/documentation/unreal-engine/megalights-in-unreal-engine)).
   - First: 5 and 7.
   - Still open: the time of the card for the 1,700 lamps of `city` at night.
7. **A filter against noise.** Steps 5, 6 and 8 have few rays for each pixel, so the raw picture is full of dots. The filter uses motion, depth and normals, which the renderer has.
   - The CPU example uses initial weighted sampling from [ReSTIR](https://research.nvidia.com/labs/rtr/publication/bitterli2020spatiotemporal/) and spatial filtering inspired by [SVGF](https://research.nvidia.com/labs/rtr/publication/schied2017spatiotemporal/). The GPU path reprojects lamp choices and diffuse light and rejects history by surface depth and normal. With ray queries a pixel also asks three neighbours which lamp they chose, and the shadows know what lies outside of the picture. Still open is specular light reuse. The path tracer also follows each thing and the camera, and its filter is as wide as the noise that is left; mirrors and glass keep few pictures, so they have noise while something moves.
   - References for the GPU passes include [web-gi’s temporal resampling](https://github.com/nemolize/web-gi/blob/HEAD/src/gi/shaders/restir-di.wgsl) and [WebGPU temporal denoisers](https://pmndrs.github.io/denoiser/docs/guides/realtime-denoisers).
   - The filters of NVIDIA ([NRD](https://github.com/NVIDIA-RTX/NRD)) and its [RTXDI](https://github.com/NVIDIA-RTX/RTXDI) have a licence of their own, not an open one. So we write ours from the published papers.
8. **Path tracing for moving games** ([#164](https://github.com/anything-that-has-blood/bloodbit/issues/164)): the portable tracer already follows rays from the eye through glass and mirrors and between coloured walls.
   - It reads the pictures of the standard material, colours of corners, holes and a picture of the sky.
   - Models play their clips in it, smooth mirrors, mirrors in mirrors, windows, glass that bends the light and metal with a `roughness` up to 0.5 follow what they show, and blocks of voxels have their colours. Still open: a little flicker on the rim of round glass, and shaders of a game beyond that.
   - Without ray queries `rays` takes 11 ms of an M4 Pro at 800×450 while a ball rolls, 9.3 of them for "trace rays".
   - Compare the light of a moving room with the same room seen from a fixed camera after many frames.
9. **Air, water and skin** ([#83](https://github.com/anything-that-has-blood/bloodbit/issues/83)): beams of light in fog, clouds (those to fly through are [#105](https://github.com/anything-that-has-blood/bloodbit/issues/105)), waves that bend and focus light, glass that bends it, skin, leaves and wax that let it through, hair.
   - First: single steps are possible at once, beams from the sun before all. The exact picture of 8 says how near they are.
   - There are leaves, paper, skin and wax that let light through (`through`, `through_depth`), wet ground with puddles (`scene.wet`), fur, and hair of strands. The path tracer knows both. Still open: light that spreads sideways in skin, so that pores and small bumps get soft.

#### Rendering work by example

Use the same room and camera for each comparison. Measure time on the card and memory on Vulkan and WebGPU. Where a feature needs ray queries, show the cheaper path too.

- [Afterlight](https://developers.openai.com/blog/building-afterlight-with-astra) — sky and distant clouds [#105](https://github.com/anything-that-has-blood/bloodbit/issues/105).

### Sharp and smooth

10. Fewer pixels, made as large as the window: done with FSR 1, a way of our own and DLSS, see [drawing.md](drawing.md). Check the opt-in Windows DLSS build and resize on RTX hardware [#147](https://github.com/anything-that-has-blood/bloodbit/issues/147).

### Worlds

11. **More for entities** ([ecs.md](ecs.md)): entities as parents of nodes, and drawing between two fixed steps.
12. **Matter that moves** ([#42](https://github.com/anything-that-has-blood/bloodbit/issues/42)): cloth, soft bodies, water that flows, things that break and smoke are there ([matter.md](matter.md)). A cloth stops heavy and fast things and lets them through only where it tears, and lies on itself with `folds`.
    - Next: what a level with water still lacks: whirls behind pillars, water under a bridge that is its own ground, and a true jet; and the step of the water on all threads, when a game needs more than 64 x 64 m of it.
13. **A server for a game over a network.** ([#43](https://github.com/anything-that-has-blood/bloodbit/issues/43), in the optional packages `peers` and `realm`) Built late, but nothing before it may make it impossible.
    The first way is there: players who send only their input, see [peers.md](peers.md). The CI compares the state of three games after 10,000 turns on all systems.
    - Gives: the server holds the state and sends each player what they may see (many players, secrets, worlds that stay).
    The second one too: a server that decides, see [realm.md](realm.md). It was tried on one computer, with 40 players over sockets.
    - Next: a try between two computers over a true network, on Windows and behind a proxy; then rooms and accounts ([#57](https://github.com/anything-that-has-blood/bloodbit/issues/57)).
    - Platforms: all; a browser cannot open plain UDP. [A WebSocket](realm.md#the-way-of-the-lines) carries the lines.
    - Until then a game can use the `http` package of Blood, for example for a list of best scores.

### Beyond

Not decided yet:

- **A factory for assets**: `tools/bit make "a rusty robot, 1.8 m" --onto hero` asks a service or a local model, then repairs size, front, ground, triangles, limbs, clips and body, and shows four pictures in the light of the game. One file holds the style of the game, and each new thing is measured against it. Services cost money and need a key, and Steam asks what was generated.
- **Worlds with proof**: land, rivers, towns and plants from rules and a seed, loaded in parts. A rule can demand something, such as three ways into the castle, one of them hidden. The engine makes worlds until `ways` and the bots agree.
- **Characters that think**: first plans and habits as plain data, and `why guard` tells the reason. Then a small local model for speech. Its answers go onto the tape like a key, so the game still repeats, and no turn waits for it.
- **A painter on top**: a video model such as [Matrix-Game 4.0](https://arxiv.org/abs/2610.27999) paints over the simple shapes of the engine, which holds the rules. We have depth, normals and motion of each pixel. Too heavy for players today, so only an experiment.

## Later

- **A port to a true console**. Keep the way open by the [rules in engine.md](engine.md#ready-for-phones-and-consoles). Each needs a contract with its maker and a target in Blood.
- **Tests of macOS at home** ([#29](https://github.com/anything-that-has-blood/bloodbit/issues/29)). It works on a true Mac, and the CI tests it.

## Not planned

- An editor, or any window that changes files. [The sandbox](sandbox.md) only shows and asks.
- Virtual reality, node-based materials.
- The many old and special loaders and materials of three.js.
