# How to make a fight with swords

The technique behind [steel](../examples/steel/steel.blood) (by clips) and [sinew](../examples/sinew/sinew.blood) (by muscles), and what broke on the way. [fighting.md](fighting.md) compares the two, with their costs, and lists the gaps of the engine. For blows without a blade that stops, take [`feats.Fight`](feats.md) and stop here.

## What we learned

1. **Decide first who has the last word about the body.** In steel the clip has it, and physics may only stop it. In sinew the muscles have it, and no clip plays. The hard faults of steel came from the moment in which one gives the body to the other.
2. **A blade never tests where it is. It tests the way it went.** At 30 m/s a blade goes half a metre in a turn, and a shield is 3.5 cm thick.
3. **What the player sees and what the physics has must be the same shape at the same place.** A shield 11 cm beside its body looked right in each picture and felt wrong in each fight.
4. **A muscle is always late.** Do not make it stronger: give it the place where the hand will be when it arrives.
5. **A row of joints needs small steps, not strong joints.** 240 steps in a second carry a person of 77 kg, 60 do not.
6. **A body does not balance by itself.** Something must take steps, or pull. Say how strong the pull is, and measure it.
7. **A contact is felt because time stops.** The stop of 0.07 to 0.13 s does more than sparks and shaking.
8. **Test with players who play badly.** One who presses only one button and one who walks backwards for 5 s each broke a version that the bots had passed.
9. **Look at frames, not at the end of a fight.** Then let somebody look who did not build it. Another agent did that three times, and each time it found faults that all tests had passed.

## What both share

The package [`fray`](../packages/fray) has all that is the same, so only the way of moving differs.

- **One table of 14 limbs** (`fray.limbs()`): the joint, the middle, the size and the weight of each. Physics, rules, wounds and figure all read it.
- **Two helpers for arms and legs**: `fray.bent` gives the ways of the upper and the lower limb to a place (two bones and one bend), `fray.hung` the turn of a limb that points along a way.
- **`fray.Suit` joins a skinned figure to the 14 bodies**, in both directions: `wear` puts the bones where the bodies are (sinew), `body` says where a clip has each limb (steel). It measures once, in the rest pose, how each bone is turned against its body. So any person with the usual names of bones fits.
- **The figure**: a picture, a shape from it, bones for the shape ([rigging.md](rigging.md)). A first version from plain shapes was quick, but it did not look like a person. The fingers close round the hilt in code (`Suit.grip`), over any clip.
- **The opponent** (`fray.Mind`) chooses a plan, such as go near, show, strike, shield or rest. A few lines in each game (`bot.blood`) change the plan into the inputs of a player. It sees an attack 0.12 to 0.42 s late, and a hard one 0.22 s later than that. Its own attack is shown before it lands. When the same strike comes again and again, it learns to parry it.
- **One list of events** (`feats.Event`): the rules write it, and picture, sound, rumble and blood read it. So no hit can be silent in one game and loud in the other.

## By clips: the blade stops

The order of one turn, in `Steel.turn`:

1. **Rules.** `Duel.decide` counts times, breath and places. It knows nothing of the figure. The [moves](../examples/steel/moves.toml) are a text file: when a blade is sharp, when the next press counts, what it costs. A press waits up to 0.35 s for its moment.
2. **Clips.** The figure plays what the rules say. `scene.give_way` and `scene.plant` come over it.
3. **Contact.** `Duel.meet` reads where the 14 limbs, the shield and the sword of both stand now and stood before. It cuts the turn into four parts, puts limbs and shields where they are in each part, and sweeps the blade along its arc with `feats.swung`. That gives the first touch, its place, and how much of the way was free.
4. **Back to the touch.** `Suit.go_back` takes the pose back to that share of the way. The picture shows the blade at the shield and never behind it.
5. **Stop.** The clip stands for 0.07 to 0.13 s: `scene.pace(node, 0.0)`, and the pose is held.
6. **Give way.** `feats.give` jolts the limb that was met, the arm behind the shield, and the arm that struck.
7. **On.** `scene.ease` goes from the held pose into the clip in 0.1 s. Without it the blade jumped 0.7 m through the shield in one turn.
8. **Death.** The clip plays for 0.24 s, so that the knees bend. Then `scene.fall` lets go, with the push of the blow. Sword and shield become bodies of their own.

