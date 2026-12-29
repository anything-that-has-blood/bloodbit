# A server that decides

The optional package `realm` is the second way to play together. One program, the server, holds the only true state of a world. It hears what each player presses, plays the rules, and tells each player only what they may see.
So a secret is safe also from somebody who changes their program: the secret is never sent. Many players can come and go, and the world stays when they are gone.
[`examples/cove`](../examples/cove/cove.blood) is a beach at night with it: everybody sees what their own lantern shows, and nobody can find out where the others buried their pearls.

[`peers`](peers.md), the first way, needs no server. **Take `peers`** for fights, sport and small groups without secrets: it needs few bytes, and nobody pays for a computer. **Take `realm`** for secrets, for many players, for strangers who may cheat, and for a world that stays.

## The rules

The world and what one player sees are two structs that [papers](saving.md) can keep. The world has `impl realm.World` for the view, and knows no window, no nodes and no clock.

```blood
@derive(papers.Kept) struct Cove { sailors: Vec<Sailor> = [], chests: papers.Rows<Chest> = papers.Rows<Chest> {}, ... }
@derive(std.Show, papers.Kept) struct Sight { who: u32 = 0, at: geo.Vec2 = geo.Vec2.ZERO, others: papers.Rows<Other> = ..., chests: papers.Rows<Chest> = ... }

impl realm.World<Sight> for Cove {
    fn come(mut me: Cove, who: u32, again: bool) { ... }              // a player comes; `again` when they were here before
    fn leave(mut me: Cove, who: u32) { ... }                          // their things stay, for the next time
    fn act(mut me: Cove, who: u32, hand: peers.Hand) { ... }          // one turn of one player
    fn step(mut me: Cove) { ... }                                     // one turn of everything else, 1/60 s
    fn see(me: Cove, who: u32) -> Sight { ... }                       // all that this player may know
    fn guess(mut view: Sight, hand: peers.Hand) { ... }               // what the own hand does to the own figure
    fn blend(mut view: Sight, old: Sight, new: Sight, part: f32) { ... }   // the others between two places
    fn think(me: Cove, who: u32) -> peers.Hand { ... }                // the computer, for a player who is missing
}
```

- **`see` is the only way out of the server.** What it leaves out no player can learn. Do not put a number into it from which one can count the secret things, such as the next free number.
- `act` and `guess` call the same function for the own figure. Then the guess is right, and the figure stands still when the answer comes.
- Things that come and go stand in `papers.Rows`: they have a number, so only the one that changed is sent.

## The game

```blood
let guest = realm.begin(Cove {}, 5)                       // in `start`: alone with four players of the computer, until a server is there
me.guest.play(mut app, peers.hand(app, ["dig"]))          // in `turn`, once
app.scene.move_to(me.own, on_sand(me.guest.now.at, 0.0))  // draws `now`
```

- The own figure moves at once: `now` is the last view of the server and then all hands that it did not count yet. The others are shown 0.1 s later, on their way between two views.
- `alone`, `waits`, `full` and `fault` tell the player what is going on. `fault` means that the server and the game are of two versions.
- `realm.Nodes` keeps one node for each number of a `papers.Rows`, makes it when the thing comes into sight, and takes it away after.

## The server

`realm.opened(world, text)` makes the server, or takes it up again where the text of the last one ended. It knows no network: a program gives it lines and carries its answers.

| Call | What it does |
| --- | --- |
| `server.hear(wire, line)` | A line came over the connection with this number. |
| `server.gone(wire)` | The connection is over. |
| `server.step()` | One turn, 60 times a second. |
| `server.tell()` | The lines to send now, each with its connection. |
| `server.ended()` | The connections to close. |
| `server.text()` | The world and its players as text, for a file. |

### The lines

| Line | Who says it |
| --- | --- |
| `realm open`, `realm alone` | The program round the game, to the game: a connection to a server stands, or is over. |
| `realm hello KEY` | The program round the game, to the server, first of all: who comes. The same key is the same player, also after a restart. |
| `realm hands 7 311 0,0 0.5,1,1*3` | The game: it has view 7, and here are its hands from the 311th on. |
| `realm view 8 7 900 312 (...)` | The server: view 8, as the difference to view 7, of turn 900, with 312 hands counted. |
| `realm full` | The server: no place is free. |

- Lines can come late, twice, in another order or not at all. Each has all that the other side did not confirm. A test loses a quarter of them and lets the others take 3 to 8 turns, in both directions.
- A line that is wrong changes nothing. Nobody can do more turns than the clock has: hands that come faster wait.
- **The key is a secret of the player**, like a password. It goes from the program round the game straight to the server. The game never hears it, because the messages of a game stand on its tapes and in reports of problems.

## The way of the lines

A **WebSocket** shall carry them.

| | Page | Blood 0.0.25 | |
| --- | --- | --- | --- |
| WebSocket | every browser | in the package `http`, both sides | goes through each proxy, one connection for each player |
| WebRTC | every browser | nothing: ICE, DTLS and SCTP would have to be written | for players without a server between them |
| WebTransport | new browsers | needs HTTP/3, which is early there and needs C libraries | needs a certificate also for a try at home |

WebSocket goes over TCP: a packet that is lost holds up all that comes after it, for one way there and back. The others are shown a little later anyway, and the own figure does not wait, so a short stop stays unseen. The lines would also bear a way
that loses some, so WebTransport can take its place later without a change of a game.

## Limits

- The program with the connections is not here yet.
- `blood test` plays a server and two whole games in one program ([`examples/cove/cove_tests.blood`](../examples/cove/cove_tests.blood)).
- Accounts, a list of rooms and chat are not here ([#57](https://github.com/anything-that-has-blood/bloodbit/issues/57)).
