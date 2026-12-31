# Playing together over a network

The optional package `peers` lets two to eight computers play one game. They send each other only what the players press. Each computer plays all of the game, guesses what the others do until it hears them,
and plays the last turns again when it guessed wrong. So the own figure moves at once, however slow the network is. [`examples/puck`](../examples/puck/puck.blood) is air hockey for two with it.
It is for fights, sport and small groups. All players have the whole state, so a player who changes their program can see secrets. Many players, secrets and worlds that stay need [a server that decides](realm.md).

## The game

Everything that all must agree on stands in one struct with `impl peers.Rules`. The nodes, the sounds and the menus stay outside, and show it.

```blood
@derive(std.Show) struct Table { bats: Vec<geo.Vec2>, disc: geo.Vec2, speed: geo.Vec2 }

impl peers.Rules for Table {
    fn step(mut me: Table, hands: [peers.Hand]) { ... }                   // 1/60 s; one hand for each seat
    fn think(me: Table, seat: u64) -> peers.Hand { ... }                  // the computer, for the other seats of a player who is alone
}

let match_ = peers.begin(table())                                         // in `start`; `peers.begin(table(), 4)` for four
me.match_.play(mut app, peers.hand(app, ["dash", "jump"]))                // in `turn`, once
app.scene.move_to(me.disc, on_table(me.match_.now.disc))                  // draws `now`
```

- A `Hand` is where the stick or the keys point (`hand.way()`), and which actions of the list are held (`hand.holds(0)`). `peers.aimed(way)` makes one for `think`.
- A rule asks no clock, no `app`, and takes chance only from a `geo.Chance` in the struct. `bloodbit.sin`, `cos`, `atan2`, `exp` and `pow` are the same on all systems, those of `std` can differ.
- `step` can run up to 30 times in one frame, so it must be fast, and it can take back what the player saw. Play a sound when a counter of the state grew, as `puck` does.
- `match_.seat` is the seat of this computer, `alone` says that nobody else is here, `waits` that the others are late by more than half a second, and `again` how many turns were played twice.
- The computers compare their states each second. `match_.apart` is the first turn in which they differ: a fault in the rules.

## The network

The package knows none. It speaks through [messages](messages.md), and the program or the page round the game carries the lines: a WebSocket with a server in between, WebRTC, or anything else.

| Line | Who says it |
| --- | --- |
| `peers seat 0 of 2` | The program outside, to each game: which seat it has. The match begins again from its first state. |
| `peers alone` | The program outside: the others are gone. |
| `peers 0 ...` | The games to each other. Bring each line of one to all others as it is. |

Lines can come late, twice, in another order or not at all: each one has all that the others did not confirm. A line has about 100 to 300 letters, 60 times a second. A test plays 3,000 turns in which half of the lines are lost and
the others take 8 to 15 turns.

The page of `puck` connects two windows of one browser ([`web/head.html`](../examples/puck/web/head.html)): open it twice, side by side, because a page in a hidden tab stands still. The page of `ruckus` also connects two computers with WebRTC
([`web/head.html`](../examples/ruckus/web/head.html)): one player sends a link, the other one sends an answer back, and no server of yours is needed. For players who do not sit side by side, [a lobby](lobby.md) with a code of five letters is ready, with the program for the server, and with [a direct way](lobby.md#a-direct-way) between two pages when both players agree. Two programs on one computer without it:

```sh
mkfifo a b
(echo "peers seat 0 of 2"; cat b) | BLOODBIT_MESSAGES=1 dist/puck > a &
(echo "peers seat 1 of 2"; cat a) | BLOODBIT_MESSAGES=1 dist/puck > b
```
