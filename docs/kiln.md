# Assets in parts

The optional package `kiln` makes the assets of a game from their sources: only what changed, on all threads, and never twice what a computer of the team made already.
[`examples/borough`](../examples/borough/kiln.toml) makes its map with it.

```toml
# assets are made with `tools/bit kiln GAME`; this file is GAME/kiln.toml
[make.knight]
from = ["art/knight.blend", "art/skins"]           # files, folders, or art/*.png
to = ["assets/knight.model"]
run = "blender -b art/knight.blend --python tools/out.py -- assets/knight.model"
with = "blender 4.5"                                # what else counts, such as the version of a tool

[make.props]                                        # one entry for many files
each = "art/props/*.glb"
to = ["assets/NAME.model"]                          # NAME is the name without its ending, FILE the whole path
run = "tools/bit add FILE --name NAME"
alone = true                                        # one after the other, for a graphics card or a file that all of them write
```

    tools/bit kiln GAME             # makes what changed
    tools/bit kiln GAME dry         # only says what it would make, and why
    tools/bit kiln GAME over        # also replaces files that somebody changed by hand
    tools/bit kiln GAME count       # what is large, what is there twice, what nothing makes any more
    tools/bit kiln GAME trim 2000   # keeps the newest 2,000 MB of the store

All paths begin in the folder of the project, where `tools/bit` runs. The command has no shell round it: quotes keep words together, and `|` or `>` need a script of your own. Put this script into `from`, so that a change of it counts.

## When something is made again

- Each piece has a number from its command, `with`, the names and the bytes of all its sources. Times of files do not count, so a fresh copy of the repository makes nothing.
- `kiln.lock` beside `kiln.toml` keeps these numbers and one of each result. **Commit it with the results**: then nobody else makes them again. A piece is one line there, so two people seldom change the same one.
- A result with other bytes than in `kiln.lock` was changed by hand. The kiln leaves it alone and says so.
- A command that fails puts the old files back, and its last lines stand in the answer. The others go on.
- Two entries with the same result, or a source that is not there, are named before anything runs.

## The store

Each result lies in `dist/store` under its number, with a checksum. Whoever goes back to an old version of a source gets the old result back at once.

`BLOODBIT_STORE=/mnt/team/store` before the command, or in the environment of all computers, takes a folder on a shared drive. A file comes there whole or not at all, and a broken one counts as not there. Whoever can write into this folder can change the assets of all, so share it only with people you trust.

Your own tools can use it:

```blood
let store = kiln.Store.at()
let key = kiln.Key.of("my tool 3")                  // the version of the tool
key.add(source)                                     // all bytes that count
if store.get(key.text()) is .Some(bytes) { return bytes }
store.put(key.text(), made)?
```

[`tools/bit layout GAME survey`](layout.md#the-walk-through-all-houses) keeps its answers there.

## To the players in parts

A finished game sends only what changed too: see [packed files](packs.md#packed-files).
