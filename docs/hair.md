# Hair and fur

The optional package `fur` has two kinds. **Hair of strands** is for a head: each strand is there, hangs, swings and shines. **Shells** are for an animal: a short coat in layers, without a motion of single hairs.

![Two heads with hair of strands](pictures/tress.png)

```blood
hair: fur.Hair                                                                    // a field of the game

let cut = fur.Cut { length: 0.36, strands: 9000, colour: 0x35231a, tips: 0x6e4a30, parted: 0.9, clear: [(skull, 0.105), (neck, 0.06)] }
let hair = fur.Hair.grow(mut app.scene, head, cut, node) { at => at.y > 0.07 }    // `head` is a stage.Mesh, `node` carries the hair

me.hair.live(mut app.scene, app.seconds)                                          // in `turn`, after the head has its place
```

[`examples/tress`](../examples/tress/tress.blood) is a whole program. `tools/bit tress.cases open` has the moments to judge, with the numbers to try.

## What makes the look

| Field | |
| --- | --- |
| `length`, `strands`, `width` | metres, how many near the camera, and how thick each is |
| `colour`, `tips` | at the skin and at the ends |
| `comb`, `parted`, `fall` | the way in which it leaves the skin, to both sides of the middle, and how soon it bends down |
| `curl`, `curls`, `locks`, `thick` | how wide a curl is, how many a strand has, how much strands draw together, and how high they lie |
| `stiff`, `drag`, `heavy` | how it swings. They may change at any time: `me.hair.cut.stiff = 2.0` |
| `air` | how much of the wind of the scene it feels, see [sky.md](sky.md#wind). A third value of `live` is one more push |
| `clear` | up to eight balls that it stays out of, seen from the node |

- The node may be a limb: `app.scene.find(hero, "head")`. The mesh is then the scalp as that limb sees it.
- The light runs along a strand in two bands, a pale one and one in its colour, and lamps behind the head shine through. Hair throws a shadow, also on itself.
- 48 guides have weight and are counted on the processor. The card moves all other strands between the three nearest guides, so the number of strands costs the processor nothing.

## Far away, and on weak cards

Hair has three forms. After `near` metres (2.5) a quarter of the strands is left, wider ones, and after three times of that a sixteenth. The last form keeps its shape and does not swing.
`me.hair.forms_from(mut app.scene, 1)` begins with the second form also near the camera, 2 with the last. Offer it with the other settings of the picture.
Under the strands the skin has the colour of the roots, so it does not shine through.

## Shells

`fur.Coat.new(mut app.scene, mesh, fur.Style { length: 0.21, layers: 32 })` lets a coat grow on a mesh with UVs, see [api.md](api.md) and [`plush`](../examples/plush/plush.blood).
