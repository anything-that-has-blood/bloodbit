# Matter that moves

The optional package `matter` has what has no fixed form: [cloth](#cloth), [soft bodies](#soft-bodies) that keep their volume, [water that flows](#water-that-flows), [bodies that break anywhere](#things-that-break-anywhere) and [smoke that goes round things](#smoke-that-goes-round-things). All of them meet the bodies of a [`bump.Space`](bump.md).
[dyeworks](../examples/dyeworks/dyeworks.blood) has all of them in one yard, and `tools/bit dyeworks.cases open` shows each kind alone.

![The yard of a dyer](pictures/dyeworks.png)

No true card compared this picture yet.

All of it runs on the processor and gives the same numbers on each system, on each number of threads and after a save, so the rules of a game may use it. Only the smoke is for the eye alone.

```blood
struct Yard { space: bump.Space = bump.Space {}, stuff: matter.Stuff = matter.Stuff {}, skins: Vec<matter.Skin> = [], beat: bloodbit.Steady = bloodbit.Steady {} }

let flag = me.stuff.cloth(matter.Cloth { across: 2.4, down: 1.6 }, geo.place(1.2, 5.0, 0.0))
me.stuff.hang_side(flag, .Left)
let cushion = me.stuff.soft(matter.Form.block(geo.vec3(0.8, 0.3, 0.8)), matter.Soft { heavy: 4.0 }, geo.place(3.0, 1.0, 0.0))
for lump in me.stuff.all() { me.skins.push(matter.Skin.new(mut app.scene, me.stuff, lump, colour: 0xc8452f, both_sides: true)) }

fn bodies(mut me: Yard, mut app: bloodbit.App, step: |mut bump.Space, f32| -> ()) {
    for _ in 0..me.beat.steps(app.seconds) { step(mut me.space, me.beat.each); me.stuff.step(mut me.space, app.scene.wind, me.beat.each) }
    for skin in mut me.skins { skin.show(mut app.scene, me.stuff) }
}
```

- **The step of `stuff` comes after the step of `space`**, with the same seconds. A step of 1/60 to 1/120 of a second is good for both.
- `Stuff` is `papers.Kept`: a saved game goes on exactly the same. A `Skin` belongs to the picture: make it again after a load.
- A piece that rests for half a second sleeps and costs nothing. A body that touches it, a wind or `stuff.wake(lump)` wakes it.
- `stuff.at`, `turn`, `speed`, `weight`, `volume`, `grains` and `ray` tell the rules what is there. `stuff.push(lump, hard, at, reach: 0.4)` is a hit or a hand, in kilograms times metres a second.
- `layer` and `meets` are those of `bump`.

## Cloth

| `matter.Cloth` | |
| --- | --- |
| `across`, `down`, `cell` | its size, and the way between two grains. Half of `cell` needs four times the work |
| `heavy` | kilograms for each square metre: 0.05 silk, 0.2 a flag, 0.6 a sail, 3 a rug |
| `stiff` | how hard it is to fold, from 0 for silk to 1 for leather |
| `tears` | newtons that tear a piece one metre wide: 100 old linen, 2,500 a new flag. 0 never |
| `folds` | lies on itself where it folds: for a blanket, a sail that is taken in, a cloth that falls in a heap. Without it, layers lie in each other |
| `thick`, `grip` | how far it stays away from what it lies on, and how much it holds there |

- **It hangs** where you say: `stuff.hang(lump, near)` holds one grain, `hang_side(lump, .Top)` a whole side, `tie` and `tie_side` hold it on a body and pull at the body. Each gives a `Hook`: `move_hook(hook, to)` takes it along, as a hand does, and `let_go(hook)` ends it.
- **It feels `scene.wind`** with its gusts, draughts and calm places. The air pushes each triangle by the way that it faces, so a flag stands in a strong wind, flaps, and hangs down in a calm.
- **It stops what flies into it**: a stone, a crate or a hull of any weight goes as far as the threads and the hooks let it, takes the cloth along in a cone, and stays on its side. A cloth with `tears` lets it through only where its threads tear.
- **It tears** along the threads that are drawn too hard: a load, a storm, or a stone that flies through. `stuff.rips` has the places of the last step, for a sound; `stuff.hole(lump, at, radius)` is a shot or a burn.
- **Any form**: `stuff.sheet(cloth, points, corners, at)` makes a cloth of your own triangles.
- For the clothes of a figure take [`scene.drape`](rigging.md#a-face-hands-and-a-coat): it moves bones, costs much less and works for a crowd.

## Soft bodies

`matter.Form.block(size, round, cell)` and `Form.ball(radius, cell)` are ready forms, `Form.of(points, corners)` takes any closed mesh. They stack, carry bodies, are pushed, and go back into their form.

| `matter.Soft` | |
| --- | --- |
| `heavy` | kilograms of all of it |
| `firm` | how often in a second it swings back: 1 is jelly, 3 a cushion, 8 a tyre |
| `wobble` | how long it goes on swinging, from 0 for dough to 1 for jelly |

## How it works

A piece is a skin of grains with weight. Each step of the game has 8 small ones, and in each of them the links, the ties, the volume and what is touched are put right once, as positions with compliance.
This way stays stable at the step of a game with any load, and cloth and soft bodies share it: a soft body is a closed cloth whose volume and form pull it back.
Pieces that touch each other or the same body are one isle. Isles do not know of each other, so `stuff.step_wide`, which needs threads (`std.tasks.Tasks`), gives the same numbers as `stuff.step`.

The best of 200 steps on an Intel Xeon with 2.3 GHz, one thread, while the computer was busy with other work:

| | Grains | Links | Milliseconds for a step |
| --- | --- | --- | --- |
| A flag of 2.4 x 1.6 m in the wind, `cell` 0.1 | 425 | 2,304 | 0.5 |
| The same, `cell` 0.06 | 1,148 | 6,480 | 1.5 |
| The first one, over a crate | 425 | 2,304 | 0.6 |
| Twelve cushions on each other | 2,208 | 13,176 | 5.6 |
| 24 flags and 24 cushions apart | 14,616 | 81,648 | 20 |

Pieces that sleep need nothing. With `cell: 0.15` a flag of this size is still good from 10 metres away and needs less than half.

**A heavy thing that hits a light cloth** gets more than that. A round hands a push on by one thread, and a stone of 2.5 kg weighs 2,000 times as much as a grain, so it drew the threads near it to three times their length and more before the hooks felt it, and then slipped between them.
So the way through the cloth from the place of the hit to each grain and to each hook is measured once in each small step: a grain that is farther behind than that way is long comes along, the stone pays for it with its speed, and it stops where the hooks hold the cloth.
A stone that would go past half of its size in a small step gets up to four times as many of them. This begins when a body goes farther than its size in a step, or when its weight in grains times its way is more than the rounds can hold. All else is solved as before.
While it catches a stone of 2.5 kg at 14 m/s, a cloth of 425 grains needs 3.5 ms for a step, and it needed 4.2 ms when the stone slipped through; a flag in the wind needs 0.6 ms (`blood bench packages/matter`, a Mac with a load of 9, where the same code differs by a quarter from run to run).

**A cloth that lies on itself** (`folds: true`) looks in each step for its own triangles near each grain, and for threads that lie across each other where no grain is near. What is near in the cloth as it was cut does not count.
When a grain goes elsewhere than its speed said, it looks again in the same step: a cloth that falls on the ground crumples within one. A cloth without `folds` pays nothing for it and keeps its numbers to the last bit. That is why it is off at first.

| 425 grains, milliseconds for a step | Without `folds` | With it |
| --- | --- | --- |
| In a heap on the ground, kept awake | 0.7 | 2.0 |
| A flag in a wind of 8 m/s | 0.8 | 4.6 |

(One thread of an Apple M4 Pro with a load of 9 to 12, `blood bench packages/matter`.) A heap that sleeps needs nothing. Leave it off for flags and curtains, whose grains change their way all the time.

## Water that flows

```blood
let water = matter.Water.over(me.space, geo.Room { at: geo.place(-8.0, 0.0, -6.0), size: geo.vec3(16.0, 4.0, 12.0) }, 0.25)
water.springs.push(matter.Spring { at: geo.place(-7.0, 3.0, 0.0), much: 0.3 })
me.face = matter.Surface.new(mut app.scene, water, app.scene.shader(matter.look(0x2a6a63, 2.2)))

me.water.step(mut me.space, me.beat.each)      // after the step of the space
me.water.carry(mut me.stuff, me.beat.each)     // cushions and cloths swim too
me.face.show(mut app.scene, me.water)          // once for each picture
```

`Water.over` looks down at the bodies without weight in its room: they are its ground and its walls. From there the water runs down by itself, fills a basin, goes over its edge, and comes to rest.

- **It carries bodies.** Each one gets the weight of the water that it takes the place of, at the place where that is, so a light box floats, turns its broad side down, and a stone sinks. The flow takes them along, and a body that falls in makes a ring of waves.
- **A gate, a dam, a hole in the wall**: move or take away the body, then `water.read_ground(space, room)` for the part that changed. What is above the new ground runs on. A gate that hangs above the water is no ground.
- **How much**: `fill(level, room)` once, `pour(at, much)` in cubic metres, `springs` in cubic metres a second. A spring with less than 0 is a drain.
- **The edge of the room** is a wall. `water.open = matter.Edges.ALL`, or one side of it, lets the water run out there.
- **For the rules**: `level(at)`, `deep(at)`, `under(at)` for how far a place is below the water, `flow(at)`, `volume()`, and `splashes` of the last step for a sound.
- Its picture follows the ground, foams where it is fast and is clear where it is flat. Any shader of your own can take the place of `matter.look`: `UV` is the stream in metres a second and `UV2.x` the foam, from 0 to 1.

**Why a height for each square and not particles**: games need rivers, basins, locks and floods most, over a whole level and for all of the time. A height field keeps its volume to the last litre, costs the same for deep and for flat water, sleeps when it rests, and gives a smooth surface without more work. A bucket of particles needs some ten thousands of them, their number grows with the volume, and their surface must be found again for each picture. Drops, a jet and a glass that is poured out need particles: take [those for the eye](api.md) for them.

Its limits come from that: one surface at each place, so no water under water or under a bridge that is part of its ground (give the bridge a layer of its own and leave it out with `layers`), no wave that breaks, and no whirl behind a pillar. A wall must be at least one square thick.

On the processor of the table below, one thread: 32 x 32 m with 16,384 wet squares of 0.25 m need 0.50 ms for a step, and 0.53 ms with 30 bodies that float in it. Still water needs nothing.

## Things that break anywhere

```blood
for knock in me.space.knocks {
    if knock.one != me.jar || knock.hard < 7.0 { continue }
    for shard in matter.shatter(mut me.space, me.jar, knock.at, pieces: 10, hollow: 0.02) { me.show(mut app.scene, shard) }
}
```

`matter.shatter` cuts a box or a hull into hulls round the place where it was hit: small pieces there, large ones far away. The pieces have the weight of the whole, go on with its speed and turning, and break again when you ask for it. Each `Shard` has its `body` and its `mesh`.

| `matter.Break` | |
| --- | --- |
| `pieces` | how many at most |
| `near` | how much smaller they are where it was hit, from 0 to 1 |
| `hollow` | the thickness of the wall, for a jar, a vase or a barrel; 0 is solid |
| `bursts` | how fast they fly apart, in metres a second |
| `seed` | another number gives other pieces |

The corners of a broken face have 1 in `UV2.x`, so a shader can give them the colour of the inside. Twelve pieces need 1.0 ms, 24 need 4.7 ms and 48 need 16 ms, once.
For houses that fall and burn take [`wreck`](wreck.md), for a land that a player digs [`voxel`](voxel.md).
A body with a hollow form, an arch for example, is a group of hulls: break each of them alone. Throw stones with `quick: true`: a stone at 60 m/s that is not quick passes three of four jars without a knock.

## Smoke that goes round things

```blood
let smoke = matter.Smoke {}
smoke.chimneys.push(matter.Chimney { at: geo.place(0.0, 1.0, 0.0), rate: 14.0 })
let plume = matter.Plume.new(mut app.scene, 0xf4f1ec)

smoke.step(me.space, app.scene.wind, app.seconds)
plume.show(mut app.scene, smoke)
```

Each puff rises, takes on the wind of its place, and slides along the bodies in its way: under a ceiling it spreads and comes out at the edge. 500 puffs under a board need 0.08 ms. It is no fluid of its own: the puffs do not push each other, so a closed room does not fill from above.
Fire, sparks, dust and smoke in the open are cheaper as [particles](api.md), which the card moves.

## What it does not do

- Folds are not perfect: of 120 cloths of all kinds that fell from 1 to 4 m in a heap, 4 had one or two threads that went through a layer; without `folds` it was 74. Layers keep at least 0.3 of `cell` between them, so a thin cloth in many layers needs a small `cell`.
- Some heaps in which many layers press each other tremble a little and do not sleep: 27 of those 120 after five seconds of calm, and 20 without `folds`.
- Walkers and the lines of `bump.Space` do not see pieces. Use `stuff.ray`, and let a body without weight follow the player with `space.put`: it pushes cloth and cushions away.
- A box of more than 20 kg at more than 20 m/s can still come through silk (0.05 kg for each square metre). Of 1,600 throws by chance, with 0.1 to 50 kg and 1 to 35 m/s at cloths of all kinds, 4 did, and 2 stones of 8 cm at 27 m/s went through a cloth with `cell` 0.13. Before `matter` caught them it was 156. Give silk `tears`.
- A body that is smaller than half of `cell` can fall through: take a smaller `cell` for stones and coins.
