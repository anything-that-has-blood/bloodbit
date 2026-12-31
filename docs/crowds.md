# Many people

A crowd of figures with bones, of which no two look the same. [`examples/square`](../examples/square/square.blood) has 500 of them.

![A market square full of people](pictures/square.png)

```blood
let node = app.model("people")                         // one model with all heads, hats, coats and legs
app.scene.vary(node, 7, looks)                         // the look with the number 7: always the same one, on each system

let looks = bloodbit.Looks {
    parts: [
        ["Rogue_Head", "Knight_Head", "Knight_Head Knight_Helmet"]          // one of these heads, the last one with a helmet
        ["Rogue_Body", "Knight_Body"]
        ["", "", "Cape"]                                                    // two of three have no cape
    ]
    colours: [("Body Arm", [0xffffff, 0xffc9a0, 0xa8d0ff])]                 // one of these colours over coat and sleeves
    without: "Helmet Cape"                                                  // shapes that nobody has
    tall: 0.06                                                              // up to six in a hundred larger or smaller
}
```

A word means the limb with this name, or else all whose names contain it. A shape that no list names is always seen.

A part that is not seen costs nothing, and all figures with an equal part are drawn together, also in different colours. So a person needs no mesh and no material of its own.

## One model from several

`tools/bit mingle` puts the shapes of models with the same limbs into one:

```
tools/bit mingle trader:Rogue_ farmer:Barbarian_ guard:Knight_ to people
```

- Behind a colon stand words: only shapes whose names contain one of them come along. Without words all do.
- The first model gives the limbs, the bones and the clips. A model that somebody brought at another height gets the size of the first one.
- A shape with a name that is there already gets a `2` behind it. A picture that two models share is there one time.
- It writes the names of all shapes, for `Looks`. Say in `people.model.txt` what it was made of.

