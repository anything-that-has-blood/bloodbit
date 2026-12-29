# Mods

A mod is a folder that players make: it adds blocks, weapons or levels to a game, or puts another model, sound or text in the place of one that the game has. It can have code in a closed box. The optional package `mods` finds these folders,
takes them in a clear order, and leaves out what is broken: it names the mod and the mistake, and the game goes on. [`tarn`](../examples/tarn/tarn.blood) has three: [Moonstone](../examples/tarn/mods/moonstone/add/blocks.toml), a block that shines, [Workshop](../examples/tarn/mods/workshop/add/blocks.toml) with glass, steps and fences, and Moon bridge, which is code. Its bag has a switch for each.

```blood
struct Tarn { mods: mods.Mods, blocks: bloodbit.Book<Block> }

fn start(mut app: bloodbit.App) -> Tarn {
    let more = mods.open(mut app, "assets/mods")                             // first of all: from here on their files stand for those of the game
    let blocks: bloodbit.Book<Block> = more.book(mut app, "blocks", first)   // the entries of the game, then those of each mod
    Tarn { mods: move more, blocks }
}
fn parts(mut me: Tarn, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.mods, mut app) }
```

`start` runs a few times until all files are there, as with `app.bytes`. `first` is the text of the game itself, or nothing. Read all books right after `open`: a mistake in one leaves the whole mod out, also its models.

## What a player writes

```
moonstone/
  mod.toml              name, version, words, after, needs: all can be left out, but the file must be there
  add/blocks.toml       new entries, or other values for old ones
  main.lua              code, see below
  assets/lamp.model     stands in the place of assets/lamp.model of the game
```

```toml
# add/blocks.toml: the fields are those of the struct in the game
[Moonstone]
colour = 0xb9c8ff
glow = 1.6
of = [{ what = "Slate", count = 4 }, { what = "Lamp" }]

[Slate]
toil = 1.0            # an entry that is there already changes only what it says
```

- **Where**: in the folder that the game gives to `open`, for mods that come with it, and in the folder `mods` beside the [files that the game keeps](saving.md) (`app.own_folder()`), for those of the player. A finished game takes the folder `assets/mods` with it. A page of the web has only the mods that came with the game.
- **The name** is the one of the folder: small letters, numbers, `_` and `-`. The same name in both places counts once, and the one of the game stays.
- **The order**: first those of the game, then those of the player, each by name. `after = ["trees"]` waits for another mod if it is there, `needs = ["trees"]` must have it. **The last one wins.**
- **Files in the place of others** have the same path as in the game. They can be models, materials, pictures (PNG, JPEG, WebP), clips, sounds, texts (`.toml`, `.txt`) and saved scenes, which are levels. All else in the folder is not read. The pictures of menus cannot be changed.
  A model from `bloodbit add` can share its pictures: the mod then brings `assets/shared/NAME.picture` too, and the mistake names the file when it is not there.
- **`like = "Slate"`** works in `add` too, also with entries of the game and of mods before.
- `more.files("world.toml")` gives the paths of `add/world.toml` of all mods, for [`records`](records.md): `for path in more.files("world.toml") { world.layer(mut app, path) }`.

## Code

![A bridge of moonstone at night, which a mod lets grow between two stones](pictures/mods.png)

`main.lua` in the folder of a mod is code in Lua 5.1. It answers what happens in the game, and can only do what the game allows. [Moon bridge](../examples/tarn/mods/moon_bridge/main.lua) lets two moonstones grow together:

```lua
function on.built(x, y, z, name)                  -- an event that the game tells
    if game.block(x + 2, y, z) == name then       -- asks the game, and has the answer at once
        game.put(x + 1, y, z, "Moonstone")        -- a wish: the game does it after the events, or not
        keep.made = (keep.made or 0) + 1          -- what is in `keep` is there after the next start
    end
end
```

The game names the calls in `open`, answers what the code asks, and does what it wants:

```blood
layer Sight(world: view voxel.World): mods.Answers {
    fn answer(ask: mods.Wish) -> mods.Value { .Word(name_of(world, ask.whole(0), ask.whole(1), ask.whole(2))) }
}

let more = mods.open(mut app, "assets/mods", .{ asks: ["block"], deeds: ["put", "say"] })      // in `start`

me.mods.tell("built", [.Number(x), .Number(y), .Number(z), .Word("Slate")])                    // when it happens
for wish in provide { Sight(me.world) } { me.mods.run(mut app) } {                             // once in each turn
    match wish.what { "put" => me.put(wish), "say" => me.hud.tell(wish.word(0)), _ => {} }
}
```

