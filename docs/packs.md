# More content than memory

A game with some hundred megabytes needs nothing of this page. It is for the game with gigabytes: many models with long clips, music and voices, a way past thousands of things.
The example is [convoy](../examples/convoy/convoy.blood).

```blood
app.limit(400, 700)                       // megabytes: main memory, and the graphics card
app.prepare("castle", 5.0)                // needed in 5 seconds, so it is read after all that is needed earlier
let castle = app.model("castle", at: far)
app.clips(hero, "fight")                  // assets/fight.clips, for all heroes with this model
app.drop_clips(hero, "fight")             // and its memory goes
app.download("coast", ["models/coast/"])  // stays on the disk, for a game with its packs on a server
```

## Packed files

`tools/bit pack NAME` puts the models, clips, materials, pictures (`.picture`, `.vast`), the [ground of a planet](globe.md#tiles-from-files) (`.sheet`), the [far parts of a city](quarters.md#far-parts-in-files) (`.far`) and sounds of the finished game into a few packed files. Nothing changes in the code: `app.model("castle")` finds the model in either form.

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
| A [vast picture](vast.md) (`.vast`) | its size, and its coarsest form | the tiles that the camera sees |

So `app.scene.play`, `app.scene.playing`, `app.scene.stepped` and a way that comes from a clip give the same answers in the same turn, however late the disk is. **A tape gives the same end on each computer.**
Two things do wait for the disk: where a limb is (a hand that holds a sword), and the triangles that a ray meets (`app.pick`). Ask `app.ready(node)` before a rule uses them.
A model whose parts are late for half a second shows boxes with its size and its colour, until the true one comes.

A model with shapes of a face comes whole, as from a loose file.

## Clips apart from the model

`tools/bit apart hero Strike Parry to fight` takes these clips out of `assets/hero.model` into `assets/fight.clips`. Without names it takes all. `app.clips(node, "fight")` gives them to the model of a node. The names can be played in the same turn.
The limbs find each other by their names, so one set serves each model with the same skeleton.

## A limit that holds

`app.limit(memory, card)` counts models, their pictures and clips, and sounds, with what is on its way, and what the game puts under it with `app.weighs`, such as [a city in parts](quarters.md). When a new thing needs room:

1. What nobody showed for the longest time goes. It comes back by itself when a node shows it again.
2. When all is in use, pictures get half the size, far and large ones first. They grow again when there is room.
3. Only then a model keeps its boxes, and the engine says so once.

`app.weight()` gives the numbers of now. Meshes and pictures that the code of the game made do not count, because the engine cannot make them again.

The numbers are those of the content. The program itself, the driver of the card and the pictures that a frame needs come on top: about 200 MB of main memory of its own, some hundred MB that the driver maps, and 300 to 400 MB of the card at 1280x720.

**Measured** on 30 December 2026 on a quiet computer (RTX 3070, Ryzen 7 5700X), whole rides of 3 minutes at 80 metres a second past the 10 GB of `convoy` (2,224 towers, 278 giants, 278 songs; 3.3 GB in packs), from the disk:

| | `app.limit(300, 500)` | `app.limit(220, 500)` |
| --- | --- | --- |
| Slowest frame after the first three seconds | 25.7 ms | 26.8 ms, with other games beside it |
| Main memory of the whole program | 915 to 985 MB, up to 1,051 MB for some seconds at the start | at most 1,021 MB |
| Turns with a simple form near the cart | not counted | 443 of 10,700 |
| The card, counted by the driver | 693 MB, level to the end | 693 MB |

So the whole program needs about 700 MB more than the limit. The first second has one long frame, 424 ms and more, while the game starts.

```sh
blood run convoy_make.main --release -- 10 dist/convoy-large     # 3 minutes; delete the folder afterwards
printf '60 press 32\n' > dist/ride.txt
BLOODBIT_BUNDLE=dist/convoy-large BLOODBIT_MEASURE=1 BLOODBIT_WINDOW=1 BLOODBIT_HANDS=dist/ride.txt BLOODBIT_FRAMES=10700 sh tools/hidden.sh dist/convoy
```

## What comes first

What a node shows is needed in as many seconds as somebody with 20 metres a second takes to it. `app.prepare` says it for a model without a node. A request that nobody needs any more is taken back before it is read.

## From a server

A game with more content than somebody wants to download gets its packs from a server, part by part, when it needs them:

```blood
fn window() -> bloodbit.Window { bloodbit.Window { title: "Convoy", packs: "https://example.com/convoy", store: 4000 } }
```

`packs` is the address of a folder with the table and the packs, and `store` says how many megabytes of them stay on the disk of the player. Nothing else changes in the code: a game does not know where a model comes from. Without `packs` a game never asks a network for content.

- **`tools/bit pack NAME`** leaves the packs out of such a game and says where they are: `dist/NAME-packs`. Bring this folder to the server, first the packs, then the file `table`, because it names the packs. Any server for files does it. Leave the old packs there for the players who still have the old table; `tools/bit bundle ... keep` never removes one.
- **The store** is a folder beside the saves. Each part is a file there with its checksum as its name, so two versions of a game share what is the same and never mix. When the store is full, the parts that nobody used for the longest time go.
- **Each part comes only once**, also when several models, clips and sounds need it in the same moment: one request brings it, and the others wait for it. When whoever began gives up, the request goes on as long as somebody waits. A part counts as soon as it is whole, not at the end of its request.
- **A new version** counts from the next start: the game asks for the new table while it runs and uses the old one until its end.
- **What comes first** is the same as from a disk: what is needed soon. A request that nobody needs any more is stopped.
- **Late or lost**: a game never waits in a turn. A model shows its boxes until the true one comes. The game learns how fast the server begins to answer, so it notices a silent answer soon and asks again, each time after a longer pause. A part with a wrong checksum counts as lost.
- **Without a network** a game plays with what the store has. `tools/bit pack` puts the table into the game, so the first start works too, with boxes for the models. Copy packs that the first minutes need into the folder `packs` beside it, and they are there from the start.

The rules see the same in each turn, however slow the network is, so a tape gives the same end. One thing waits: `app.bytes`, the materials, and all that a game asks for before its first picture come before the game goes on, at most 20 seconds.

### A journey without a network

```blood
app.download("coast", ["models/coast/", "castle", "sounds/sea.ogg"])   // a folder, a model, a file
let part = app.downloaded("coast")                                      // from 0 to 1
app.forget_download("coast")
```

A region comes after all that the game needs now. It stays in the store until `forget_download`, also after the next start; `app.downloads()` has the names. Give the store more room than all its regions need.

**On a phone the player decides about a network that costs money.** What the game needs now always comes. A region comes only over a network that costs nothing, and stands still without one:

```blood
if app.download_waits("coast") { ... }      // say how much it is, and ask
app.download_anyway("coast")                // the player said yes; it counts until `forget_download`
```

A phone looks every ten seconds whether the network is a free one again. Android counts a mobile network without a flat rate and each one that the player marked as "metered"; an iPhone counts each mobile network, the hotspot of another phone, and the mode for few data. A computer and a page know nothing of it, so `download_waits` is false there. `tools/bit GAME net paid` plays it.

### Try a bad network

```sh
tools/bit convoy net slow wait 5 look report      # also broken (one answer of three is lost), gone, good, paid (a network that costs the player money)
tools/bit serve dist/packs port 8123 slow 100 lost 10     # a true server here: each answer waits 100 ms, one of ten is lost
BLOODBIT_BUNDLE=http://127.0.0.1:8123 tools/bit convoy wait 5 look report     # or tools/run.sh convoy
```

The step `net` holds back the models, pictures, clips and sounds that the game asks for from then on, also those of loose files, always in the same way, and a tape has it. `BLOODBIT_NET=slow` before the command does the same from the first turn. `report` tells what came from where and what came too late, and `app.traffic()` gives it to the code of a game:

```
network    0 KB from the server, 82.9 MB from the store, 0 KB from the packs of the game; 54 answers were lost
late       19 models stood as boxes: examples/convoy/t1.model 2.2 s, examples/convoy/t6.model 2.2 s, ...
```

`BLOODBIT_STORE=1000` is another limit for the store, in megabytes. While you work, the store is `.cache/home/store`, and for `tools/bit` it is beside the hidden game in `dist/live`.

### Which systems

- **Linux, macOS, Windows**: the program `curl` brings the parts. macOS and Windows have it. The tests with a true server run on all three in the CI.
- **A page of the web** always gets its parts from its own server and has the store of the browser, with the limit of the browser. It needs no `packs`, and `app.download` works there too.
- **Android and iPhone**: the system brings the parts, because there is no `curl`. `tools/bit pack NAME android` and `ios` make the same packs as for a computer. Without `packs` in `Window` they lie in the app, and the game reads them there part by part: an Android app does not unpack them, so they need their room only once. [Google limits the size of an app](https://support.google.com/googleplay/android-developer/answer/9859372), so a larger game takes a server.
  - The address must begin with `https://`. The app for the simulator and one with the key for tests may ask `http://localhost` too: `adb reverse tcp:8123 tcp:8123` brings the server of the computer to the emulator.
  - The store lies where the system deletes nothing by itself and no backup looks (`no_backup` on Android, a folder without backup beside the saves on an iPhone). It goes with the app.
  - Before its first picture a game waits at most 8 seconds for the server, not 20, because iOS ends an app that is silent for longer.
  - A game that sleeps gets nothing. It asks again when the player comes back.
  - `sh tools/mobile/far.sh android dist/far` tries all of it with `convoy` in an open emulator, and `ios-sim` in the simulator. The workflow `phones` does both. `sh tools/mobile/fetch/run.sh` asks bad servers with the code of the Android app, without a phone. `adb logcat -s bloodbit` has a line `network: ...` when the game starts with `BLOODBIT_MEASURE=1`.
  - **Not tried:** a true phone, a true mobile network, and the paid network of an iPhone, which the simulator does not have.

**Measured** with the 10 GB of `convoy` behind `tools/bit serve dist/convoy-large port 8123 slow 100 lost 10` (100 ms for each answer, one of ten lost), a store of 1,000 MB, and the same `app.limit(300, 500)`. The first two lines are from a quiet computer, the others from a busy one:

| | What came out |
| --- | --- |
| Two whole rides | slowest frame after the first three seconds 23.3 ms, and in the second ride too none over 33 ms except the picture of the test itself; 1,073 and 1,091 MB in main memory at most; 0 turns with a simple form near the cart (counted in the second ride) |
| One whole ride with `app.limit(220, 500)` | slowest frame 32.9 ms; at most 1,018 MB; 471 of 10,700 turns with a simple form near the cart |
| Main memory, five rides | 914 to 991 MB, 571 to 607 MB of it own memory of the program |
| Three whole rides with the limit of the card repaired (830057e) | 1,036 to 1,070 MB in main memory at most; on the card up to 562 MB in the engine and 696 MB counted by the driver, level to the end |
| The store after them | 876 to 933 MB |
| Turns with boxes near the cart, a ride of 40 s at 80 metres a second | 0, two times (about 30 programs wanted the 16 threads) |
| The same in the whole ride of 3 minutes | 1,082 and 1,672 of 10,700 with 30 to 75 such programs, and more than half with more than 90 |

So a server like this is fast enough, but each request starts `curl`, and that takes long when the processor has no time.

## See what has the memory

`tools/bit GAME report` tells it by kind and by name:

```
memory     612 MB, on the card 903 MB
  kinds    43 models 48.2 MB and 171.0 MB on the card, 6 clips 3.1 MB, 5 sounds 2.0 MB
  most     examples/convoy/t120.model 1.1 MB and 3.0 MB on the card, ...
```

`app.holdings()` gives the same list to the code of a game.
