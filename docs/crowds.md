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
