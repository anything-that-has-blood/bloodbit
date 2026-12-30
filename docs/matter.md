# Matter that moves

The optional package `matter` has what has no fixed form: cloth, and soft bodies that keep their volume. They meet the bodies of a [`bump.Space`](bump.md), push them and are pushed.
All of it runs on the processor and gives the same numbers on each system, on each number of threads and after a save, so the rules of a game may use it.

```blood
struct Yard { space: bump.Space = bump.Space {}, stuff: matter.Stuff = matter.Stuff {}, skins: Vec<matter.Skin> = [], beat: bloodbit.Steady = bloodbit.Steady {} }

let flag = me.stuff.cloth(matter.Cloth { across: 2.4, down: 1.6 }, geo.place(1.2, 5.0, 0.0))
me.stuff.hang_side(flag, .Left)
let cushion = me.stuff.soft(matter.Form.block(geo.vec3(0.8, 0.3, 0.8)), matter.Soft { heavy: 4.0 }, geo.place(3.0, 1.0, 0.0))
for lump in me.stuff.all() { me.skins.push(matter.Skin.new(mut app.scene, me.stuff, lump, bloodbit.Standard { colour: 0xc8452f, both_sides: true })) }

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
| `tears` | newtons that tear a piece one metre wide. 0 never |
| `thick`, `grip` | how far it stays away from what it lies on, and how much it holds there |

- **It hangs** where you say: `stuff.hang(lump, near)` holds one grain, `hang_side(lump, .Top)` a whole side, `tie` and `tie_side` hold it on a body and pull at the body. Each gives a `Hook`: `move_hook(hook, to)` takes it along, as a hand does, and `let_go(hook)` ends it.
- **It feels `scene.wind`** with its gusts, draughts and calm places. The air pushes each triangle by the way that it faces, so a flag stands in a strong wind, flaps, and hangs down in a calm.
- **It tears** along the threads that are drawn too hard. `stuff.rips` has the places of the last step, for a sound; `stuff.hole(lump, at, radius)` is a shot or a burn.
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
| Twelve cushions on each other | 2,208 | 13,176 | 5.4 |
| 24 flags and 24 cushions apart | 14,616 | 81,648 | 17 |

Pieces that sleep need nothing. With `cell: 0.15` a flag of this size is still good from 10 metres away and needs less than half.

## What it does not do

- A cloth does not touch itself, so a very loose one can pass through its own folds.
- Walkers and the lines of `bump.Space` do not see pieces. Use `stuff.ray`, and let a body without weight follow the player with `space.put`: it pushes cloth and cushions away.
- A body that is smaller than half of `cell` can fall through: take a smaller `cell` for stones and coins.
