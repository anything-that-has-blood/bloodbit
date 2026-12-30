# Two sword fights: by clips and by muscles

[steel](../examples/steel/steel.blood) and [sinew](../examples/sinew/sinew.blood) are the same duel, made in two ways: one yard, two people, a sword and a round shield, one opponent. All that both share is in the package `fray`: the measures of the body, the arms, the figure from a file, camera, bars, sounds, sparks, blood, rumble, and the head of the opponent. So what differs is only how a body moves.

| | steel | sinew |
| --- | --- | --- |
| The body | clips drive it, physics has the last word where a blade hits | 14 bodies on joints with muscles; no clip plays |
| A strike | a button, always the same arc | the mouse or the right stick is the sword hand |
| A block | the shield goes up in 0.1 s; the blade stops where it touches | the shield is a body with weight; a hard blow pushes it away |
| Damage | a number for each kind of strike, times the place | the energy of the blade, the angle of its edge and the place; under 5 m/s the coat stops it |
| Breath | a strike needs its whole breath, and a shield that takes a hit loses some | a fast sword arm gets tired, and then it is slow and weak |
| Choose it for | a fight with times that a player can learn | a fight in which each moment is new |

```sh
tools/bit steel open          # W A S D, left button strike, Q strike hard, right button shield, E parry, Space dodge
tools/bit sinew open          # W A S D, the mouse is the sword, right button shield, left button thrust
tools/bit steel.cases open    # swing, block, parry, stagger, cut, death, and each clip in eight moments
tools/bit sinew.cases open    # swing, block, stagger, cut, leg, death, rise
```

On a gamepad the left stick walks and the left shoulder raises the shield. In steel the right shoulder strikes, the right trigger or the upper button strikes hard, the left button parries and the right one dodges. In sinew the right stick is the sword and the right shoulder thrusts.

## What each way costs

| | steel | sinew |
| --- | --- | --- |
| Lines for the way of moving | 580 lines of Blood, and 100 lines of [poses in words](../examples/steel/make/steel.poses) | 640 lines of Blood |
| Lines that both share, in `fray` | 1,110 | the same |
| The rules and bodies of one turn | 0.29 ms, and 0.15 ms for the bones | 1.29 ms, and 0.15 ms for the bones |
| A picture on an RTX 3070, 1280 x 720 | 0.67 ms, worst 1 % 3.5 ms | 1.67 ms, worst 1 % 4 ms |
| Two bots of equal skill | the middle one of 20 fights takes 41 s, the shortest 16 s | the middle one of 20 fights takes 28 s, the shortest 9 s: one cut can end it |
| What took the most time | poses in which the sword and the shield point the right way; the moment in which a stopped clip goes on | to stand: balance, steps, and getting up |
| What broke most | the change from a pose that physics made back to a clip | the row of joints under the weight of the body |

- **steel is easy to steer and looks the same each time.** Each strike has times that a player can learn. All that physics adds, the stop, the push, the fall, is short.
- **sinew is never the same twice.** A good swing needs a way back first, as with a true sword. It looks rougher: the feet search for the balance, and the arms are strong only as far as the numbers allow.
- **The hidden hand carries the fighter of sinew.** A body that nobody sees pulls the hips along, with at most 450 N, which is 60 % of the weight of the fighter (77 kg), and turns them with at most 260 Nm. A fighter who stands still uses 127 N and 82 Nm of it. In a fight of two bots it is 375 N and 225 Nm on average: more than 80 % of what it has, so it works at its limit nearly all the time. It is as strong as the square of `steady`, which a hard hit takes away and which comes back in 1.4 s. Who gets up from the ground gets 675 N, still less than the weight. Without the hand a fighter falls after some steps.
- **Who loses the balance falls**: 45 times in 20 fights of two bots. The hidden hand then lifts the hips, the legs come under them, and the fighter stands on one knee and after 1.5 to 5.5 s on both feet. Nobody walks onto a fighter who lies, but two who fight at the shortest distance can still fall in a heap, and then it takes longer. The arms push hardly at all. Who has lost a leg fights on from the other knee, and who has lost a foot walks at half the pace.

## One set of parts

These two fights and the package [`feats`](feats.md), which [bailey](../examples/bailey/bailey.blood) plays, came from two agents who did not know of each other. Now they share their parts. What a person judged as good in `steel` and `sinew` stays: 20 fights of two bots are measured before and after each step.

