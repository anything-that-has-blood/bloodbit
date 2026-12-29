# Two sword fights: by clips and by muscles

[steel](../examples/steel/steel.blood) and [sinew](../examples/sinew/sinew.blood) are the same duel, made in two ways: one yard, two people, a sword and a round shield, one opponent. All that both share is in the package `fray`: the measures of the body, the arms, the figure from a file, camera, bars, sounds, sparks, blood, rumble, and the head of the opponent. So what differs is only how a body moves.

| | steel | sinew |
| --- | --- | --- |
| The body | clips drive it, physics has the last word where a blade hits | 14 bodies on joints with muscles; no clip plays |
| A strike | a button, always the same arc | the mouse or the right stick is the sword hand |
| A block | the shield goes up in 0.1 s; the blade stops where it touches | the shield is a body with weight; a hard blow pushes it away |
| Damage | a number for each kind of strike, times the place | the speed of the edge, its angle and the place |
| Choose it for | a fight that a player learns and can trust | a fight in which each moment is new |

```sh
tools/bit steel open          # W A S D, left button strike, Q strike hard, right button shield, E parry, Space dodge
tools/bit sinew open          # W A S D, the mouse is the sword, right button shield, left button thrust
tools/bit steel.cases open    # swing, block, parry, stagger, cut, death, and each clip in eight moments
tools/bit sinew.cases open    # swing, block, stagger, cut, death, rise
```

On a gamepad the left stick walks and the left shoulder raises the shield. In steel the right shoulder strikes, the right trigger or the upper button strikes hard, the left button parries and the right one dodges. In sinew the right stick is the sword and the right shoulder thrusts.

## What each way costs

| | steel | sinew |
| --- | --- | --- |
| Lines for the way of moving | 510 lines of Blood, and 100 lines of [poses in words](../examples/steel/make/steel.poses) | 530 lines of Blood |
| Lines that both share, in `fray` | 990 | the same |
| The rules and bodies of one turn | 0.29 ms, and 0.15 ms for the bones | 1.29 ms, and 0.15 ms for the bones |
| A picture on an RTX 3070, 1280 x 720 | 0.67 ms, worst 1 % 3.5 ms | 1.67 ms, worst 1 % 4 ms |
| Two bots of equal skill | the middle one of 20 fights takes 31 s, the shortest 14 s | the middle one of 20 fights takes 26 s, the shortest 3 s: one cut can end it |
| What took the most time | poses in which the sword and the shield point the right way; the moment in which a stopped clip goes on | to stand: balance, steps, and getting up |
| What broke most | the change from a pose that physics made back to a clip | the row of joints under the weight of the body |

- **steel is easy to steer and looks the same each time.** Each strike has times that a player can learn. All that physics adds, the stop, the push, the fall, is short.
- **sinew is never the same twice.** A good swing needs a way back first, as with a true sword. It looks rougher: the feet search for the balance, and the arms are strong only as far as the numbers allow.
- **The hidden hand in sinew**: a body that nobody sees carries the hips. It pulls with at most 450 N, which is 60 % of the weight of the fighter (77 kg), and turns with at most 260 Nm. In a fight it works with 384 N and 231 Nm on average. It is as strong as the square of `steady`, which a hard hit takes away and which comes back in 1.4 s. While a fighter gets up from the ground, or has lost a leg, it is twice as strong. Without it a fighter falls after some steps.

## How it is built

- **A blade that a clip moves** has no weight. `Duel.meet` in [steel](../examples/steel/duel.blood) cuts each turn into four parts, puts the 14 limbs and the shield of both where the clips have them, and sweeps the blade with `space.swing`. The figure then shows the part of the way that was free, stands for 0.07 to 0.13 s, and goes on with `scene.soften`.
- **A body on muscles** gets an aim for each joint 240 times in a second. The arm: `fray.bent` gives the ways of upper and lower arm to the hand, `fray.hung` the turns, `space.hold` the muscle. The aim of the mouse is spread over the four steps of a turn; else the arm gets one jerk and three steps of nothing. A muscle comes to its aim late: at 22 radians a second the blade was 1.7 radians behind the hand. So the arm plans its way: `led` goes to the aim no faster than an arm can, and the muscles get the place where it will be a moment later. Then the blade is 0.4 to 0.9 radians behind.
- **Tests**: a fast blade never goes through a raised shield (27 strikes in steel, 15 swings in sinew at 19 to 32 m/s), the same input gives the same fight, no joint opens by more than 8 cm, a player wins and loses with a mouse and with a gamepad (`fray.Hands` presses what a player presses), and the opponent beats a player who stands still.

## What is still weak

- sinew needs the hidden hand. Without it nobody stands.
- The opponent of both is simple: it does not learn, it does not feint, and in sinew it does not use the edge of its shield.
- In steel the hips stay stiff while a fighter walks in guard.
- sinew is made for a mouse or a stick. On a phone a finger drags the sword, and nobody tried how that feels.

## Gaps that these games found

The most valuable first. "Built" names the commit, the others have an issue.