Models of one maker often have the same limbs, such as those of [KayKit](assets.md#figures-with-clips).

## What a figure costs

- The clips of all figures and their bones are counted [on all threads](jobs.md#what-the-engine-does-on-all-threads-by-itself).
- A figure keeps its place among the bones as long as it is seen. Only rows that changed go to the card.
- A figure that stands still, or that `scene.show` hides, costs nothing until it moves again.
- Limbs that carry nothing to see are not looked at for a picture.

## What the card leaves out

Figures with the same body are one draw. For the picture and for each shadow the card picks those that it needs, and how fine each one is ([drawing.md](drawing.md#now-the-card-picks-the-copies)).
500 people of `square` are 2.9 million triangles that way, not 6.1 million. A mesh needs 1,000 triangles or more to get coarser forms.

## Far figures

From 65 figures with clips on, small ones take a new pose less often. Their place is new in each picture, and head, hat and sword ride along; only the limbs wait.

| Part of the height of the picture | A new pose |
| --- | --- |
| one of the 64 largest, or more than a tenth | in each turn |
| up to a tenth | in every 2nd turn |
| up to a twentieth | in every 4th turn |
| up to a fortieth | in every 8th turn |

500 figures that walk need 4.6 ms in place of 12.3 ms on one thread that way (Xeon with 2.3 GHz), and most of it runs [on all threads](jobs.md#what-the-engine-does-on-all-threads-by-itself).

- `app.scene.sparing = .{ whole: 200, small: 0.05 }` says how many always move fully, and what counts as small. With `whole: 1000000` each figure moves in each turn.
- The largest view counts when more than one camera shows the scene.
- `gaze`, `reach`, `plant`, `sway` and `drape` do nothing in a turn in which the pose waits, so a game calls them in each turn as always. `stride`, `stepped`, `marked` and `moved` count in each turn, whatever the pose does. The feet that `stride` holds on their spot are those of figures that move fully.
- Where a hand or a foot of a small figure is depends on the camera then. A game whose rules ask for that, and that must be the same on several computers, sets `whole` high enough.
- `app.scene.figures()` says how many figures take a new pose how often.

### Very far: no bones of their own

A figure below a twentieth of the height of the picture has no bones. All that are in the same sixtieth of a second of the same clip show one pose. It is counted one time and then stays for as long as somebody comes back to it.
A person of 36 pixels keeps the head, the clothes, the colours, the size and the draw that it has from near.

2,000 people in the view of `square`, two of three walk, 1,194 of them are far. Intel Xeon with 2.3 GHz, a busy computer, the middle of 120 turns, without the drawing:

| | All with bones | The far ones without |
| --- | --- | --- |
| Bones that a turn counts | 167,283 | 107,367 |
| Bytes of bones that go to the card in a turn | 50.3 MB | 15.0 MB |
| From the scene to the stage, one thread | 60 ms | 23 ms |
| The same on 4 threads | 61 ms | 20 ms |
| 500 people, one thread | 4.7 ms | 2.8 ms |

Three things together do that: the far ones share poses, only the bones that changed go to the card and not also the rows between them, and a new pose of a small figure looks only at its hat and its sword and not at all limbs.
What is left on the way to the stage belongs mostly to the 806 people who are near, and [the next part](#near-bones-only-for-what-is-seen) makes that cheaper.

**Nobody sees the change**, because it comes together with a new pose. 80 people stood just behind the change, in a picture of 1280 x 720. Pixels that differ by more than 8 of 255:

| Between | Pixels |
| --- | --- |
| bones of their own and none, in the same turn | 5,079 |
| two turns, one after the other, with bones of their own | 9,261 |
| a pose and the next one, four turns later | 23,384 |

- `app.scene.sparing.far = 0.0` gives each figure its own bones, a larger number begins nearer to the camera. A scene with no more figures than `whole` never does it.
- Only the picture knows of it. The limbs in the scene stand as before, so a hat or a sword stays in its place, and the rules of a game see no difference.
- A figure keeps its own bones while anything else than one or two clips moves it: a clip for a part, `gaze`, `reach`, a limb that the game turns, a face that shows something, a fall.
- Clothes of `scene.wear` share poses as their figure does ([below](#clothes-of-far-figures)).
- A flat picture for each figure was not made: people who all look different would need one each, and most of the work above is in the bones.

### Clothes of far figures

Clothes of `scene.wear` stand as the limbs of their figure, so those of far figures with the same clip and moment share a pose too. In a crowd the clothes of all figures, near ones too, also follow their node, and nobody looks at each of their limbs.

The same 2,000 people, each with a hat, a cape, a coat and sleeves of a second model. Apple M4 Pro, a busy computer, before and after in turns, 240 turns, the median of five runs, without the drawing:

| | Clothes with bones of their own | Shared |
| --- | --- | --- |
| Clothes take the stand of the limbs, one thread | 2.9 ms | 1.4 ms |
| The bones | 5.0 ms | 2.8 ms |
| The places of the copies | 10.1 ms | 3.3 ms |
| All three, the mean of all turns | 12.2 ms | 5.9 ms |
| Bytes of bones that go to the card in the last turn | 2.8 MB | 1.6 MB |

500 people in such clothes in a picture of 1280 x 720: 4,372 pixels differ by more than 8 of 255 from those with bones of their own. From one turn to the next it is 92,755.

- Clothes whose limb the game turns, or that play a clip themselves, keep bones of their own. So do those of a figure that does.
- A limb that only the clothes have, such as a strap, must stand as in their model.

### Near: bones only for what is seen

A person of `square` has 76 limbs with shapes on five skeletons, 205 bones in all, and shows only a few of these shapes. Each figure has bones only for the shapes that are seen, and of these only the ones that a corner hangs on: about 20.
A hidden head, coat or hat costs nothing, neither on the processor nor on the way to the card.

The same 2,000 people as above. Intel Xeon with 2.3 GHz, a busy computer, before and after in turns, the middle of 120 turns, the median of three runs, without the drawing:

| | Bones for all shapes | Only for those that are seen |
| --- | --- | --- |
| Bones that a turn counts | 107,010 | 10,440 |
| Bytes of bones that go to the card in a turn | 15.1 MB | 1.6 MB |
| The bones, one thread | 18.0 ms | 3.2 ms |
| The places of the copies, one thread | 9.5 ms | 2.7 ms |
| From the scene to the stage, one thread | 27.7 ms | 8.0 ms |
| The same on 4 threads | 29.3 ms | 8.3 ms |
| 500 people, one thread | 3.3 ms | 0.9 ms |

- `scene.show` of a shape gives the figure other bones in the next picture. A game does nothing for that, and a mesh that gets other corners is looked at again.
- The bones of near figures and the poses that far ones share have rows of their own in the picture for the card. Mixed, as after a load, the same 2,000 people sent 3.5 MB in a turn.
- In a crowd the copies of a near figure follow its node, as those of a far one do, so nobody looks at its 76 limbs in each turn.
- The bones of clothes and body stay apart when their skeletons differ. Those of `people.model` have the same names, but each body has its own size, up to 20 cm apart.

### Clips: only the limbs that move

A clip of `people.model` moves 21 to 32 of its 76 limbs; most of the others only carry a hat, a coat or a sword. Limbs that no clip of a figure moves are not mixed, and a pose writes only the limbs that stand in another way than after the last one.
All stand where they stood before, to the last bit, on each number of threads and after a saved game. A game that turns a limb itself gets it back into its clip with the next pose, as always.

The clips of 2,000 people in the view of `square`, two of three walk, 819 poses in a turn. Apple M4 Pro, a busy computer, before and after in turns, the middle of 240 turns, the median of five runs:

| | All limbs | Only those that move |
| --- | --- | --- |
| One thread | 2.39 ms | 2.05 ms |
| 4 threads | 1.23 ms | 1.10 ms |

What is left is the work of the clips themselves: finding the keys, turning between them, and the way to the nodes of the limbs, which lie far apart in the memory.

### What each form costs

`tools/bit GAME report` tells it below the line that starts with `figures`, as the mean of the turns that it measured. `app.figure_forms()` gives the numbers of the last turn to a game. Here `square` with 2,000 people:

```
figures    2000 with clips: 253 take a new pose in each turn, 601 in every 2nd, 1128 in every 4th and 18 in every 8th, 827 did in the last one (`scene.sparing`)
  252 each turn: 252 new poses a turn, 5035 bones, 472 KB
  605 every 2nd turn: 303 new poses a turn, 6055 bones, 568 KB
  1143 far: 284 new poses a turn, they share 498, 1606 bones, 151 KB
  2.2 MB of bones go to the card in a turn, with what lies between them
```
