# A body that walks by its muscles

No clip and no hidden hand: the joints of two legs press on the ground, and the body stands, steps, turns, stops and catches a push. Its weight, what it carries and what hits it decide how that looks.

```blood
// once, while it stands upright: the hips, hip, knee and ankle of the right and of the left leg, and all that the feet carry
me.legs = me.space.strider(hips, [[hip_r, knee_r, ankle_r], [hip_l, knee_l, ankle_l]], bodies, yaw)

// 240 times in a second, before the step of the space
me.legs.walk(mut me.space, wish, look, 1.0 / 240.0)
me.space.step(1.0 / 240.0)
```

`wish` is how it should go in metres a second, zero to stand; `look` is the way to which its front turns. Arms, neck and back are muscles of the game (`space.hold` with `aim`, see [bump.md](bump.md#muscles-blades-and-fighters)).

- **The legs need `space.limb`**, with `bump.Bends.HIP`, `KNEE` and `ANKLE`. With a `pin` the feet spin round themselves.
- `bump.Gait` says how it goes: `strong` (1 awake, 0.5 hurt, 0 falls), `tall`, `apart`, `ahead` (one foot before the other, as a fighter stands), `splay`, `step` in seconds and `lift` in metres.
- `me.legs.swing` is the foot in the air (0 right, 1 left, 2 none): for the sound of a step. `me.legs.yaw` is where it wants its front.
- After something else moved the legs, such as a fall, `me.legs.wake(me.space, yaw)`. The body must be nearly at rest: one that was handed over while its hips went at 2 m/s fell again and again, and below 0.8 m/s it stood.
- It is plain data with a text of its own (`papers.Kept`): the same input gives the same steps on each number of threads and after a save.

## A hidden hand, and how to see it

Muscles alone fall when a push is too hard, as a person does. A game that wants fewer falls gives `hand: 300.0` in its `Gait`: so many newtons at most, and 0.6 times as many newton metres, push the trunk **only where the feet cannot do it**: when no step reaches the place where the weight goes, or when the trunk leans or turns more than the feet can bring back. `me.legs.helped` has both numbers of the last step, zero for most of the time. The first value is 0.

## How it works

1. **Where the weight goes.** The middle of all weight plus its speed, divided by how fast a person falls over, is the place where it would come to rest. The foot that stands presses a little beyond it, but never beyond its sole.
2. **The next step.** From this place follows where the other foot must land, so that the next steps go at the wished speed. When that is farther than the leg reaches, or beyond the other foot, the step ends sooner. A push needs no rule of its own.
3. **The leg that stands** carries the weight and holds the hips high and the trunk upright. These forces at the sole become the twists of ankle, knee and hip; none is stronger than a trained person has (180, 300 and 340 newton metres).
4. **The leg in the air** follows a soft way to its place with quick muscles, and feels for the height of the ground with one ray.

**Why this way.** Three known ways do without learning. SIMBICON (Yin, Loken and van de Panne, 2007) plays poses and corrects the hip: it is short, but each speed needs poses of its own. Keeping a plan for the next seconds and solving it in each step ([an example](https://arxiv.org/abs/1704.01271) of the timing) is strong, but costs a solver. This one takes the middle: the forces of [Coros, Beaudoin and van de Panne, 2010](https://www.cs.ubc.ca/~van/papers/2010-TOG-gbwc) at the joints, and the place and the time of a step from the point where the weight goes. It has a handful of formulas, goes to all sides at once, and costs 27 µs a person and step with its physics on one thread of a Xeon with 2.3 GHz. The first values of `bump.Knack`, how its muscles answer, were found by trying them on 43 walks, turns and pushes, before and not while it plays. Only ideas come from these works, no code.

## What was measured

A trunk of 50 kg on two legs of 13.5 kg, 240 steps in a second, no hidden hand, 8 seconds each, 43 tries: 38 without a fall.

| | |
| --- | --- |
| ahead 1.2 m/s wished | goes 1.15, leans 12° at most, stops within a metre |
| back 0.8, to the side 0.5 and 1.0 | goes 0.9, 0.3 and 0.7 to 0.9 |
| turns by 90° and by 172° on the spot | in 3 and in 6 steps |
| pushed while it stands | 30 to 120 kg·m/s from the side, up to 100 from the front and from behind: stands again after 2 to 11 steps |
| pushed from the side while it walks at 1.2 m/s | 40 and 60 kg·m/s hold in 5 of 5 tries, 80 and 90 fell in 3 of 3 |
| ahead 1.7 and 1.9 | falls after some seconds |

A foot that stands slides 0.05 to 0.25 metres on each metre of a walk. The outcome of a hard push is not smooth: a value that changes by a hundredth can turn a fall into a step and the other way round. So judge a change by many tries, not by one.

## Limits

- It does not run, jump or climb stairs. It knows the height of the ground below each foot, but it was only measured on flat ground.
- It cannot stand up by itself: when it lies, the game must bring it back to its feet.
- The strengths are those of a grown person. A child or a giant needs another `Knack`.
