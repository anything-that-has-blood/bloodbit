# Bodies that keep their balance

A push, a wave, the floor of a tram that brakes: a figure sways, takes a step, grabs a rail, or falls with its hands first. No clip shows that. Its muscles hold the clip that plays, and physics moves the body.

![Passengers of a tram that brakes](pictures/tram.png)

```blood
me.doll = .Some(app.scene.fall(hero, mut me.space, acts: true))                   // when the push comes; the clips go on

let mood = app.scene.act(mut doll, mut me.space, each, strong: 1.0, grabs: RAILS) // in each turn, after `play` or `stride`
me.space.step(each)
app.scene.limp(doll, mut me.space)

if mood == .Stands || mood == .Lies { me.walker.at = app.scene.rise(doll, mut me.space, 0.5) }    // back to the clip, softly
```

[`examples/tram`](../examples/tram/tram.blood) is a whole program. `tools/bit tram.cases open` has the moments to judge, with the brakes to try.

## What it does

| `Mood` | |
| --- | --- |
| `.Sways` | the feet stay, and the body comes back over them |
| `.Steps` | a foot goes to where the weight will be, as far as the leg is long |
| `.Falls` | the arms go to the ground or round the head, the head tucks in, and knees and hands make the fall slower |
| `.Lies` | the muscles are loose |
| `.Stands` | quiet on its feet |

`Nerve` says how much it can do. `strong` is 1 for an awake grown person, about 0.5 for one who is tired or hurt, and 0 drops like a sack. After `steps` steps in a row it gives up. `grabs` has the layers of bodies that its hands hold on to, and a hand lets go when more than `grip` newtons pull at it.

A grown figure catches a push of about 2.5 metres a second, with half the strength about 1.5. From about 3.5 on it falls, except when a rail is in reach. The same holds at 30, 60 and 144 turns a second.

## One limp arm

A hurt arm hangs down and swings from its weight, while the legs and the other arm go on with the clip.

```blood
me.arm = .Some(app.scene.fall(hero, mut me.space, part: "upperarm.l", speed: me.walker.speed))    // this limb and all that it carries

app.scene.stride(hero, me.walker.speed)                                                          // in each turn: first all that moves the figure
app.scene.tow(arm, mut me.space, app.seconds)                                                    // the shoulder takes the arm along; with a `Steady` before each step
me.space.step(app.seconds)
app.scene.limp(arm, mut me.space)

app.scene.soften(arm, mut me.space, 0.8)                                                         // well again: the clip has the arm back after so many seconds
```

- Each limb can be the part: a forearm, a leg, the head. More than one part can hang at the same time, each with a `Doll` of its own.
- The other limbs do not notice it: they stay where the clip has them, to the last bit. A thing that hangs on the hand goes along.
- The arm lies on the body and does not go through it: the limbs near it are bodies that only limp parts meet. What else stops it says `meets`, such as a wall. It does not push the figure away from there.
- A figure that is put elsewhere, or that turns round at once, takes the arm along as it hangs.
- Before the whole figure falls, give the part back: `scene.soften(arm, mut me.space, 0.0)`. `scene.rise` ends a part too.
- After a fall in `tram` an arm hangs for some seconds. The case `arm` shows it alone: `tools/bit 'tram.cases#arm' open`.

## Good to know

- **Only while something happens.** A figure costs bodies and joints as long as it has a `Doll`, so give it one when the push comes, and take it away with `scene.rise`. Those in peace play their clips. One with 20 bodies costs about 0.1 ms in a turn on one thread of a Xeon with 2.3 GHz, nearly all of it in `space.step`.
- **A push for the whole body**: `for body in doll.bodies() { space.set_speed(body, space.speed(body).add(push), space.spin(body)) }`. A blow on one limb is `space.push(doll.part(app.scene, "chest"), hard, at)`.
- **The names of the limbs count.** It looks for `head`, `foot` or `leg`, `arm` and `hand`, as the figures of [folk.md](folk.md) and most packs have them. Without feet it only falls, without arms it does not grab.
- **Joints bend as those of a person**, by the same names: a knee never to the front, an elbow never to the back, an arm round itself only so far, see [bump.md](bump.md#the-limbs-of-a-person). A limb with another name, such as a tail, bends a little to all sides.
- **Figures that bump into each other** each need a layer of their own: `layer: own, meets: 5 | others`. Their own limbs do not meet.
- It gets up with a soft change from how it lies to the clip that plays then. A model with a clip for that looks better: play it in the same turn as `rise`.
- **On a wall and round a planet** it does the same: "down" is `space.pull_at`, see [bump.md](bump.md#gravity-of-a-place). In `space.pulls` the pull may also be weaker or stronger than on the earth. In a space without `pulls` whose gravity goes down along y the muscles count with 9.81, however strong that is. [`examples/moonlet`](../examples/moonlet/moonlet.blood) pushes a knight on a small planet.
- A figure with short legs and a large head catches less: the knight of `moonlet` about 1 metre a second from behind, and less from the side.
- It is made for even ground. It does not see a hole or a stair before it steps there.