| The part | It is | The fights of bots after it |
| --- | --- | --- |
| The moves | a file such as [moves.toml](../examples/steel/moves.toml) with `feats.Move`: clip, times, breath, harm. `feats.answering` finds the move for a press, also the second strike after the first | the same to the last bit |
| The sweep of a blade | `feats.swung`: `space.swing` along the arc of an arm, in four parts for each turn. `feats` had a measure of its own for rods, which is gone: this one meets all shapes and is the one that stops a sword at a shield | steel: 14 of 20 the same, 6 changed, because the blade went along a straight line inside of a turn before. The middle fight lasts 63.6 s after 60.6 s, the first side wins 12 after 13. bailey: a hero who stands still or holds the shield gets the same number of blows |
| The events | one `feats.Event`: `by` did `deed` to `to`, at this `zone`. `fray.Show` tells it, and `fray.zone_of` and `fray.limb_of` change a limb into its name and back | the same to the last bit in both games |
| The sounds | `feats.Noises`, the 13 sounds of these two games. `noises.tell` has one sound and one loudness for each deed, and `fray.Show` and `feats.Feel` both call it. `bailey` had five simple ones before, and its start takes a fraction of a second longer now | the same to the last bit in all three games |
| Hits on the body | `feats.give`: `scene.jolt` for the limb that was met, for the arm behind the shield and for the arm that struck, with the strengths of `steel`. `Fight` calls it and `scene.give_way` by itself | steel: the same to the last bit. bailey: each blow comes at the same moment. A player who only strikes falls 0.7 times in a minute after 0.9, in 24 fights, which is inside of what chance does |

**The opponent stays apart.** `fray.Mind` steers `steel` and `sinew`, and it was tried for the warriors of `bailey`, who only wait 1.3 to 2.9 s between two blows. It made that game worse for this reason: a warrior has no shield and long moves. What `Mind` does against a blow, a shield or a dodge, becomes a step back, and a player who presses only one button breaks off what is left. Two runs of measures, 60 s each, with a player who strikes 2.5 times in a second:

| The warriors | Blows of theirs | The player falls | Warriors felled |
| --- | --- | --- | --- |
| as they are, 24 fights | 21.6 | 0.9 | 2.0 |
| with `Mind`, the best of 14 settings, the same 24 fights | 6.5 | 0.2 | 2.8 |

The settings were a skill from 0 to 0.95, a pause between blows, a guard with the move `block`, a blow back at once after a hit, and no answer to a threat. The best one looked as good as the old warriors in the 12 fights that chose it (the player fell 0.9 times), and not in the 24 new ones: judge a setting by fights that did not choose it. `Mind` needs a fighter with a shield, so first give the warriors one, as a change of the game that a person judges.

## How it is built

- **A blade that a clip moves** has no weight. `Duel.meet` in [steel](../examples/steel/duel.blood) cuts each turn into four parts, puts the 14 limbs and the shield of both where the clips have them, and sweeps the blade with `space.swing`. The figure then shows the part of the way that was free, stands for 0.07 to 0.13 s, and goes on with `scene.ease`.
- **A body on muscles** gets an aim for each joint 240 times in a second. The arm: `fray.bent` gives the ways of upper and lower arm to the hand, `fray.hung` the turns, `space.hold` the muscle. The aim of the mouse is spread over the four steps of a turn; else the arm gets one jerk and three steps of nothing. A muscle comes to its aim late: at 22 radians a second the blade was 1.7 radians behind the hand. So the arm plans its way: `led` goes to the aim no faster than an arm can, and the muscles get the place where it will be a moment later. Then the blade is 0.4 to 0.9 radians behind.
- **The camera** looks for the angle that is best for both: near to the one that it wants, inside the yard, not at a wall, one fighter beside the other. `Show.clear` in `fray` gives 25 angles a price and takes the cheapest. When all are bad, as in a corner, it looks from higher up. Before that a player who ran round the opponent at a wall hid him in up to 36 % of the turns, for 5 s in a row. Now it is under 2 %, and rarely a second in a row. When the short way to a new angle goes between a fighter and the wall, it takes the long way round: before that the lens went through a fighter in 7 of 80 fights at a wall, and after it in none.
- **Two fighters of steel come no nearer than 1.25 m.** At 0.95 m an arm went through a shield, because a clip knows nothing of the other one. Now no limb stands in the other fighter in 14,000 turns, and a shield in one of them.
- **No single trick may win.** The first version lost against a player who pressed only one button, and nobody saw it before a test played that way. Now a test in both games does it: only light strikes win 6 of 40 fights in steel, only hard ones 1 of 40, and a shield alone never wins. In sinew a sword that only waves to and fro wins 8 of 24 at the height of the chest and 1 of 24 higher up, and thrusts or a shield alone win none.
- **Bots**: 1,020 sessions of sinew and 1,000 of steel, 4.7 million turns, break no promise and open no joint.
- **Tests**: a fast blade never goes through a raised shield (27 strikes in steel, 15 swings in sinew at 19 to 32 m/s), the same input gives the same fight, no joint opens by more than 8 cm, a player wins and loses with a mouse and with a gamepad (`fray.Hands` presses what a player presses), and the opponent beats a player who stands still.

