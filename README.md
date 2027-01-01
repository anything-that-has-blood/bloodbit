# <img src="packages/bit/site/drop.svg" height="32" alt=""> bloodbit

[![Linux and Windows](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check.yml/badge.svg?branch=main)](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check.yml)
[![macOS](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check-macos.yml/badge.svg?branch=main)](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check-macos.yml)
[![Site](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/site.yml/badge.svg?branch=main)](https://anything-that-has-blood.github.io/bloodbit/)
[![Tests](https://img.shields.io/endpoint?url=https://anything-that-has-blood.github.io/bloodbit/tests.json)](https://github.com/anything-that-has-blood/bloodbit/actions/workflows/check.yml)
[![Examples](https://img.shields.io/endpoint?url=https://anything-that-has-blood.github.io/bloodbit/examples.json)](https://anything-that-has-blood.github.io/bloodbit/examples/)
[![Blood 0.0.27](https://img.shields.io/badge/Blood-0.0.27-b81937)](https://github.com/anomalyco/blood)
[![MIT licence](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)

A game engine for 3D and 2D, made for agents and written in [Blood](https://blood-lang.org). Tell an agent what game you want: it writes the game, plays it, looks at the picture and repairs what is wrong. There is no editor, only code, text and pictures.

## Games to play in your browser

| [![A mech fires a rocket at an alien in wet ruins](docs/shots/temple.png)](https://anything-that-has-blood.github.io/bloodbit/temple/) | [![A meteor hits the towers of a city by a river](docs/shots/mayor.png)](https://anything-that-has-blood.github.io/bloodbit/mayor/) |
| :-- | :-- |
| [**Forgotten Temple**](https://anything-that-has-blood.github.io/bloodbit/temple/): fight more and more aliens, take gems and choose new weapons | [**mayor**](https://anything-that-has-blood.github.io/bloodbit/mayor/): build a city, then let a meteor, an earthquake or a tornado break it |
| [![A brick house full of holes, a van, and a water tower that falls](docs/pictures/breach.png)](https://anything-that-has-blood.github.io/bloodbit/breach/) | [![A land of blocks with red trees](docs/pictures/tarn.png)](https://anything-that-has-blood.github.io/bloodbit/tarn/) |
| [breach](https://anything-that-has-blood.github.io/bloodbit/breach/): shoot the house, and what loses its hold falls | [tarn](https://anything-that-has-blood.github.io/bloodbit/tarn/): dig, build, and survive the night |
| [![A small figure of pixels above a cave](docs/pictures/underbough.png)](https://anything-that-has-blood.github.io/bloodbit/underbough/) | [![A walker with a lantern in falling leaves](docs/pictures/stroll.png)](https://anything-that-has-blood.github.io/bloodbit/stroll/) |
| [underbough](https://anything-that-has-blood.github.io/bloodbit/underbough/): caves below an old tree | [stroll](https://anything-that-has-blood.github.io/bloodbit/stroll/): 10,000 leaves and one lantern |

[All examples](https://anything-that-has-blood.github.io/bloodbit/examples/).

## What it has

| Part | What is there |
| --- | --- |
| **Light** | [path tracing](https://anything-that-has-blood.github.io/bloodbit/rays/), [global illumination](https://anything-that-has-blood.github.io/bloodbit/bounce/), [reflection probes](https://anything-that-has-blood.github.io/bloodbit/gallery/), [baked lightmaps](https://anything-that-has-blood.github.io/bloodbit/atrium/), [hundreds of lights](https://anything-that-has-blood.github.io/bloodbit/relight/) |
| **Picture** | Vulkan and WebGPU, PBR materials, [your own shaders](https://anything-that-has-blood.github.io/bloodbit/shore/), [bloom and fog](https://anything-that-has-blood.github.io/bloodbit/mist/), [depth of field](https://anything-that-has-blood.github.io/bloodbit/studio/), [upscaling](docs/drawing.md#fewer-pixels) |
| **Large scenes** | [GPU-driven drawing](docs/drawing.md), levels of detail, [meshes with millions of triangles](https://anything-that-has-blood.github.io/bloodbit/rocks/), [terrain](docs/land.md) |
| **ECS and threads** | [entities in tight arrays](docs/ecs.md), [a job system](docs/jobs.md) |
| **Physics** | [rigid bodies, joints, characters](docs/bump.md), [cloth, soft bodies and flowing water](docs/matter.md), [2D physics](docs/pixel.md), [falling sand and water in 2D](docs/grit.md), [voxels that break](docs/voxel.md), [destruction and fire](docs/wreck.md), [cars, aeroplanes and boats](docs/rides.md), [true flight](docs/flight.md), [fights and climbing](docs/feats.md) |
| **Multiplayer** | [rollback](docs/peers.md) for 2 to 8 players, [a server that decides](docs/realm.md) for many and for secrets, [rooms with a code, messages and voice](docs/lobby.md) |
| **Animation** | skeletons, blending, inverse kinematics, [retargeting](docs/assets.md#clips-for-another-skeleton), tweens |
| **World and AI** | [pathfinding and crowds](docs/ways.md), [people with a day](docs/folk.md), [guards who search](docs/hunt.md), [a city builder](https://anything-that-has-blood.github.io/bloodbit/balsa/), [a living city](https://anything-that-has-blood.github.io/bloodbit/downtown/), [quests and dialogue](docs/story.md), [film scenes as text](docs/cutscene.md), [abilities and loot](docs/rules.md), [saves](docs/saving.md) |
| **2D** | [pixel art and tile maps](docs/pixel.md), [sprites and parallax](docs/drawn.md), [shaded art and rock from code](docs/stipple.md), [Tiled and LDtk](docs/building.md#levels-from-tiled-and-ldtk) |
| **Sound and menus** | [3D sound](docs/sound.md), [menus](docs/menus.md), keys, gamepad and touch, [languages and screen reader](docs/people.md) |
| **Assets** | [glTF, FBX, OBJ, Blender](docs/assets.md), [sprites](docs/sprites.md), [models](docs/meshes.md) and [sounds](docs/foley.md) from words or pictures |
| **For agents** | [play, look, measure and test with one command](docs/games.md#the-loop), hot reload, [record and replay](docs/judge.md#time-back-to-the-cause-several-ways-old-tapes) |

[Speed and size](docs/measures.md) has the numbers, also beside three.js and Godot. [The roadmap](docs/roadmap.md) says what is missing.

## A whole game

```rust
namespace cube

struct Cube { cube: bloodbit.Node }

impl bloodbit.Game for Cube {
    fn start(mut app: bloodbit.App) -> Cube {
        app.orbit(distance: 5.0, target: .{ y: 0.8 })
        app.scene.sun()
        app.scene.plane(12.0, 12.0, colour: 0xced4da)
        Cube { cube: app.scene.box(1.0, 1.0, 1.0, colour: 0xe8590c, roughness: 0.35, at: .{ y: 1.0 }) }
    }

    fn turn(mut me: Cube, mut app: bloodbit.App) { app.scene.turn_by(me.cube, y: app.seconds) }
}

pub fn main() -> u8 needs { std.sys.Host } { provide { std.Unsafe, bloodbit.Machine } { bloodbit.play<Cube>() } }
```

This is [examples/cube/cube.blood](examples/cube/cube.blood): [an orange cube that turns](https://anything-that-has-blood.github.io/bloodbit/cube/). `start` builds the scene, and `turn` comes before each frame.

## Make a game

Say this to your agent:

> Set up bloodbit from github.com/anything-that-has-blood/bloodbit and make a game with me.

Or do it yourself: [get started](docs/start.md), then [make a game](docs/games.md). Read the documentation at **https://anything-that-has-blood.github.io/bloodbit/docs/**.

## Status

bloodbit is not 1.0 yet, and Blood is pre-alpha: calls can still change. The same game runs on Linux, macOS, Windows and in the browser, see [the platforms](docs/platforms.md).

## Work on bloodbit

People and agents begin in [AGENTS.md](AGENTS.md).

## Licence

[MIT](LICENSE). Your game can have any licence. Some parts are the work of others and keep their licences: give [THIRD_PARTY.md](THIRD_PARTY.md) and [LICENSE](LICENSE) to the players with your game.
