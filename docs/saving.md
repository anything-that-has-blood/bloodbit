# Saving

Five ways, from small to large.

| What | How |
| --- | --- |
| One value, such as the best score or the options | `app.save("best", 12)` and `app.saved<i64>("best")` |
| The whole game: the scene, the camera, the bodies and your struct | `app.save_game("quick", me)` and `app.load_game("quick", mut me)` |
| The rules of a large world, and no picture waits | `app.save_copy("city.save", me.city.clone())` and `app.load_copy<City>("city.save")` |
| Bytes of your own: a large world, a picture of it | `app.save_file("one.save", bytes)` and `app.saved_file("one.save")` |
| What the player pressed, to play it again | `tools/bit GAME save NAME`, `BLOODBIT_TAPE` |

## Files of your own

`app.save` writes all its values into one file, each time that one of them changes. A world of some megabytes belongs in a file of its own:

```blood
app.save_file("company1.save", save.write(me.world))                          // written after this turn, never half
app.snap()                                                                    // the picture of this turn, without the menus
if app.snapped() is .Some(picture) { app.save_file("company1.png", picture.resized(480, 270).png()) }     // some turns later
if app.saved_file("company1.save") is .Some(bytes) { ... }                    // at once, also in `start`
```

- The files lie in the folder with the name of the game, beside its `.save`. `app.saved_files()` names them, `app.unsave_file(name)` takes one away. They go into the cloud of the shop with the other saves.
- `bloodbit.pixels_of(bytes)` gives the picture back, for `menu.image`.
- `app.write_file("photos/harbour.png", bytes)` writes a file for the player: the game does not read it again.
- `app.now` and `app.zone` are the clock of the player for the date of a save: `std.time.at_offset(app.now, app.zone)`. Without a window it always says the same.
- `app.quitting()` is true in the last turn, after the player closed the window. What is saved there still comes to the disk. The game gets this turn also when its player leaves from the pause menu.

## The whole game

```blood
@derive(papers.Kept) struct Tower { space: bump.Space, parts: Vec<Part> = [], hits: u64 = 0 }
@derive(Copy, papers.Kept) struct Part { node: bloodbit.Node, body: bump.Body }

fn turn(mut me: Tower, mut app: bloodbit.App) {
    if app.input.did("save") { app.save_game("quick", me) }
    if app.input.did("load") { app.load_game("quick", mut me) }
}
```

After `load_game` all nodes, materials, geometries and bodies have the names that they had, so what your struct holds is right again. Bodies go on bit for bit as they would without the break.
`examples/tower` does it in the middle of a fall: press S, wait, press L.

- `load_game` works in `turn`, not in `start`, and when `app.loading().left` is 0. Without a saved game of this name it takes the file `assets/NAME.scene` of your game, some frames later: ask again.
- `app.saved_games()` gives the names for a menu. `app.game_text(me)` and `app.read_game(text, mut me)` do the same with a text, without a file.
- A field of your struct can be a number, a text, `bool`, `geo.Place`, `Vec2`, `Vec3`, `Quat` and `Colour`, `Option`, `Vec`, a map with texts as names, a pair, a list `[T; 2]` or `[T; 3]`, a node, material, geometry, texture or model, `bump.Space`, `Body` and `Link`, `ecs.World`,
  `Steady`, `Orbit`, `Walk`, `geo.Chance`, and each struct and enum with `@derive(papers.Kept)`. `@papers.Kept(how: "not")` before a field leaves it out; it needs a first value. With `how: "stays"` it is left out too, but after a load it has what it had in the open game: for tables that `start` read from files.
- A run without a window keeps saved games only until its end, unless `BLOODBIT_SAVES=file` names a file. That is for the program itself: `tools/bit` always begins without saves, so that a tape gives the same each time. To test what stays after the end, build with `tools/bit build GAME` and start `dist/GAME` twice with `BLOODBIT_SAVES`.

## The rules alone

A town of thousands of people needs no scene in its save, because the picture follows from the rules. `app.save_copy` does it, and no picture waits:

```blood
fn job(box: u64) { let _ = bloodbit.write_on<Town>(box) }                    // among the jobs of the game, joined with ||

app.save_copy("city.save", me.town.clone())                                  // the town of this turn

let town = move app.load_copy<Town>("city.save") ?? return                   // nothing saved, or a broken file: `app.faults` says where
papers.stay_within(mut town, mut me.town)                                    // texts of files and maps of ways come from the town of today
me.town = move town
```

- **The turn pays only for the copy.** The city of `downtown` needs 2 ms for it, where the text of 4.4 MB took about 110 ms of one frame (Intel Xeon at 2.30 GHz, busy). Another thread writes the text, and a file of more than 256 KB goes to the disk in parts, one in each turn.
- The save is the moment of the call. `load_copy` has it at once, also in the same turn, and `app.is_saving()` says whether it is still on its way. The old file stays until the new one is whole, so a crash in between loses only the new one. A game that ends waits for its saves.
- In a browser there is one thread, so there the text is written in one piece after a turn.
- Without `write_on` for this type in `job` nothing is saved, and `app.faults` says so.
- `roads.Net` with its `Traffic`, `folk.Folk`, `goods.Goods` and `hunt.Hunt` go on after it exactly as without the save: the jams and the ways of the cars, who walks where, who talks and who thinks next. A town of `bustle` has all of them in it.
- Cars of a save find their way when a street is gone since, and people keep the names of their deeds when their file changed.
- `me.town` can be a [simulation of `orders`](orders.md): it is `papers.Kept` when the world and its orders are.
- A save of the world alone is enough too: [`balsa`](../examples/balsa/town.blood) writes its `Town` with `save_copy`, also when the player leaves, and gives it to the simulation with `me.town.change(town)`. Its test runs a town and its copy from the save side by side, and their texts stay the same.
- [`downtown`](../examples/downtown/downtown.blood) saves its whole district in this way: streets with their traffic, people, the search of the police, jobs, hour and weather.

## The file

It is text in the form of TOML, for a person and for an agent. A saved game lies in the folder of the other saves as `NAME.scene`. The engine reads the files when the game starts.

```toml
[game.space.body.3]
shape = { Box = { size = [3, 0.5, 0.9] } }
at = [0, 4, 0]
heavy = 8

[scene.node.6]
at = [0, 4, 0]
measure = [3, 0.5, 0.9]
what = { Mesh = { geometry = 0, material = 2 } }

[scene.material.2]
standard = { colour = 0xd9a066, roughness = 0.7 }
```

A field that is not there has its first value. A body that you move wakes up, and so do its neighbours. A mistake changes nothing in the game: `app.faults` has it with its line, and an unknown name with the one that you may mean.

An older file still loads as long as the fields have their names: new fields get their first values. When the engine must change more than that, the number `form` in the file changes too, and an old file gives a clear message.

## What is not in it

- Models and pictures from files: the file has their names, and `start` must ask for the same ones. A picture that the game makes is in the file up to 1024 x 1024 pixels, a mesh up to 4 million numbers.
- Sounds that play, menus, tweens of menus, and what `Scene.rise` does at that moment.