## What is still weak

- **sinew walks because the hidden hand carries it**, not because its legs do. In a close look the feet follow the body and do not drive it.
- A fighter of sinew walks back with at most 1.4 m/s. At 1.7 m/s the feet came too late, and the fighter always fell after 2.5 s. No bot showed that, because a bot rarely walks back for so long. A test now walks all eight ways for 5 s.
- The arms of sinew are slower than the hand of a player. The blade is 0.4 to 0.9 radians behind the aim, so a new player will feel a heavy sword and may think that the game is late.
- The opponent of both is simple. It does not feint. In sinew it does not aim at a limb, so a cut that takes one off is luck: 21 in 20 fights.
- In steel the hips stay stiff while a fighter walks in guard: it is one clip of legs for all ways.
- In steel two blades meet only while both strike. A blade that hangs in guard lets another one through, and after a strike it touches the other fighter in 1 of 140 turns, up to 15 cm deep.
- A death in steel begins with a clip. A strong blow and a weak one start the same fall.
- On some of the dead in steel the plate on the shoulder stretches.
- When two fighters of sinew stand chest to chest, the pictures of their boots go into each other. The bodies of the feet do stop each other, and nobody measured yet how much larger the boots are.
- On a phone a finger drags the sword of sinew. The page plays, but no person tried how that feels.

## Gaps that these games found

The most valuable first. "Built" names the commit, "open" the issue.