- **The poses are words** ([steel.poses](../examples/steel/make/steel.poses), [poses.md](poses.md)). Say where the hand is **and** where the blade points (`hand.r holds 0.25 0.02 1`). The place of the hand alone leaves the sword anywhere.
- **The walk in guard is four clips of one round**, from the order [`walk`](poses.md#a-walk-in-guard). `scene.stride` mixes them by how fast the fighter really went (`Knight.went`), so nobody treads on the spot at a wall. The way changes each 0.2 to 0.9 s, so the clips alone let the feet slide 20 %: `scene.plant` keeps one foot down until the other one stands.
- **Keep the two apart.** A clip knows nothing of the other fighter. At 0.95 m an arm went through a shield. At 1.25 m no limb stands in the other one in 14,000 turns.
- **Read the poses after `plant` and `give_way`**, and change nothing after the contact. A line that bends a limb later makes picture and physics differ.

## By muscles: the body does it

**Set up.** 14 bodies on pins, a sword of 1.2 kg welded to the hand and a shield of 3 kg to the lower arm. The blade is `quick: true`. The own sword and the own shield meet each other, else the blade cuts through the own guard.

**Each step** (240 in a second) gives each joint an aim, in this order: hidden hand, legs, chest and sword arm, shield arm.

- **A muscle** is `space.hold(link, haste, force, aim)`. The force is that of a person: hip 320 Nm, knee 260, chest 260, shoulder 170, elbow 110, wrist 60. The haste says how fast the limb is: legs 60, shield arm 20, sword arm 16 in guard and 26 in a swing.
- **Count the aim from the turn that the upper limb should have**, not from the one that it has. Else each limb pushes the one before it away, and the row falls over.
- **The sword arm.** The mouse or the stick is a point on a ball round the shoulder. `led` follows this point no faster than an arm can speed up. The muscles get the place of `led` one moment later (`1 / haste`). That took the blade from 1.7 radians behind the hand to 0.4 to 0.9.
- **Spread one turn of the mouse over its four steps.** Else the arm gets one jerk and three steps of nothing.
- **The edge turns into the way of the swing.** Only a fast swing does that, so a slow blade does not spin. When blade and lower arm lie in one line, the turn of the hand is free: give it a second way that never lies along the blade.
- **The feet.** A foot stands until the body has left it 10 cm behind (16 cm when the fighter stands). Then it goes in 0.27 s to where the body will be in 0.22 s. A push counts into that place, so a stagger is only a step that somebody did not want. Never two feet at once.
- **The hidden hand** is a body that meets nothing, on a pin to the hips with a pull that ends (`pulls`). It is as strong as the square of `steady`. A hard hit takes `steady` away, so a fighter falls because of the hit and not because of a rule. `space.strain` measures how hard it works; [the numbers](fighting.md#what-each-way-costs) belong into the report of each such game.
- **To get up**: hips up, legs under them, one knee, both feet. Ask for a straight body before the fighter counts as standing, and ask for less the longer it takes. Else one stands up in a lean, or never.

**Harm comes from the contact.** `space.knocks` has the place and the speed of each touch.

- The way of the blade counts from **before** the step, because the contact changes it.
- Harm = (speed² - 5²) x 0.16 x how straight the edge goes x the worth of the limb. Below 5 m/s the coat stops it. The flat of the blade counts a quarter.
- A limb comes off when the edge goes straight, the blade is faster than 8 m/s, and the limb had enough harm before. Cut the joint nearest to the hit with `space.cut`, and the skin with `scene.sever`.
- After a hit the limb is loose for 0.3 s (0.12 of its force). That shows a stagger better than any push.

## What makes a hit feel like one

| Part | How |
| --- | --- |
| Time | the clips stop for 0.07 to 0.13 s; a parry or a cut limb slows all to 0.3 for a moment |
| Body | `scene.jolt` on the limb that was met, and on the arm that struck |
| Sound | another sound for each deed, louder with the speed; the blade whistles above 9 m/s |
| Camera and hands | one shake and one rumble, with the strength of the hit |
| Marks | sparks on iron, dust from cloth, blood the way the blade went. It stays on the skin (`scene.stain`), on the blade and on the floor, and boots carry it on |

Call `scene.severable` and `scene.stainable` at the start. Else the first cut waits for a shader.

**The camera** has a price for 25 angles, and `Show.clear` takes the cheapest: near to the wished one, inside the yard, not at a wall, one fighter beside the other. In a corner it looks from higher up. When the short way round leads through a fighter, it takes the long one. A camera that only keeps its angle hid the opponent in up to 36 % of the turns at a wall. Now it is under 2 %.

## Which check finds which fault

| The fault | What found it | What did not |
| --- | --- | --- |
| A blade goes through a shield | a test with many angles and speeds, and the raised shield as a wall | playing: 5 of 40 swings look like bad luck |
| A limb that jumps for one turn | `tools/bit GAME check jumps` | a sheet of pictures: the jump lies between two of them |
| A bad pose, a leg in the air, a shield to the side | a sheet of nine pictures, 0.05 to 0.1 s apart, of a [sandbox case](sandbox.md) | numbers |
| Feet that slide | `check motion` | a picture that stands still |
| Picture and physics differ | a test that measures both places | all pictures |
| Joints that open or shake, bodies that fly off | promises (`fn promises`) in 1,000 sessions of bots | one fight |
| One trick always wins | a test that plays only this trick, 24 to 40 fights | bots by chance, and good players |
| A silent or a still hit | `feel hit show.landed` | the eye, which is used to it |
| The camera sees one fighter only | a test that measures the angle between both, at walls and in corners | a fight in the middle of the yard |
| A sword that feels late | a test: radians between hand and blade | `feel`, which presses buttons only |

- **Measure a change of the fight with 20 or more fights of two bots of equal skill**: the length of the middle fight and who wins. Equal to the last bit means that nothing changed. Judge a new setting by fights that did not choose it.
- **The same input must give the same fight.** So count angles with `geo.sin` and its like, not with those of the system.

## What broke, why, and the repair

The faults that cost the most time. [The full list](fighting.md#gaps-that-these-games-found) has the commits.

| It looked like this | The cause | The repair |
| --- | --- | --- |
| The body on muscles explodes, parts at 1e33 m | a row of joints under load at 60 steps a second | 240 steps, and joints in `bump` that stay firm there |
| The blade is on the other side of the shield | only bodies without weight stopped a fast body | `quick: true` for bodies, `space.swing` for clips |
| After a block the sword jumps through the shield | the clip went on from where it would have been | hold the pose, then `scene.ease` |
| The swing comes long after the mouse | the muscle got the present place of the hand | `led`: plan the way and aim ahead |
| Feet slide while a fighter goes round the other | a clip for standing on a body that moves | `scene.plant` takes steps, and a clip for each way walks |
| A fighter shakes by 7 degrees while he looks at the other | `geo.angle_between` gave a whole turn for almost nothing | repaired in `geo` |
| A foot steps two times to the same place | `ease` and `plant` both counted the same bend | each now knows what the other did |
| The dead have a leg in the air | the knee had one limit for all ways | tendons in the knee; for new bodies take `space.limb` |
| A head rolls through the yard for 7 s | its body was a ball | a box |
| Who walks back falls after 2.5 s | the feet came too late at 1.7 m/s | at most 1.4 m/s, and a test that walks all eight ways |
| Two fighters climb on each other | one walked onto the one who lay there | nobody walks nearer to a fighter who is down |

## For the next one

- **Take the parts that did not exist when we began.** `space.limb` for knees and elbows in place of pins, `scene.fall` with `part` for one limp arm, and [`space.strider`](stride.md) for legs that carry the weight themselves. Sinew has none of them yet.
- **Build the riskiest contact first, alone**: one swing against one shield, one arm against one post. Look at it frame by frame before you go on.
- **Write the sandbox cases early**, one for each swing, block, stagger, cut and death. They open one moment in seconds, for you and for the person who judges it.
- **Begin with the final figure early.** Poses, grips and the size of the bodies all changed when the real people came.
- **Choose clips when players shall learn times, muscles when each moment shall be new.** Muscles cost four times as much per turn (1.29 ms and 0.29 ms) and most of the work went into standing, not into fighting.
