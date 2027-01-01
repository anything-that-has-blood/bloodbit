# Bodies, weight, casts and walkers (package `bump`)

`app.pick()` and `scene.cast(ray)` find nodes. For things that stop each other use a `bump.Space`: this page has the whole API, and
`examples/court` is a game with it. `scene.body(node, mut space)` makes a body from the triangles of a node, `space.ray` and `space.sweep` ask what
is on the way, and `bump.Walker` is a character that climbs steps and slides along walls (`Walk.step` for first person).
For paths and crowds that find their way use `ways`: [ways.md](ways.md).
With `heavy: 20.0` a body falls, rests and pushes: call `space.step(app.seconds)` in each turn. `examples/tower` has joints and a motor.
In two dimensions the same is a `flat.Space`: [pixel.md](pixel.md).

## How to use it

```blood
let space = bump.Space {}
let ball = space.add(bump.Shape.Ball { radius: 0.5 }, at)                                   // also Box { size }, Capsule { radius, height }
let crate = space.add(bump.Shape.Box { size }, at, turn: turn, layer: 2, tag: 7)            // layers are bits, the tag is a number of your own
let hill = space.add(space.land(heights, 129, 1.0), at)                                     // a map of heights with 129 in a row, 1 m apart; see land.md
let rock = app.scene.body(node, mut space)                                                  // the triangles of a node and of all below it
let stone = app.scene.stone(node, mut space, 40.0)                                         // the smallest convex shape round them, with a weight: it falls, see "Free convex shapes"
space.move_to(ball, at); space.put(rock, at, turn); space.remove(crate)

if space.ray(from_, way) is .Some(hit) { hit.body; hit.at; hit.normal; hit.distance }       // `way` is also the length
if space.sweep(shape, at, way, but: ball, layers: 1 | 4) is .Some(hit) { ... }              // how far a shape can go
if space.swing(blade, before, now, turn_now, turn: turn_before) is .Some(met) { met.share }  // the same for a shape that turns: `share` of the way is free, from 0 to 1
space.touches(shape, at, { touch => ... }, spare: 0.05)                                     // what it touches here, and how deep
space.meetings(1, 2, { body, touch => ... })                                                // all pairs of layer 1 with layer 2, each once
let place = space.free(shape, at)                                                           // the nearest place without a touch

let walker = bump.Walker { at: feet, layers: 1 }                                            // radius, height, step, steepest, gravity
walker.walk(space, wish, app.seconds)                                                       // `wish` in metres a second
walker.jump(1.2); walker.stands(); walker.ground; walker.middle()
space.pulls = [.Point { at: planet, hard: 9.81, reach: 200.0 }]                             // a small planet or a room with its own gravity, see below
space.blow(app.scene.wind, app.seconds)                                                     // the wind of the scene pushes the bodies: sky.md
```

Bodies with weight:

```blood
let crate = space.add(bump.Shape.Box { size }, at, heavy: 20.0, grip: 0.6, bounce: 0.1)     // kilograms; also speed, spin, meets (layers that stop it)
let table_shape = space.group([bump.Piece { shape: top, at: up }, bump.Piece { shape: leg }])     // many shapes in one body; the mass comes from all
space.step(app.seconds)                                                                     // moves all that has weight
if !space.asleep(crate) { app.scene.move_to(node, space.at(crate)); app.scene.set_turn(node, space.turn(crate)) }

space.push(crate, hard, at)                                                                 // kilograms times metres a second
space.heft(crate, at, way)                                                                  // the kilograms that such a push must move; also middle(crate), weight(crate)
let boat = space.add(hull, at, heavy: 900.0, balance: .Some(geo.vec3(0.0, -0.4, 0.0)))      // says where the middle of the weight is: low, so that it does not fall over
space.set_weight(boat, 700.0, geo.vec3(0.0, -0.3, 0.1), geo.vec3(300.0, 320.0, 60.0))         // another weight on its way, its middle, and how hard it is to turn: fuel burns, a load falls off
space.rest(boat)                                                                            // sleeps now, for a thing that pushes itself in each step
space.speed(crate); space.spin(crate); space.set_speed(crate, speed, spin); space.gravity
space.carry(lift, at, turn, seconds)                                                        // before a step: a body without weight goes there, pushes and takes along
for knock in space.knocks { knock.one; knock.other; knock.at; knock.hard; knock.speed }     // the new hits of the last step, for sounds and damage

let door = space.hinge(panel, wall, at, axis, low: 0.0, high: 1.5, speed: 2.0, force: 50.0) // also pin, weld, rope; `Body.NONE` is the world
let neck = space.pin(head, chest, at, high: 0.6)                                             // bends to each side, but not farther than so many radians
let knee = space.limb(shin, thigh, at, bump.Bends.KNEE)                                      // ends of its own to the front, to the side and round itself, see below
space.hold(door, strong: 4000.0)                                                            // other ends, another motor, and the newtons that break it
space.holds(door); space.cut(door)
let old = space.reshape(crate, bump.Shape.Box { size: smaller })                             // a thing that a hit bent, or that grows; its weight stays
space.hold(elbow, haste: 18.0, force: 90.0, aim: .Some(turn))                               // the muscle of a pin or a limb: turns to `aim`, seen from the other body, with at most so many newton metres
space.hold(hand, pulls: 450.0)                                                              // a pin that gives way: it pulls with at most so many newtons
space.strain(elbow)                                                                         // how hard a joint worked in the last step: newtons and newton metres
let cliff = space.settle(triangles)                                                          // `bump.Triangles.of(points, corners)` in a job makes the tree on another thread: `space.solid` in two steps
space.forget(table_shape)                                                                   // the memory of a group or of triangles comes back
let before = space.clone()                                                                  // the whole state; the same steps give the same result
```