| | The gap, with the smallest case | Expected | Happened | Now |
| --- | --- | --- | --- | --- |
| 1 | A person whose muscles do the walking: steps, turns and gets up under a load, while a player steers it | a call, as `scene.plant` for clips | 200 lines in the game, and a hidden hand at 80 % of its limit. [`scene.act`](balance.md) catches a push for a figure that plays clips. Another agent built [`space.strider`](stride.md) since: it walks by muscles, to 1.2 m/s safely, and falls at 1.7. Sinew walks at 2.2, on one leg too, and gets up, so it keeps its own legs | walking in `b9bf8b27`; faster steps, getting up and one leg open, [#181](https://github.com/anything-that-has-blood/bloodbit/issues/181) |
| 2 | A ball joint with a motor to a pose: one arm of two capsules holds a sword up | stays at its aim | there was no call for it | Built: `space.hold(joint, haste, force, aim)` [e43e6d62](https://github.com/anything-that-has-blood/bloodbit/commit/e43e6d62b1b35ec91f2bc252fab8e2efa47ff2e1) |
| 3 | A row of joints under load: a person of 77 kg on two legs, 60 steps a second | stands | NaN after some steps, or parts at 1e33 m | Built: firm at 240 steps, soft at 60 [e43e6d62](https://github.com/anything-that-has-blood/bloodbit/commit/e43e6d62b1b35ec91f2bc252fab8e2efa47ff2e1) |
| 4 | A thin blade against a shield with weight, 4 to 43 rad/s | 0 of 40 swings go through | more than 5 of 40 went through | Built: `quick: true` [e43e6d62](https://github.com/anything-that-has-blood/bloodbit/commit/e43e6d62b1b35ec91f2bc252fab8e2efa47ff2e1) |
| 5 | A blade that a clip turns between two turns | the first touch on the way | `space.sweep` moves, but it does not turn | Built: `space.swing` [ada6b4d9](https://github.com/anything-that-has-blood/bloodbit/commit/ada6b4d9b16e32e75d098617e1f32b92841ead4e) |
| 6 | A blow against a figure that plays a clip | the arm gives way and comes back | a clip or a ragdoll, nothing between | Built: `scene.jolt`, `scene.give_way` [0563dd16](https://github.com/anything-that-has-blood/bloodbit/commit/0563dd164c35fac796234ad54706932a24a9ea54) |
| 7 | A clip that something stopped goes on | no jump | the blade jumped 0.7 m in one turn, through the shield | Built: `scene.ease` [79b45576](https://github.com/anything-that-has-blood/bloodbit/commit/79b45576e68cdb0315e1b48b2bbfd1b50afe7fa9) |
| 8 | Take the lower arm off a skinned figure | two closed shapes, and the sword goes along | a skin could only hide or stretch | Built: `scene.sever` [349c7050](https://github.com/anything-that-has-blood/bloodbit/commit/349c7050004a013b2357872c59d1fe412bf8e132). The cut goes through the triangles in one plane, with a closed face [590a547a](https://github.com/anything-that-has-blood/bloodbit/commit/590a547a69a06b71796b770ba7e996f1cd9aefe0) [61a91a81](https://github.com/anything-that-has-blood/bloodbit/commit/61a91a8191337ba645b3d2a0bd2ea57d080e782a) |
| 9 | A clip from words with a sword in the fist | "the sword points up" | only the place of the hand, so each sword pointed anywhere | Built: `hand.r holds`, `hand.l shows`, clips `over` clips [e54be60a](https://github.com/anything-that-has-blood/bloodbit/commit/e54be60a3a5afbe6bb45ebc5e44f7789225cdf69) |
| 10 | A figure that walks in guard, 1.6 m/s to the side | it steps, and the hips go along | the feet slid a third to a half of the way | `scene.plant` takes steps now [d68cdf63](https://github.com/anything-that-has-blood/bloodbit/commit/d68cdf63e560cc3c48ee8be01a4622cc6112eaca), one foot after the other, and a standing foot keeps its direction [bea58ba6](https://github.com/anything-that-has-blood/bloodbit/commit/bea58ba67116697a8467200d5075d4582638050b). `check motion` found 65 faults in 157 parts of fights before, and 2 in 289 after. Clips for a walk in guard are open, [#172](https://github.com/anything-that-has-blood/bloodbit/issues/172) |
| 11 | Blood on a coat that moves | it stays on the skin | a `Decal` lies still, and the body slides through | Built: `scene.stain` [ada6b4d9](https://github.com/anything-that-has-blood/bloodbit/commit/ada6b4d9b16e32e75d098617e1f32b92841ead4e) |
| 12 | A knee that bends to one side only, an arm that does not turn round itself | limits for each way | `high` was one limit for all ways, so a limp knee also bent forward | Built by another agent: `space.limb`, [#168](https://github.com/anything-that-has-blood/bloodbit/issues/168). A limb also takes a muscle now [9581026f](https://github.com/anything-that-has-blood/bloodbit/commit/9581026f34e3cdddc4edd2918f9628504589816c). The fighters of sinew still have pins |
| 13 | One arm hangs down limp while the legs play a clip | a doll for a part of a figure | `scene.fall` takes the whole figure | Built by another agent: `scene.fall` with [`part`](balance.md), [#169](https://github.com/anything-that-has-blood/bloodbit/issues/169). The fighters do not use it yet |
| 14 | `tools/bit` with a game that has rows such as `[f32; 2]` in its state | one build | one build for each such field, again after each change, and an error after eight of them | Built [5b3c3e03](https://github.com/anything-that-has-blood/bloodbit/commit/5b3c3e03847dfa03fe6662cd1856a7bd59fc1fcf) |
| 15 | A joint with a pull that has an end, and a number for how hard it works | a help for the balance that can be measured | a joint held all or broke | Built: `pulls`, `space.strain` [e43e6d62](https://github.com/anything-that-has-blood/bloodbit/commit/e43e6d62b1b35ec91f2bc252fab8e2efa47ff2e1) |
| 16 | A dead figure falls on its knees and then on its side | both legs lie on the ground | one lower leg stood up in the air, for ever | Built: tendons in the knee [9581026f](https://github.com/anything-that-has-blood/bloodbit/commit/9581026f34e3cdddc4edd2918f9628504589816c) |
| 17 | A figure without an arm falls as a ragdoll | the arm is gone | the arm had a body again | Built [e54be60a](https://github.com/anything-that-has-blood/bloodbit/commit/e54be60a3a5afbe6bb45ebc5e44f7789225cdf69) |
| 18 | "Again" in `tools/bit`, or a click on "Fight again" | the first picture is the game | the first picture was white, because the files came one turn later | Built [fc904b79](https://github.com/anything-that-has-blood/bloodbit/commit/fc904b795872c436cdee50586a9979b38cbfed8e) |
| 19 | A hint for a game that a mouse steers | "Mouse: Sword" | hints knew only keys and buttons | Built: `app.hints(aim, mouse)` [aa977b2f](https://github.com/anything-that-has-blood/bloodbit/commit/aa977b2fc50f259694f833a91c56e88a3af5e683) |
| 20 | Two examples with the same figures | one copy | a page took only the files of its own folder: 31 MB two times | Built: `packages/fray/hall`, which the [`along.txt`](packages.md#files-that-several-games-share) of both names |
| 21 | `tools/bit add` after a change of any package | adds the file | built its painter again first, 8 min 46 s on a busy computer | Built by another agent, [#171](https://github.com/anything-that-has-blood/bloodbit/issues/171) |

Small faults of the engine on the way, all repaired:

- `tools/bit compare` said that the pictures of both fights were wrong on a computer without a graphics card: 1.52 of 255 apart, with a limit of 1.5. It was only the texture filter of the stone wall, which each card does in its own way. It now counts 2 x 2 pixels as one: 0.9 for this noise, and a true change stays as large as it was.
- `geo.angle_between(0.226, 0.2259999)` gave -6.28 in place of -0.0000001, so a fighter who looked at the other shook by 7 degrees and his foot by 19 mm in each turn. [d68cdf63](https://github.com/anything-that-has-blood/bloodbit/commit/d68cdf63e560cc3c48ee8be01a4622cc6112eaca)
- `scene.plant` on a figure whose pose stands still lifted a foot up to the hip, because it took its own result as the clip. The game asks for no `plant` while a blow holds the figure.
- `scene.ease` and `scene.plant` in one turn counted the same bend twice, so a foot stepped a second time where it already stood. [bea58ba6](https://github.com/anything-that-has-blood/bloodbit/commit/bea58ba67116697a8467200d5075d4582638050b)
- A thing on bones was hidden when the box of its rest pose left the picture, so a cut arm close to the camera was gone. It is drawn now when its box, larger by the reach of the scene, is in sight. [61a91a81](https://github.com/anything-that-has-blood/bloodbit/commit/61a91a8191337ba645b3d2a0bd2ea57d080e782a)
- A game that loads files as it starts forgot that the player holds a gamepad, so after "Fight again" the hints named keys. Repaired.
- `tools/bit feel` measures no answer for a sword that the mouse steers: it presses buttons only. A test measures it in place of that: the point of the sword moves one turn after the mouse or the stick, and after five turns it is 10 cm away.
- A limb that came off needed a new shader in the middle of the fight. `scene.severable` names it at the start. [349c7050](https://github.com/anything-that-has-blood/bloodbit/commit/349c7050004a013b2357872c59d1fe412bf8e132)
- The shield that a player sees stood up to 11 cm before the shield of the physics, and no picture of `tools/bit` showed that. The shape of the physics now follows the look.
- The turn of a hand round its own length is free when the blade and the lower arm lie in one line, so a sword that points up began to spin. The game now gives the arm a second way that never lies along the blade.
- The figure from a file and the bodies of the physics differ by 3 to 4 cm at the hand, so the sword goes where the hand of the figure is.
- A head that came off rolled through the yard for seven seconds, as a ball does. It is a box now.
- `tools/bit feel` does not see what lies in a fixed array such as `[Fighter; 2]`; a `Vec<Fighter>` it sees.
- `tools/bit feel hit` called a blow still when the camera already shook from the one before, and it hid the bad hits behind "and 1 more". Repaired. [01efe7f3](https://github.com/anything-that-has-blood/bloodbit/commit/01efe7f3edde5326ed816dab926d7e2ae14d3824)
- `Follow.frame` with `avoid` brings the camera near when a wall is behind it, but it does not look for another side, and it does not see that one figure hides the other. `Show.clear` in the package `fray` does both for a yard with four walls.
- One process that the graphics driver cannot end stopped each game on the computer, and `tools/bit` said only "No answer in 120 s". It says why now. [#173](https://github.com/anything-that-has-blood/bloodbit/issues/173)

**How well does `tools/bit` show a fault in motion?** A sheet of pictures every 0.05 to 0.1 s of a sandbox case showed most faults: a shield that points to the side, a plank that stands up, a leg in the air. It did not show three kinds. A shield that the physics had 11 cm away from the picture looked right. A single jump between two pictures needed `check jumps`. And whether the fight is fair needed a test that plays badly on purpose.

[feats](feats.md) is a third way, for many enemies: moves as a table, zones and blades by measure, without a blade that stops.

What held without a change: `scene.plant` keeps the feet still while the body leans into a strike, `scene.fall` gives a fall that looks right, `bloodbit.trial` plays a whole duel as a test, and `bloodbit.Steady` keeps small steps the same on each computer.
