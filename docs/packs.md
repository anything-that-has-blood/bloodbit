# More content than memory

A game with some hundred megabytes needs nothing of this page. It is for the game with gigabytes: many models with long clips, music and voices, a way past thousands of things.
The example is [convoy](../examples/convoy/convoy.blood).

```blood
app.limit(400, 700)                       // megabytes: main memory, and the graphics card
app.prepare("castle", 5.0)                // needed in 5 seconds, so it is read after all that is needed earlier
let castle = app.model("castle", at: far)
app.clips(hero, "fight")                  // assets/fight.clips, for all heroes with this model
app.drop_clips(hero, "fight")             // and its memory goes
```

## Packed files

`tools/bit pack NAME` puts the models, clips, materials, pictures (`.picture`) and sounds of the finished game into a few packed files. Nothing changes in the code: `app.model("castle")` finds the model in either form.

- A pack is a file of at most 64 MB with parts of 256 KB. Each part is made small with zstd and has a checksum. The file `table` says what is where.
- A thread reads only the parts that somebody needs.
- **A small change of the game changes a small part**: `dist/NAME-packs` keeps the packs of the last time. Only new parts go into a new pack, and the old packs stay as they are. A pack with less than half in use is written again. Delete the folder to begin from the start.
- **A page of the web** (`tools/bit web`) with 50 MB or more gets its models, clips and sounds in parts too, from its own server, and the browser keeps them. The files that `start` reads with `app.bytes` come before the game, because a page cannot wait there.
- While you make the game, its loose files count, so that a change is seen at once. `tools/bit bundle assets to dist/packs` makes packs of any folder, and `BLOODBIT_BUNDLE=dist/packs` before a command plays with them.
- Letters (`.ttf`), tables, and pictures for menus (`.png` and the like) stay files of their own.

## What comes in parts

| Thing | What the game has at once | What comes when somebody needs it |
| --- | --- | --- |
| A model in a pack | limbs, clips with their lengths, their way over the ground and their steps, the room | corners, pictures, the turns of the limbs |
| A clip of more than 16 seconds | the same | pieces of 8 seconds round the moment that plays |
| A sound in a pack, and each file of more than 512 KB | how long it is | the file, or parts of 4 seconds while it plays |

So `app.scene.play`, `app.scene.playing`, `app.scene.stepped` and a way that comes from a clip give the same answers in the same turn, however late the disk is. **A tape gives the same end on each computer.**
Two things do wait for the disk: where a limb is (a hand that holds a sword), and the triangles that a ray meets (`app.pick`). Ask `app.ready(node)` before a rule uses them.
A model whose parts are late for half a second shows boxes with its size and its colour, until the true one comes.

A model with shapes of a face comes whole, as from a loose file.

## Clips apart from the model

`tools/bit apart hero Strike Parry to fight` takes these clips out of `assets/hero.model` into `assets/fight.clips`. Without names it takes all. `app.clips(node, "fight")` gives them to the model of a node. The names can be played in the same turn.
The limbs find each other by their names, so one set serves each model with the same skeleton.

## A limit that holds

`app.limit(memory, card)` counts models, their pictures and clips, and sounds, with what is on its way. When a new thing needs room:

1. What nobody showed for the longest time goes. It comes back by itself when a node shows it again.
2. When all is in use, pictures get half the size, far and large ones first. They grow again when there is room.
3. Only then a model keeps its boxes, and the engine says so once.

`app.weight()` gives the numbers of now. Meshes and pictures that the code of the game made do not count, because the engine cannot make them again.

The numbers are those of the content. The program itself, the driver of the card and the pictures that a frame needs come on top: about 200 MB of main memory of its own, some hundred MB that the driver maps, and 300 to 400 MB of the card at 1280x720.

**Measured** with the 10 GB of `convoy` (2,224 towers, 278 giants, 278 songs; 3.3 GB in packs) and `app.limit(300, 500)`, on an RTX 3070, three rides at 80 metres a second past all of it: 924 to 933 MB in main memory, 515 to 525 MB of it own memory of the program, and at most 1,009 MB on the card.
The computer was busy with about 50 other programs, so the times of the frames say little: the slowest one of a second was 32 to 34 ms in the middle, and 10 to 11 ms without the time that other programs had the processor.

```sh
blood run convoy_make.main --release -- 10 dist/convoy-large     # 3 minutes; delete the folder afterwards
printf '60 press 32\n' > dist/ride.txt
BLOODBIT_BUNDLE=dist/convoy-large BLOODBIT_MEASURE=1 BLOODBIT_WINDOW=1 BLOODBIT_HANDS=dist/ride.txt BLOODBIT_FRAMES=10700 sh tools/hidden.sh dist/convoy
```

## What comes first

What a node shows is needed in as many seconds as somebody with 20 metres a second takes to it. `app.prepare` says it for a model without a node. A request that nobody needs any more is taken back before it is read.

## See what has the memory

`tools/bit GAME report` tells it by kind and by name:

```
memory     612 MB, on the card 903 MB
  kinds    43 models 48.2 MB and 171.0 MB on the card, 6 clips 3.1 MB, 5 sounds 2.0 MB
  most     examples/convoy/t120.model 1.1 MB and 3.0 MB on the card, ...
```

`app.holdings()` gives the same list to the code of a game.