| | The gap, with the smallest case | Expected | Happened | Now |
| --- | --- | --- | --- | --- |
| 1 | A ball joint with a motor to a pose: one arm of two capsules holds a sword up | stays at its aim | there was no call for it | Built: `space.hold(joint, haste, force, aim)` C_MUSCLE |
| 2 | A row of joints under load: a person of 77 kg on two legs, 60 steps a second | stands | NaN after some steps, or parts at 1e33 m | Built: firm at 240 steps, soft at 60 C_MUSCLE |
| 3 | A thin blade against a shield with weight, 4 to 43 rad/s | 0 of 40 swings go through | more than 5 of 40 went through | Built: `quick: true` C_MUSCLE |
| 4 | A blade that a clip turns between two turns | the first touch on the way | `space.sweep` moves, but it does not turn | Built: `space.swing` C_SWING |
| 5 | A blow against a figure that plays a clip | the arm gives way and comes back | a clip or a ragdoll, nothing between | Built: `scene.jolt`, `scene.give_way` C_JOLT |
| 6 | A clip that something stopped goes on | no jump | the blade jumped 0.7 m in one turn, through the shield | Built: `scene.soften` C_SOFT |
| 7 | Take the lower arm off a skinned figure | two closed shapes, and the sword goes along | a skin could only hide or stretch | Built: `scene.sever` C_SEVER |
| 8 | Blood on a coat that moves | it stays on the skin | a `Decal` lies still, and the body slides through | Built: `scene.stain` C_SWING |
| 9 | A clip from words with a sword in the fist | "the sword points up" | only the place of the hand, so each sword pointed anywhere | Built: `hand.r holds`, `hand.l shows`, clips `over` clips C_POSES |
| 10 | `tools/bit` with a game that has rows such as `[f32; 2]` in its state | one build | one build for each such field, again after each change, and an error after eight of them | Built C_TOOL |
| 11 | A joint with a pull that has an end, and a number for how hard it works | a help for the balance that can be measured | a joint held all or broke | Built: `pulls`, `space.strain` C_MUSCLE |
| 12 | A figure without an arm falls as a ragdoll | the arm is gone | the arm had a body again | Built C_POSES |
| 13 | A person on muscles keeps the balance, takes steps, gets up | a call, as `scene.plant` for clips | 150 lines in the game, and a hidden hand | [#82](https://github.com/anything-that-has-blood/bloodbit/issues/82) |
| 14 | A knee that bends to one side only, an arm that does not turn round itself | limits for each way | `high` is one limit for all ways, so a limp knee also bends forward | [#168](https://github.com/anything-that-has-blood/bloodbit/issues/168) |
| 15 | One arm hangs down limp while the legs play a clip | a doll for a part of a figure | `scene.fall` takes the whole figure | [#169](https://github.com/anything-that-has-blood/bloodbit/issues/169) |
| 16 | A figure that a game pushes along while its clip stands in guard, 1.6 m/s to the side | it steps | the feet slid a third to a half of the way | Built: `scene.plant` takes steps, 14 % is left C_STEP. The hips stay stiff: clips for a walk in guard are open, [#172](https://github.com/anything-that-has-blood/bloodbit/issues/172) |
| 17 | Two examples with the same figures | one copy | a page takes only the files of its own folder: 31 MB two times | [#170](https://github.com/anything-that-has-blood/bloodbit/issues/170) |
| 18 | `tools/bit add` after a change of any package | adds the file | builds its painter again first, 8 min 46 s on a busy computer | [#171](https://github.com/anything-that-has-blood/bloodbit/issues/171) |

Small faults of the engine on the way, all repaired:

- `geo.angle_between(0.226, 0.2259999)` gave -6.28 in place of -0.0000001, so a fighter who looked at the other shook by 7 degrees and his foot by 19 mm in each turn. C_STEP
- `scene.plant` on a figure whose pose stands still lifted a foot up to the hip, because it took its own result as the clip. The game asks for no `plant` while a blow holds the figure.
- A limb that came off needed a new shader in the middle of the fight. `scene.severable` names it at the start. C_SEVER
- The shield that a player sees stood up to 11 cm before the shield of the physics, and no picture of `tools/bit` showed that. The shape of the physics now follows the look.
- The turn of a hand round its own length is free when the blade and the lower arm lie in one line, so a sword that points up began to spin. The game now gives the arm a second way that never lies along the blade.
- The figure from a file and the bodies of the physics differ by 3 to 4 cm at the hand, so the sword goes where the hand of the figure is.
- A head that came off rolled through the yard for seven seconds, as a ball does. It is a box now.
- `tools/bit feel` does not see what lies in a fixed array such as `[Fighter; 2]`; a `Vec<Fighter>` it sees.
- One process that the graphics driver cannot end stops each game on the computer, and `tools/bit` then says only "No answer in 120 s". [#173](https://github.com/anything-that-has-blood/bloodbit/issues/173)

[feats](feats.md) is a third way, for many enemies: moves as a table, zones and blades by measure, without a blade that stops.

What held without a change: `scene.plant` keeps the feet still while the body leans into a strike, `scene.fall` gives a fall that looks right, `bloodbit.trial` plays a whole duel as a test, and `bloodbit.Steady` keeps small steps the same on each computer.
