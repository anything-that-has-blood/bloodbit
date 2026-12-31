# Shaded pixel art from code (package `stipple`)

Machines, pipes, furniture and icons that look as if somebody had painted them pixel by pixel, and caves of rock that a player can dig in. The game paints all of it when it starts: no picture files, no model, and
a change of one number shows at once. An agent can make a whole game of one family this way.

[burrow](../examples/burrow/burrow.blood) is made of nothing else: a digging machine in [80 lines](../examples/burrow/machine.blood), crystals, and seven kinds of rock.

![All shapes and all materials](pictures/stipple/shapes.png)

| I want | Take |
| --- | --- |
| A thing of metal, wood, stone or glass: machine, door, pipe, wheel, crate, icon, button | the brush: `stipple.canvas`, below |
| Rock, earth or old walls with a cave in it, also one that changes | [the rock painter](#rock-that-one-can-dig-in): `stipple.cave` |
| People and animals | not this: [sprites from words](sprites.md), or flat ones with [`pen`](pen.md) |
| A land of squares with slopes and water | `flat.Land`, see [pixel.md](pixel.md#a-land-that-changes-with-slopes). `stipple.ground_of` gives it this rock |

## The brush

```blood
fn boiler(turn: f32) -> stipple.Canvas {
    let page = stipple.canvas(64, 64)                                                // clear; a place counts from the left upper corner, y is down
    page.tube(stipple.points("8,60 8,14 30,14 30,24"), 3.0, ramp: stipple.COPPER, bend: 8.0)   // what is behind comes first
    page.block(geo.vec2(16.0, 24.0), geo.vec2(36.0, 34.0), ramp: stipple.BRASS, round: 4.0)
    page.sunk(geo.vec2(22.0, 42.0), geo.vec2(12.0, 10.0), 0x20100a)                  // a dark opening with an edge that catches light
    page.halo(geo.vec2(28.0, 48.0), 9.0, 0xff9030)                                   // fire in it
    page.gear(geo.vec2(46.0, 38.0), 9.0, 10, ramp: stipple.STEEL, hollow: 3.0, turn: turn)
    for at in stipple.points("19,27 48,27 19,54 48,54") { page.rivet(at) }
    page
}

let frames = [boiler(i.to_f32() / 8.0 * geo.TAU / 5.0) for i in 0..8u32]             // a wheel with 5 spokes looks the same after a fifth of a round
let art = pixel.frames(stipple.sheet(frames), 8)                                     // for `pixel`
let arts = board.frames(mut app, stipple.sheet(frames), 8)                           // or for `drawn`
let texture = app.scene.texture(boiler(0.0).pixels())                                // or for a material, an icon of a menu, a window
```

Each shape takes the same `Paint` at its end, and a call names only what differs:

| | |
| --- | --- |
| `ramp` | The material: five tones from dark to light. `BRASS`, `COPPER`, `GOLD`, `STEEL`, `IRON`, `RUST`, `WOOD`, `STONE`, `LEAF`, `CRYSTAL`, `RED`, or `stipple.ramp(0x4060a0)` from one colour |
| `bevel`, `relief` | How wide the slanted edge is and how strongly it takes the light. **A bevel of nearly the radius makes a ball**, one of 2 a flat plate |
| `even`, `fall` | The tone of the middle, and how much darker the lower end is |
| `grain`, `dither` | How rough it is, and how two tones mix as dots. Both 0: clean bands |
| `round`, `bend`, `sag` | Corners of a block, turns of a tube, and the bent rims of a round body |
| `hollow` | Only a frame. A wheel with `hollow` has `spokes`, and `turn` turns it |
| `line` | The dark line round it. `.None` for a part that lies in another one, such as glass in its ring |
| `alpha` | Less than 1 lets shine through what is below |

- `block`, `disc`, `oval`, `polygon`, `arch`, `gear`, `tube`, `collar` (a ring on a tube), `lathe` (a round body that stands: boiler, vase, column), `line`, `rivet`, `sunk`, `halo`.
- **A shape that is missing** is one rule: `page.shape(low, high, paint) { at => ... }` tells how far a place is from the shape, less than 0 inside. `stipple.to_box`, `to_line` and `to_corners` give such distances. The smaller of
  two joins them, the larger one of `a` and `-b` cuts b out of a. So a crescent is `std.f32.max(to_disc, -to_other_disc)`.
- `page.put(other, x, y)` lays one canvas on another, also mirrored: build parts once and put them together. `page.distant(haze, 0.5)` is the same thing far away. `page.at` and `page.dot` are single pixels, and `stipple.tone` picks the
  tone of a material for a light.

### So that it looks good

1. **Look at a picture first**: found or generated, it tells the outline, the parts and the colours. Name the parts from back to front, and each becomes one or two calls.
2. **Few materials**: two or three ramps in one thing, and a bright one only where the player shall look. The line and the shadows of all ramps go to the same `stipple.INK`, which holds a game together.
3. **One light**: it comes from above and from the left, everywhere. So do not turn a finished sprite with `turn: ...`, which turns its light too. Paint a frame for each direction as `burrow` does with its drill: 96 frames of 72 x 72 pixels.
4. **Large shapes, then small ones**: outline, then one band or pipe across it, then rivets. When it looks empty, add a shadow or a pipe and no noise.
5. **One size of pixel**: never show a canvas with a `size` that is no whole number, and paint small things small in place of making large ones smaller.
6. Look at the picture after each part: `tools/bit GAME look`, with the live game it takes some seconds.

## Rock that one can dig in

![The seven kinds of rock](pictures/stipple/rock.png)

```blood
let ground = stipple.ground(960, 540)                                                // all rock, one square for each pixel
ground.carve(stipple.points("70,70 250,50 330,100 320,190 80,190"), 9.0)             // a room between corners, with an edge that wanders by 9 pixels
ground.pave(stipple.points("90,180 310,180"))                                        // an even floor in it, for somebody who walks
let lamp = stipple.Lamp { at: geo.vec2(200.0, 110.0), reach: 150.0, colour: 0xffc878 }
me.cave = stipple.cave(stipple.Site { ground, style: stipple.MOSS, lamps: [lamp] })
me.rock = pixel.frames(me.cave.picture().pixels())                                   // in `start`; then `screen.art(me.rock, middle)` in each turn

let area = me.cave.dig(at, 14.0)                                                     // a round hole; `fill` puts rock back
if !area.is_empty() { me.rock.patch(me.cave.pixels(area), area.x, area.y) }          // only this part of the picture is new
```

- **Only the map matters.** `cave.ground.at(x, y)` tells the rules what is solid. Stones, floors with plants, icicles and the wall behind come from it, and the same map with the same floors gives the same picture,
  no matter in which order the holes came. So a saved game keeps the map and the floors, and no picture.
- **More than a round hole**: change `cave.ground` with `set`, `box`, `disc`, `carve` or `pave`, then call `cave.repaint(area)` with the place.
- **From a map of squares**: `stipple.ground_of(numbers, across, 16) { number => number == 1 }` makes 16 pixels of each square.
- **Floors**: each upper edge that is wide enough gets earth and plants. `floors: .Some([line, line])` takes only these, and `.Some([])` none. They are found once, when the cave is made: a new tunnel stays bare rock until the cave is painted anew. Keep `ground.floors()` from the start and give it
  again, when a loaded game must look as before.
- **A sky or a wall of your own**: `wall: false` leaves the open places clear.
- **Rock without an end**: `margin: 40` lets the border fade into `stipple.surroundings(style)`, a square of 512 pixels that repeats without a seam. Lay it so that the dot (x, y) of the world gets its dot (x mod 512, y mod 512).
- **Light**: `lamps` shine on rock and wall at once and stop at rock. They are painted into the picture. A lamp that moves is one of [`pixel`](pixel.md#painting) or [`drawn`](drawn.md) over it.
- **In `drawn`** the picture is one for the graphics card: `let pixels = cave.picture().pixels()`, `pixels.single = true`, `board.frames(mut app, pixels)`, then `board.patch(mut app, art, cave.pixels(area), area.x.to_u32(), area.y.to_u32())`.

### A kind of rock of your own

A kind is a `Style`: numbers and colours, never new code. Begin with the nearest one and change a part of it:

```blood
const LAVA: stipple.Style = stipple.Style { spark: .Cracks, sparks: [0x802010, 0xd04818, 0xff9030, 0xffe080], ..stipple.CRAGS }
```

`rock` has the stones: `form` (stones or blocks), `size`, `angular` (0 is a pebble, 1 a broken block), `ridge` and `last` (how far light goes into the rock), the ramps `warm` at the edge and `cold` behind it, and `night` for the deep. `floor` has the earth and what
grows on it, `ceiling` what hangs from it, `wall` the slabs behind, and `spark` light in the rock. A `Tint` puts a stain of colour or a shaft into the wall. All fields are explained in [style.blood](../packages/stipple/style.blood), and
[styles.blood](../packages/stipple/styles.blood) has the seven that are ready. Take the ramps from a picture that you like.

### A large cave

Painting takes time, so give it to another thread and show the old picture or a cover until it is there ([jobs.md](jobs.md)):

```blood
fn job(box: u64) { let _ = bloodbit.work_on<stipple.Painting>(box) }                 // in the game

me.painting = .Some(app.beside(stipple.painting(site), name: "rock"))
if me.painting is .Some(away) { if move app.back(away) is .Some(back) { let (painting, _) = move back; me.cave = move painting.cave; me.painting = .None } }
```

## Measured

One thread, release, on an AMD Ryzen 7 5700X with other work beside it: `blood build burrow.measure.main --release -o dist/measure-rock`.

| What | Time |
| --- | --- |
| A cave of 1000 x 500 pixels | 230 to 290 ms |
| `dig` with a radius of 13 pixels, picture and light | 5 to 7 ms |

So a drill digs when it moved some pixels, and not in each turn: `burrow` does it each 4 pixels.

## Limits

- It is for large pixels, seen from the side. A canvas that is made larger does not get finer.
- `pixel` knows no half clear pixels: what covers less than half is left out there. A `halo` over nothing becomes a disc with a hard edge, so paint it over something, or take `screen.light`. `drawn` and textures show it softly.
- A cave needs 25 bytes or more for each pixel. Up to about 2000 x 1000 it is one cave. A larger world is made of several with `margin`, side by side.
- Rock that is dug away does not fall down by itself.
