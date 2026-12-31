# Flat figures from outlines (package `pen`)

Flat paint inside one line of ink, like in a picture book. A figure is a list of points in the code, a movement is a rule, and the game draws all frames when it starts. No picture files, no models to download, and
the result is sharp in every size. An agent can draw a whole family of people and animals this way that really look like one family.
For machines, furniture and rock with light and shadow in large pixels take [`stipple`](stipple.md).

[pasture](../examples/pasture/pasture.blood) is made of nothing else: a shepherd, a herd of deer, trees and hills.

```blood
fn bird(t: f32) -> pen.Page {                                             // t goes from 0 to 1 in one round of the movement
    let page = pen.page(geo.vec2(80.0, 60.0), geo.vec2(40.0, 55.0))       // its size, and where 0,0 is: the feet
    page.shape(pen.points("-20,-20 -8,-34 12,-32 22,-20 8,-8 -12,-8"), 0xd9734a)
    page.mark(pen.points("-30,-14 0,-16 30,-14 30,0 -30,0"), 0xf3e2c3)    // a belly: it stays inside of the last shape
    page.shape(pen.points("20,-24 32,-19! 20,-16"), 0xe9b44c, edge: 1.0)
    page.eye(geo.vec2(13.0, -25.0), 2.6)
    page.on(pen.Spot { at: geo.vec2(-2.0, -24.0), turn: geo.sin(t * geo.TAU) * 0.6 })
    page.shape(pen.points("0,0 -18,-4 -26,4! -8,8"), 0xb6552f, edge: 1.0) // a wing that turns about its shoulder
    page
}

let frames = pen.sheet([bird(i.to_f32() / 12.0) for i in 0..12u32], grain: 2.0)
let arts = board.frames(mut app, frames, 12)                              // for the package `drawn`: sharp pictures
let art = pixel.frames(frames, 12)                                        // or for `pixel`, with a grain below 1: large pixels
```

- **Points** are `x,y` with y down. A curve goes softly through them, and `!` makes a corner.
- `page.shape` is paint, `page.mark` a second colour inside it, `page.line` a stroke of the pen that swells and runs out.
- `edge` draws a thin line round a part that lies over others. Leave it out where two parts of the same coat should melt together.
- `page.on(Spot)` moves, turns and mirrors all that follows, in the measures of that part.
- `pen.limb` makes a leg from its joints, `pen.bend` finds the knee, `pen.step` moves a foot so that it does not slide, `pen.both` mirrors half a face, `pen.shade` makes a colour darker or lighter.

## How to draw a good one

1. **Draw one figure large, and show it.** A look that nobody approved is the most expensive mistake here.
2. **Start with the silhouette**, then the head, then a few pen strokes. Make the thing that names the figure larger than in life: the antlers, the hat, the beard.
3. **Give each kind its own outline.** A deer is not a cow with other numbers, and a shared skeleton for all animals always looks wrong.
4. **Write a movement as a rule of `t`.** Move the whole body: hips drop, the head nods, a strike is fast and everything else is slow. Let `t = 0` and `t = 1` be the same moment.
5. **Look at the whole row of frames**, enlarged. Most faults show in a single frame: a knee that bends the wrong way, a hand under the ground.
6. **Look again in the game**, near and far.

**The look**: no gradients and no light from a side. A second flat tone only for a belly or for the leg that is farther away. Slightly uneven curves, calm colours, dark brown ink in place of black. Two or three coats for each animal, so that a herd is not made of copies.

**More directions?** Draw a figure once from the side, once from the front and once from behind, and mirror the rest. Do not turn a 3D model and trace it: it keeps looking like a model.
