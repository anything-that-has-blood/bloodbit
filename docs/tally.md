# What players do

The optional package `tally`. A game notes how long a round took, and one command shows it. A game that does not name the package has none of its code.
[`examples/coins`](../examples/coins/coins.blood) notes each round with it.

```blood
struct Coins { tally: tally.Tally = tally.Tally {}, ... }

fn parts(mut me: Coins, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.tally, mut app) }

me.tally.note("round", app.time - me.began)       // in `turn`, when a round is over
```

```
$ tools/bit tally coins
.cache/home/Coins/tally.txt
round: 12 times, from 14.85 to 61.2, half of them below 23.4, together 301.55
```

- `tools/bit tally FILE` reads a file of any place. `tools/bit GAME "tally log"` shows the entries of a hidden game, which keeps no file.
- `note` is for things that happen now and then, not in each turn.
- The command finds the file by `title` in the window of the game.

## What an entry has

A line of text: a kind, a name from the code of the game, and a number.

```
note round 43.217
```

- **It has nothing else**: no time, no date, no player, no computer.
- A name has letters, digits, `_` and `-`, and at most 40 of them. So a game cannot note what somebody typed. Another name is a mistake that `tools/bit` shows.
- The entries lie in `tally.txt` beside the saves of the player, at most 1,000; then the oldest go. It is text, and whoever wants to can read it or delete it.
