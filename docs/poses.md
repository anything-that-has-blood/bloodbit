# Movement from words

Write a few poses, get a clip. It works for a person, an animal and anything else with bones, and it needs no other program and no graphics card. Good for what stands and does something: bow, sit, point, wave, look round, get hit, and for hands that must be at an exact place. For a walk in guard or with something in the hands there is [`walk`](#a-walk-in-guard). For all other walking, and when a person should move like a real one, take [a sentence, clips or `prowl`](rigging.md#movement).

```
# bow.poses
clip Bow
0    rest
0.8  spine forward 28, head forward 10, upper_arm.l forward 20, hand.r at 0.02 0.6 0.09, fist.r 0.2
1.5  same, head forward 14
2.4  rest
```

```sh
tools/bit add bow.poses --onto hero       # hero is a model with bones that is in the game
```

```
app.scene.play(hero, "Bow", once: true)
```

It makes the clip and a picture, `.cache/look/hero.png`. The upper row looks from the front, the lower one from the side, at the times of your poses. **Look at it, change a number, run it again**: the clip with the same name is replaced. Two or three rounds are normal.

![A fox stops, sits down and looks round](pictures/poses.png)

## The words

A line is a time in seconds, then orders with commas between them. Each line starts again from the first pose; `same` starts from the line before it, and a new number takes the place of the old one: after `spine forward 28`, `same, spine forward 32` means 32. Left and right, forward and back are those **of the figure**, not of the viewer.

| Order | What it does |
| --- | --- |
| `upper_arm.r forward 80` | Turns the bone so that its far end goes that way, in degrees. Ways: `forward back left right up down`, and `out in` for away from the body and towards it. All that hangs on the bone comes along |
| `head turn left 30` | Turns round the upright line, as when you say no |
| `lower_arm.r twist 40` | Turns the bone round its own length |
| `hand.r at 0.1 0.75 0.3` | The hand goes to this place and the arm bends for it: to the right, up, to the front. Numbers are parts of the height, 0 is the ground between the feet. Works for feet too |
| `hand.r on belly` | The hand lies on this part of the body and goes along when the body bends: `belly chest mouth eyes ear head hip knee`. Persons only |
| `hind_foot.l by 0.0 0.3 0.2` | The foot or hand goes this far away from where it is: to the right, up, to the front, in parts of the length of its own leg. `hips by 0 -0.4 0` moves the body the same way. So one file fits a fox and a horse |
| `move down 0.2` | Moves the whole body, in parts of the height. **The feet stay where they stand**, so the knees bend |
| `walk forward 0.5` | The feet of a person [walk on the spot](#a-walk-in-guard): `forward back left right`, and how far one round goes, in parts of the height |
| `fist.r 1` | Closes the hand: 0 as before, 1 a fist |
| `hand.r holds 0 1 0.3` | A stick, a sword or a torch in this fist points there: to the right, up, to the front. The hand and the lower arm turn for it. Give it with `at` |
| `hand.l shows 0 0 1` | The back of the hand, and a shield on that arm, looks there, as far as the lower arm can turn |
| `same`, `rest` | The line before, the first pose |

- **Bones** of a person have the same names here whatever the model calls them: `hips spine chest neck head`, and with `.l` or `.r`: `shoulder upper_arm lower_arm hand upper_leg lower_leg foot toes`. Without a side both move. Other creatures use their own names; a wrong name lists them all.
- **The first pose** is the clip with "idle" in its name, or how the model rests. `clip Bow over Guard` starts from the clip Guard.
- **One file, many clips**: each line `clip NAME` begins the next.

### Over another clip

`with` changes a clip while it moves. What you name is changed, all the rest stays. It closes the fists of a [clip from a sentence](rigging.md#a-movement-from-a-sentence):

```
clip fist with punch
0 fist.r 1, fist.l 0.8
```

One pose is enough: it holds for the whole clip. With more poses, the change grows and goes away. Give the new clip its own name.

### A walk in guard

`walk` moves the feet and the hips, and all above them stays as the pose has it: a shield up, a rifle at the shoulder, a tray in both hands. From the first pose to the last one each foot takes one step, so the last pose is `same`:

```
clip GuardAhead over Guard
0    walk forward 0.6, foot.l by 0 0 -0.08, foot.r by -0.02 0 0.1
0.57 same

clip GuardLeft over Guard
0    walk left 0.42, foot.l by -0.05 0 -0.04, foot.r by 0.04 0 0.03
0.5  same
```

- **How fast it goes** is the way through the time: 0.6 of 1.8 m in 0.57 s are 1.9 m/s.
- **The feet step round the places that they have in the pose.** Far apart, with `foot.l by`, they follow each other to the side and do not cross. Close together, or with a longer way, they cross, one before the other.
- The hips go up and down, over the foot that stands, and turn with a step ahead. They sink by themselves when a leg is too short for the step. A foot that stands goes with one speed.
- The left foot begins in each clip, so clips for all ways stay in step. `scene.stride` mixes them by the speed, and `scene.plant` lets the feet take turns when the way changes:

```
app.scene.stride(hero, walker.speed, stand: "Guard", walk: "GuardAhead", back: "GuardBack", left: "GuardLeft", right: "GuardRight")
app.scene.plant(hero, me.space)
```

[steel.poses](../examples/steel/make/steel.poses) has all four, and `tools/bit steel.cases level walk open` shows them.

### Places for a hand

For a person who stands upright: how far to the right, up and to the front the **wrist** comes. The hand points on from the lower arm; `hand.r up 40` bends it. The left hand has the same numbers with a minus before the first one. These places belong to the world, not to the body: for a part of the body take `on`.

| Where | `hand.r at` |
| --- | --- |
| Hangs beside the body | `0.15 0.45 0.02` |
| Raised beside the head, to wave | `0.24 0.88 0.08` |
| High over the head | `0.12 1.1 0.03` |
| Stretched to the front, to the side | `0.12 0.8 0.4`, `0.5 0.8 0.0` |
| On the ground before the feet | `0.06 0.06 0.25`, with `move down 0.3`, `move back 0.08`, `spine forward 58` |

A body bends only so far: `spine` forward 60, back 20, turn 40; `head` 40 up and down, turn 70.

<details>
<summary>Four to start from: wave, get hit, pick up, cheer</summary>

```
clip Wave
0    rest
0.4  hand.r at 0.26 0.9 0.08, head right 8
0.65 same, hand.r at 0.34 0.86 0.08
0.9  same, hand.r at 0.24 0.9 0.08
1.15 same, hand.r at 0.34 0.86 0.08
1.4  same, hand.r at 0.26 0.9 0.08
2.0  rest

clip Hit
0    rest
0.15 spine forward 35, head forward 15, move back 0.05, move down 0.08, hand on belly
0.7  same, spine forward 43
1.6  rest

clip Pick
0    rest
0.6  move down 0.3, move back 0.08, spine forward 58, head up 20, hand.r at 0.06 0.08 0.25
0.8  same, fist.r 0.8
1.5  hand.r at 0.08 0.65 0.22, fist.r 0.8, head down 15
2.0  same

clip Cheer
0    rest
0.25 move down 0.1, spine forward 15, fist 1, lower_arm forward 40
0.55 hand.r at 0.16 1.1 0.03, hand.l at -0.16 1.1 0.03, fist 1, spine back 8, head up 15
0.85 same, move down 0.06, hand.r at 0.18 0.95 0.08, hand.l at -0.18 0.95 0.08
1.1  same, move down 0, hand.r at 0.16 1.1 0.03, hand.l at -0.16 1.1 0.03
1.8  rest
```

</details>

## Good to know

- **A small language model on your own computer** can write these files too. We gave this page to one that fits on a card with 8 GB, and asked for six movements. Each took under two minutes, and it repaired its own mistakes from the error messages. Drinking and being out of breath came out well, a salute nearly, a punch and a shrug did not. A larger model, or your own eye on the picture, makes the difference. For whole movements of a person a [model that learned from recorded people](rigging.md#a-movement-from-a-sentence) is much better, and it fits on the same card.
- **Few poses.** Begin, the main pose, a moment later the same with a small change, the way back. The movement between them is smooth, and it stops where it turns back.
- **Quick there, slow back**: 0.3 to 0.8 seconds for the main movement. A small move the other way before it makes a jump or a blow strong.
- **More than one part moves.** Who points also turns the head; who bows lets the arms hang.
- **A hand that should be somewhere**: use `on` or `at`, not angles.
- **To sit**: `move down` with `move back`, and the spine forward. An animal needs `hips up 40`, and its hind feet `at` a place more to the front. [fox.poses](../examples/prowl/make/fox.poses) is a whole one.