### Free convex shapes

A hull is the smallest convex shape round some points: a stone, a wedge, a gem, a roof, a barrel. It falls, rests, rolls and stacks as a box does, and stops lines, moves and walkers.

```blood
let stone = me.space.hull(points)                                                           // the points count from the place of the body; for any number of bodies
let body = me.space.add(stone, at, heavy: 80.0)                                             // the middle of its weight and how hard it is to turn come from its form
let axe = me.space.group([bump.Piece { shape: handle }, bump.Piece { shape: head, at: up }])    // many hulls make a shape that is not convex
me.space.volume(stone)                                                                      // cubic metres: times 2600 it is as heavy as granite
for flat in me.space.flats(stone) { flat.normal; flat.corners }                             // its sides, for a mesh or a cut
```

- It keeps at most 32 corners, those that stand out most. Another number is the second value: `space.hull(points, 12)` for hundreds of stones, because the time goes with the corners.
- Points in one plane or on one line get a thickness of a centimetre.
- `space.forget(stone)` gives its memory back, as for a group.

### The limbs of a person

`space.limb` hangs a limb on the body above it. `bump.Bends` has the ends of the joints of a person: `KNEE`, `ELBOW`, `SHOULDER`, `HIP`, `NECK`, `SPINE`, `WRIST` and `ANKLE`. `scene.fall` finds them by the names of the limbs.

```blood
let elbow = space.limb(lower, upper, at, bump.Bends.ELBOW, along: way, ahead: front, left: true)
let robot = bump.Bends { bend: bump.Ends { least: -0.2, most: 1.5 }, twist: bump.Ends { least: -3.0, most: 3.0 } }    // no way to the side
space.bent(elbow)                                                                            // how far it is turned now: to the front, to the side, round itself
```

- `along` goes from the joint along the limb when it is straight, `ahead` is where the front is, both in the world and as the body above stands now. The first values fit a person who stands and looks to `-z`.
- `bend` is above 0 to the front, `side` away from the middle of the body, and `twist` turns the front of the limb away from the middle. `left: true` is the mirror of that, so both arms take the same `Bends`.
- A limb that is not straight now says so with `turned`. When it is past an end already, it may stay there, but goes no farther.
- To the front and to the side together it goes at most as far as the largest of these ends. Keep that below 2.6: near half a turn nothing can say how far a limb is turned round itself.
- A hard blow can bend it 0.1 past an end for a moment, and turn a light arm round itself by some tenths more.

A walker that pushes a crate and can stand on it: the crate is in the layers of the walker, and `shove` comes before `walk`.

```blood
let crate = me.space.add(bump.Shape.Box { size }, at, heavy: 60.0)
me.walker.shove(mut me.space, wish, app.seconds)                                            // a fifth value is the force in newtons, else 400
me.walker.walk(me.space, wish, app.seconds)
me.space.step(app.seconds)
```

`examples/tower` uses weight, joints and a motor.

### Gravity of a place

```blood
me.space.pulls = [
    .Point { at: planet, hard: 9.81, reach: 200.0 }                                   // to a point, as far as `reach` metres from it
    .Area { room: geo.Room { at: corner, size: size }, way: geo.vec3(9.81, 0.0, 0.0) }    // the same way in a whole box; zero floats
]
me.space.pull_at(place)                                                               // how a thing falls there
```