- **An ask** (`asks`) only looks: the layer has a `view` of the game, so it cannot change anything. **A deed** (`deeds`) comes out of `run`, in the order of the mods.
- **Check each wish as if a stranger said it.** `wish.whole(0)`, `wish.number(0)`, `wish.word(3)` and `wish.yes(0)` give 0 or nothing for a wrong value, never more than an `i32` and never more than 300 letters. If the place exists, if it is near, if a player may do it: that only the game knows.
- **Values** are numbers, texts, `true`, `false` and `nil`, at most 8 in a call.
- **What the code keeps** is `keep`: numbers, texts and tables, at most 64 KB. `me.mods.keep(mut app)` saves it with `app.save`, in the turn in which the game saves its world, and `open` reads it. A game with `app.save_game` puts the text of `me.mods.kept(mut app)` into its own state, writes `@papers.Kept(how: "stays")` before the field `mods`, and calls `me.mods.remember(mut app, text)` after a load.
- **`print`** goes to `tools/bit tarn "mods said moon_bridge"`, the last 20 lines.
- The file is one. `require` is not there, and other files with `.lua` are not run.

### The box

Lua has `string`, `table`, `math` and `bit` there. It has no files, no network, no processes, no clock, and no way to load more code. `math.random` begins with the chance of the game, so a tape repeats it. Each mod has a box of its own and sees nothing of the others.

| Limit | How much |
| --- | --- |
| Steps in a turn, for all events of a mod together | 50,000, or `steps` in `Calls` |
| Steps to read and start the file | 1,000,000 |
| Memory | 16 MB, 20,000 tables |
| Wishes in a turn | 200 |
| Events in a turn | 100, the others come in the next turns, at most 1,000 wait |
| Mods with code | 16 |

Code that breaks a limit or has a mistake is off at once, and `app.faults` names the mod, the event and the reason: `moon_bridge: main.lua, in on.beat: script exceeded maximum execution steps. Its code is off now`. What the mod added stays in the game, because the world can be full of it.
A file that cannot even start leaves the whole mod out. A mistake while the file is read has its line. A mistake while it runs has none, only the event, because the package does not know it.

On an Intel Xeon with 2.3 GHz an event costs 3 µs. A mod that wants to waste time (endless loops, long texts, large tables, slow patterns, 50,000 steps full of questions) gets 1.4 ms at most, once.

### Why Lua and not WebAssembly

Both were tried with a small mod.

| | Lua, the package [`lua`](https://github.com/anomalyco/blood) of Blood | WebAssembly |
| --- | --- | --- |
| How a player writes a mod | a text file, with any editor | needs a compiler and a build: 13 s for a first small one in Blood |
| Where it runs | everywhere, it is Blood itself | the browser has it. The desktop needs a library in C, and iOS and consoles allow none that makes machine code |
| The same result on all systems | one interpreter for all, a test holds its numbers on each system | yes for the numbers, but each system has another engine for it |
| A limit of steps | counts each step, and nothing in the code can catch it | a page has none: an endless loop stops the browser |
| A limit of memory | counts each table and text | pages of 64 KB |
| The code can reach | nothing that is not given | nothing that is not given |

WebAssembly is faster. A mod here answers events and does not draw or simulate, so that is not worth the rest.

## What is kept must not depend on numbers

A mod can come and go between two starts. Keep names, not places in a list: `tarn` saves the names of the blocks of mods in the order of their numbers, gives new ones the numbers behind them, and shows a grey block when a mod is gone.

## On and off

`mods.switch(mut app, "moonstone", false)` keeps what the player chose, and `app.start_again()` starts the game with it. `mods.all` has the name, the version, the words and the mistake of each one, for a menu.
`tools/bit tarn "mods list"` shows them, and `"mods off moonstone"` starts the game without one.

## Mistakes

They stand in `app.faults` and `mods.faults`, a line for each mod:

```
error: examples/tarn/mods/moonstone: add/blocks.toml:3: there is no `glwo`: did you mean `glow`?
error: /home/ada/.local/share/Tarn/mods/castle: it needs the mod "stones", which is not here or not on
```

Every mod counts as hostile. A mod that breaks one of these is left out whole:

- No link is followed, and no name with a point at its start. A text that would be a path out of the game (`../`, `/etc`, `C:\`, `https://`) is a mistake.
- A text file has at most 128 KB, 4,000 lines and 16,384 letters in a line. Another file has at most 64 MB, a mod 2,048 files, and all mods together 256 MB.
- A picture has at most 16 million pixels, and those of one mod 67 million. Models, pictures and sounds are read once before the game gets them.
- An entry or a field that is there twice, a number outside of the limits of the struct, and mods that wait for each other are mistakes too.

## A tape names them

A [tape](problems.md) has a line with each mod, its version and a sum of all its files: `0 part mods played moonstone@1.0.0-222341542`. Who plays the tape with others gets an error that says which mod is missing, new or different, so nobody looks for a fault that is only another mod.
A tape that `tools/bit GAME save` writes has no such line yet.

## Not there

The Steam Workshop. A folder that Steam loads can already be a second place for mods, but nothing asks Steam for it.

## Three calls below it

They belong to the engine, and other packages can use them too:

- `app.files_in("assets/levels")` lists the files of a folder with their sizes, `.None` until the engine has looked. It works in a finished game and in a page too.
- `app.instead(path, other)` lets all calls that read files take another one.
- `app.on_tape(words)` writes a line for a package on the tape; who plays it again says them to `Part.answer`.
