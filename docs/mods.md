# Mods

A mod is a folder that players make: it adds blocks, weapons or levels to a game, or puts another model, sound or text in the place of one that the game has. The optional package `mods` finds these folders,
takes them in a clear order, and leaves out what is broken: it names the mod and the mistake, and the game goes on. [`tarn`](../examples/tarn/tarn.blood) has one, [Moonstone](../examples/tarn/mods/moonstone/add/blocks.toml), a block that shines.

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
- **`like = "Slate"`** works in `add` too, also with entries of the game and of mods before.
- `more.files("world.toml")` gives the paths of `add/world.toml` of all mods, for [`records`](records.md): `for path in more.files("world.toml") { world.layer(mut app, path) }`.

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

## Later

Mods with code, in a closed box, and the Steam Workshop.

## Three calls below it

They belong to the engine, and other packages can use them too:

- `app.files_in("assets/levels")` lists the files of a folder with their sizes, `.None` until the engine has looked. It works in a finished game and in a page too.
- `app.instead(path, other)` lets all calls that read files take another one.
- `app.on_tape(words)` writes a line for a package on the tape; who plays it again says them to `Part.answer`.