- Where two meet, the last one in the list counts, and where there is none `space.gravity` does. Bodies follow it by themselves, also on all threads and after a save.
- **A walker** turns by itself so that its feet show where it falls: `walker.up` is the way to its head. Slopes, steps, jumps and `shove` count from there. `wish` is a way in the world: `walker.level(way)` is the part of it that is level for the walker, and `walker.rise(walker.speed)` is how fast it goes up.
- **The figure**: `scene.set_turn(hero, walker.facing(way))` lets it stand on its feet there and look along `way`. For its cape `scene.sway(hero, "Cape1", falls: space.pull_at(walker.at))`, for its hair the last value of `Hair.live`.
- **The camera**: `view.up = walker.up` before `view.update` of a `bloodbit.Follow`. `view.over_ground(app.input.way())` is the way in the world for the keys. The picture turns over as softly as `view.soft` says and does not twist after a walk round the planet. `Walk.step` for first person does all of this by itself.
- The numbers of a game without `pulls` stay the same to the last bit.
- **Feet and balance**: `scene.plant`, `scene.fall` with `acts: true` and `scene.act` ask `pull_at` too. Feet find steps and slopes on a wall and below a planet, and a push ends there as on a floor. A smaller pull makes a figure weigh less, so its muscles do less too.
- **Where nothing pulls** (less than 0.01 metres per second squared) nobody can stand: `act` says `.Falls`, the muscles hold the clip and do not tire, and hands still grab. When something pulls again, the figure falls. `plant` takes the way in which the feet of the figure point.
- **Animals**: `scene.prowl` asks `pull_at` too. Its feet, its height and its lean on slopes are on a wall and all round a planet as on a floor. How hard things fall does not change its steps, and where nothing pulls it keeps to the ground below its own feet. The fox of [`moonlet`](../examples/moonlet/moonlet.blood) walks so, and `tools/bit moonlet.cases open` shows it on slabs.
- **The check**: `tools/bit GAME check motion` judges each figure by the up of its place, when a struct of the game has the space as a field (`space: bump.Space`). Otherwise it takes the up that `plant` or `prowl` found, or y. Where nothing pulls, no foot slides. In a test: `watching.look(scene, space)`.
- The fog, the clouds and `land` are flat. A round world with a horizon is the package `globe`, see [globe.md](globe.md).

### Bodies with weight on all threads

With hundreds of bodies that move, step in `bodies` of the game, which comes after `turn`: there all threads help. The numbers are the same to the last bit, with each number of threads. `examples/tower` does it.

```blood
fn bodies(mut me: Self, mut app: App, step: |mut bump.Space, f32| -> ()) {
    for _ in 0..me.beat.steps(app.seconds) { step(mut me.space, me.beat.each) }              // in place of `me.space.step(me.beat.each)`
    me.show(mut app.scene)                                                                  // what must stand where the bodies are now
}
```

