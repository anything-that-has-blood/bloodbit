# Handover: packed files (#89) and packed files from a server (#106)

The push of #106 to main still ran when this version was written. Look for "(#106)" in the log of main, or for the branch handover/packed.

## What is there

- **#89**: `app.free_sound`, packed files (`tools/bit bundle`, `tools/bit pack`), clips and sounds in parts, `app.limit`, `app.prepare`, `app.clips`, `report` by kind and name, the example `convoy`, `docs/packs.md`.
- **#106**: `Window { packs: "https://...", store: 4000 }`, a store on the disk with a limit, `app.download` and its friends, `app.traffic`, `tools/bit serve`, the step `net slow|broken|gone|good`, `report` with the lines `network` and `late`, "From a server" in `docs/packs.md`.
- Code of #106: `packages/host/far.blood` (requests, tries, table), `packages/host/store.blood` (the store), `packages/bloodbit/network.blood` (regions, played networks, traffic), `packages/bloodbit/shelf.blood` (which place counts), `packages/fileserver` (a server for tests), `packages/bit/serve.blood`.

Tests, release, after the merge with `a5724fd`: `network_tests` 6, `parted_tests` 7, `packages/host` 13, `packages/agent` 57. Before that merge, on `a511237`: `packages/bloodbit` 294, `packages/bit` 88, `packages/fileserver` 1, `packages/bundle` 2. All passed. `blood lint` has one warning, in `packages/rides/rides_tests.blood:85`, which is not from this work.

Tried by hand on Linux: a finished `convoy` that has an address. Without a network at its first start it shows boxes, with the server the true models, and at the next start without a network the true models from the store. The page of `siege` in Chrome is good (a first visit loads 11 MB).

## Next steps, in this order

1. **The frame time of #89**: "no frame takes more than 33 ms" is not proven. Run the ride below on a quiet computer with a graphics card, three times, from the disk and from the server. Put the numbers into `docs/packs.md` (there are two places with "Measured").
2. If a frame is over 33 ms on a quiet computer, look at `trim_heap` first (see "Traps").
3. **Phones**: they have no `curl`, so `packs` does nothing there (`Shelf.open` in `packages/bloodbit/shelf.blood`). They need another way to ask a server, or #106 gets an issue of its own for them.
4. **macOS and Windows**: nobody tried `curl`, the store or `tools/bit serve` there. The tests `packages/host`, `packages/bloodbit/network_tests.blood` and `packages/fileserver` in the CI answer most of it.
5. Smaller things: `net` does not hold back sounds. The first start without a network waits up to 20 seconds before the first picture (`PATIENT` in `network.blood`). `tools/bit pack` copies `examples/NAME/make` into the finished game.
6. Then the whole check, and close the issues.

## Decisions and why

- **`curl` brings the parts**: the package `http` needs grants at the root of each program. `curl` is there on Linux, macOS and Windows.
- **A part is a file with its checksum as its name**: two versions never mix, and share what is the same. The list `order` says what was used last.
- **A new table counts from the next start**, so one run never sees two versions.
- **The game learns how fast the server begins to answer** (`Far.usual`, `patience_for`). A fixed silence of 2 seconds used up the time that the game had: 833 turns with boxes in a short ride, and 0 with the learned time.
- **The game thread never waits for a lock of the readers** in `hurry`, `recall` and `wake` (`try_with`): the next turn says it again.
- **The parts of stopped and lost requests count in the store too** (`Errand.arrived`), otherwise it grew over its limit (1,056 MB with a limit of 1,000).
- **Models stay as boxes and rules never see a part arrive**: heads of models, with clips and their lengths, lie in the table.
- **A finished game with an address has the table in it**, so that its first start works without a network.

## Traps

- `tools/bit GAME` gives its game no `BLOODBIT_` variables, except `BLOODBIT_BUNDLE`, `BLOODBIT_STORE` and `BLOODBIT_NET` (`OF_CONTENT` in `packages/bit/live.blood`).
- `net` counts for what the game asks for after it. The loose `convoy` has only 8 towers and reads them in its first turn, so use `BLOODBIT_NET=gone` or the 10 GB to see boxes.
- **`trim_heap`** gives memory back in a reader thread after each 100 MB (`Lines.deliver`). The allocator is locked meanwhile, and the game thread waits: 10 to 16 ms for the whole call on a less busy moment, up to 205 ms with 90 programs on 16 threads. Without it the memory does not hold.
- When the card is almost full, `vkCreateDevice` fails with -3. Close the hidden games (`tools/bit convoy stop`) and start again.
- Two `blood build` in one checkout at the same time fail. Tests of one file run at the same time, so each needs a folder of its own.
- `dist/convoy-packs` belongs to `tools/bit pack`: keep the 10 GB somewhere else.
- A wait with `pgrep -f` finds its own shell.

## Commands

```sh
blood run convoy_make.main --release -- 10 dist/convoy-large     # the 10 GB as 3.3 GB of packs, about 3 minutes; delete it afterwards
blood build convoy.main --release -o dist/convoy
tools/bit serve dist/convoy-large port 8123 slow 100 lost 10     # the server, in another shell
printf '60 press 32\n10680 shot dist/ride.png\n' > dist/ride.txt
BLOODBIT_STORE=1000 BLOODBIT_BUNDLE=http://127.0.0.1:8123 BLOODBIT_MEASURE=1 BLOODBIT_WINDOW=1 BLOODBIT_HANDS=dist/ride.txt BLOODBIT_FRAMES=10700 sh tools/hidden.sh dist/convoy
```

`BLOODBIT_BUNDLE=dist/convoy-large` is the same ride from the disk. Empty `.cache/home/store` before each ride. The line at the top of the picture has the turns with a simple form near the cart.

## Numbers

One RTX 3070, 16 threads, always many other programs. Slowest frame of each second, in ms:

| Ride of 3 minutes | Middle | 95 % | Most | Main memory | Other programs that wanted a thread |
| --- | --- | --- | --- | --- | --- |
| Disk, 3 times | 27 to 33 | 60 to 106 | 86 to 235 | 958 to 965 MB | 31 to 56 |
| Server, older code, 3 times | 27 to 47 | 61 to 84 | 108 to 234 | 997 to 1,044 MB | 28 to 55 |
| Server, learned time, 5 times | 36 to 90 | 82 to 264 | 288 to 1,669 | 914 to 991 MB | 29 to 98 |

The last row says little about the code, because the computer was overloaded. The store had 876 to 933 MB at the end, with a limit of 1,000. Turns with boxes near the cart: 28 from the disk (one ride looked at), 0 in two short rides from the server, 1,082 and 1,672 in whole rides with a load up to 75, more than half of all turns with a load over 90.

## What needs a true graphics card

The frame times of step 1, and any picture of `convoy` at full speed. All tests named above, `tools/bit serve`, the store, the regions and `tools/bit pack` need none; `tools/bit convoy net ... look report` works with a slow software driver, but its times mean nothing.