A game of entities has the same function in `bloodbit.Crowd`, with its world: [ecs.md](ecs.md#in-a-game). A tool or a server that has its threads itself calls `space.step_wide(seconds)`. With little work, less than about 200 bodies that touch each other, both stay on one thread. One large heap gains too: with 1,000 bodies and eight threads a step takes about half the time.

First person in one line: `me.walk.step(mut app, me.space, mut me.walker)` moves a walker with the keys and puts the camera in its eyes.
`Node.tagged(space.tag(hit.body))` is the node of a body that `scene.body` made. `examples/court` uses all of it.

## Muscles, blades and fighters

[sinew](../examples/sinew/fighter.blood) moves two people of 14 bodies each with nothing but this.

- **A muscle** is a pin with an `aim`. `haste` says how fast it wants to be there, in parts of the way for each second; `force` is all that it has. A blow that is stronger turns the limb away, and the muscle brings it back.
- **Give the aim from the turn that the upper limb should have, not from the one that it has.** Else each limb pushes the one before it away from its aim, and the row falls over.
- **Take 240 steps in a second** for a row of joints that carries weight: `bloodbit.Steady { each: 1.0 / 240.0 }`. At 60 a person of 77 kg stands softly, and the joints open by centimetres.
- **Two legs that carry a body**: `space.strider` and `walk` stand, step, turn, stop and catch a push, see [stride.md](stride.md).
- **A twist that the game counts itself**: `space.hold(knee, gives: vec3(40.0, 0.0, 0.0))` turns the first body with so many newton metres, by the ways of the world, and the other one against it, beside the aim or without one.
- **A blade is thin and fast**: add it with `quick: true`, so that it also stops at bodies with weight. Without it, 5 of 40 swings jumped over a shield; with it none, up to 43 radians a second.
- **A stone, a ball or a bullet with a body of its own** needs `quick: true` too, when it must hit bodies that can move. Without it, 75 of 100 stones at 60 m/s jumped over a box of 30 cm; with it none.
- **A clip moves the blade**: then nothing has weight, and `space.swing` finds the place where it touches first. See [steel](../examples/steel/duel.blood).

## How it works

- Each shape is a point, a line, a triangle or a box with a round skin, or a hull, so one function (GJK) gives the distance of any two. Where they
  overlap, the sides and edges give the shortest way out (separating axes). Of two hulls only those edges count that can meet: the ways between the sides at one edge must cross those at the other.
- A hull grows from four points by the one that is farthest outside, again and again, with numbers of 64 bits. Triangles in one plane become one side, so a hull of the points of a box has six sides and the numbers of that box.
- A move goes forward by the distance that is certainly free, until it touches (conservative advancement). It ends less than a millimetre
  before the body, so the next question starts outside.
- All bodies are in one tree of boxes. A body that moves less than 10 cm keeps its place there. Triangles have a tree of their own, made at
  once; a map of heights needs none. A space is always up to date, there is nothing to call before a question.
- Questions only read the space, so many threads can ask at the same time.
- A walker slides along walls, climbs steps up to `step`, stays on the ground when it goes down, and slides off slopes above `steepest`.
- Weight: four small steps in each step, with soft contacts that keep the pushes of the step before (the "soft step" way that Erin Catto wrote
  about). Bodies that rest for half a second fall asleep together and cost nothing until something touches them. A fast body stops at the first
  body without weight on its way.
- A body whose middle is above a land goes out of it only upwards, however fast and however thin it is. What is below a land, in a cellar, stays below.
- Joints between bodies that are tens of metres apart hold too: a light body that a long arm pulls hard is harder to turn in that step, and a joint that was torn apart comes back with at most 8 metres a second.
  Two welds between the same two bodies, or a ring of them, can tremble a little and then never sleep: take one.
- On all threads: each body looks for its contacts alone, and they come together in the order of the bodies. Heaps that do not touch each other share nothing, so each thread takes some of them, with their joints.
  One heap that has most of the contacts is solved in waves. A wave is one group of contacts or one row of joints, and no two threads touch the same body in it. The next wave begins when the one before it is done, so each body feels its pushes in the order that one thread has.
  A thread that waits takes what nobody began, so the step also ends when the others do not come. At most eight threads share a wave: with twelve it was slower. With fewer than about 800 contacts (a joint counts as three) one thread solves the heap, because it is as fast. At the end of a step all threads look where each body is, and one thread changes the tree of the boxes.
- The contacts are solved eight at a time. `grouped` in `eight.blood` puts them in groups that share no body with weight, so the order in a group
  does not matter, and each system gets the same groups. Box2D 3 and [Fletch](https://jonathanperis.dev/fletch/) do it in this way too.
- A space keeps the pairs of bodies that are near each other, and asks the tree only about bodies that got another place in it. The pairs change
  no result: a copy without them finds the same contacts.
- Only `+ - * /` and square roots, in a fixed order, so each system must give the same numbers. Two runs and a copy do in the tests, and 2,744 bodies
  that fell for ten seconds were at the same places to the last bit on Linux and in WebAssembly.
- `Scene.cast` and `App.pick` use the same tree for meshes of 64 triangles or more. They need no bodies.

## Measured

One thread, release, on a busy computer (load 40 on 16 threads): `blood build court.measure.main --release -o dist/measure`,
and `court.rubble.main` for the bodies with weight (mean of the first three seconds).

| What | Time for one |
| --- | --- |
| A tree of 100,352 triangles | 69 ms |
| A line of 10 to 30 m over these triangles | 2.7 µs |
| A capsule that moves 1 to 3 m over them | 0.5 µs |
| A step of a walker on them | 10 µs |
| A body that moves up to 10 cm, 10,000 in the space | 0.8 µs |
| All that touch among 10,000 balls (5,400 pairs) | 16 ms; boxes 29 ms |
| `step` of 216 boxes and balls that fall on a heap (420 contacts) | 0.5 to 0.7 ms |
| The same with 1,000 (1,650 contacts) and 2,744 (4,690) | 2.2 to 3.7 ms and 7.3 to 11.8 ms |

The same heap of 216 (and of 1,000) with hulls, one moment on one thread of an Intel Xeon at 2.30 GHz that other programs used at the same time: boxes 0.56 ms (2.9 ms), the same boxes as hulls 0.85 ms (4.1 ms), stones with twelve corners 1.6 ms (7.4 ms).

The step on all threads, on an AMD Ryzen 7 5700X with 16 threads that other programs used at the same time, so free threads give more. One moment of each scene of `court.rubble.main`, repeated 500 times, the fastest.
"Before" is the solver for one contact after the other, with a question to the tree for each body in each step, on the same computer in the same minutes:

| A step of | `step` | before | In `bodies`, 16 threads | before |
| --- | ---: | ---: | ---: | ---: |
| 216 boxes and balls that fall on one heap | 0.43 ms | 0.99 ms | 0.30 ms | 0.75 ms |
| 1,000 | 2.2 ms | 4.8 ms | 1.4 ms | 2.9 ms |
| 2,744 | 6.6 ms | 14.7 ms | 4.0 ms | 8.9 ms |
| 3,200 in 400 heaps | 5.0 ms | 11.9 ms | 2.6 ms | 3.9 ms |
| 100 chains of ten links, only joints | 1.4 ms | 1.4 ms | 0.9 ms | 0.8 ms |
| 4,900 that rest, and 20 balls that roll | 0.34 ms | 0.40 ms | 0.37 ms | 0.43 ms |
| 64 on one heap | 0.09 ms | 0.19 ms | one thread | one thread |

These numbers are from before one heap was solved in waves. With waves, on an Apple M4 Pro with 12 cores, little else running: `BLOOD_THREADS=8 dist/rubble`, the mean of the first three seconds, the fastest of two or more runs.
"Before" is the same program without waves, in the same minutes:

| A step of | one thread | 2 threads | before | 4 threads | before | 8 threads | before |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 216 boxes and balls that fall on one heap | 0.29 ms | 0.25 ms | 0.25 ms | 0.22 ms | 0.23 ms | 0.22 ms | 0.23 ms |
| 1,000 | 1.25 ms | 0.93 ms | 1.07 ms | 0.65 ms | 0.90 ms | 0.61 ms | 0.87 ms |
| 2,744 | 3.80 ms | 2.66 ms | 3.11 ms | 1.79 ms | 2.53 ms | 1.47 ms | 2.37 ms |
| 1,000 stones with twelve corners | 2.92 ms | 1.77 ms | 1.90 ms | 1.10 ms | 1.30 ms | 0.94 ms | 1.07 ms |
| 3,200 in 400 heaps | 2.26 ms | 1.68 ms | 1.69 ms | 1.21 ms | 1.23 ms | 1.24 ms | 1.20 ms |

Heaps that do not touch each other gain nothing from waves. A world of up to 64 bodies takes 1 to 3 µs longer than before, such as 61 in place of 58 µs for a tower of 54. What one thread still does: the places in the tree, the pairs and contacts in their order, and who hangs together with whom.

While other programs use all threads of the computer, a step in `bodies` can also take a quarter longer than on one, because it waits for the last thread.

Where the time of one thread goes in a heap: about 60 % for the search and the contacts, about 30 % for the pushes. In chains that touch nothing it is half for the joints and 40 % for the end of the step.
Vehicles of [rides](rides.md) are cheap here: 100 that drive take 0.14 ms in `space.step`, and 0.9 ms in `rides.step`, which runs on one thread.

3,200 bodies in 400 heaps on an Intel Xeon at 2.30 GHz that other programs used at the same time: a step on one thread takes 5.2 ms. 1.1 ms of it cannot go to other threads: the places in the tree, the pairs and contacts in their order, and who hangs together with whom. So eight threads can make it about three times as fast at most.

Two things made the tree four times faster: `if a < b { a } else { b }` in place of `std.f32.min`, which also has rules for numbers that
are none, and no loop over a list of three tuples in the innermost function.

## Limits

- A long thin body that is faster than about 50 m/s can end on the other side of a wall of triangles (`space.solid`). A land has no such fault.
- Triangles do not meet triangles. For a moving thing take balls, boxes, capsules and hulls.
- A body of triangles has no weight. Use a hull, or a group of hulls for a thing with hollows.
- One large heap gains less from more than four threads, and a browser has one thread. The step in two dimensions (`flat`) runs on one.
- Two bodies on one joint do not press on each other.
- A muscle knows only its own joint. Balance and steps on two legs are the work of a [strider](stride.md), other ways to stand that of the game: `Fighter.stand` in [sinew](../examples/sinew/fighter.blood) steps under the weight and has a hidden hand on the hips.
- A walker pushes only with `shove`. For things that come to it, such as balls that bounce off, give it a body and `carry` that along, as `examples/court` does.
