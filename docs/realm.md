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
- `alone`, `waits`, `full`, `elsewhere` and `fault` tell the player what is going on. `fault` means that the server and the game are of two versions.
- `realm.Nodes` keeps one node for each number of a `papers.Rows`, makes it when the thing comes into sight, and takes it away after.

## The program of the server

```sh
sh tools/build.sh cove_server && tools/bit web cove
dist/cove_server                                  # then open http://127.0.0.1:8080 in two windows
```

[`examples/cove/server`](../examples/cove/server/server.blood) is all of it, without its rooms:

```blood
pub fn main() needs { std.sys.Host } fails { std.sys.IoError, gate.WrongWorld, gate.WrongPlan } {
    provide { std.tasks.PoolTasks, bl.Log.Stderr, gate.Machine } {
        provide { gate.Pages("dist/cove-web") } { gate.serve(cove.Cove {}, gate.plan(gate.Plan { keeps: "dist/cove.world", computers: 4 })?)? }
    }
}
```

- **It needs no window, no graphics card and no SDL**, only the C library of the system: one file to copy.
- `keeps` is the file of the world. The server saves it every `each` seconds and at the end (Ctrl+C or SIGTERM), and goes on with it at the next start. A crash loses at most 30 seconds.
  **A file that it cannot read stops the start**, so a wrong version never writes over a world. Give new fields of the world a first value, as for [saves](saving.md).
- `GATE_ADDRESS`, `GATE_PORT`, `GATE_KEEPS`, `GATE_MOST`, `GATE_FROM_ONE`, `GATE_PROXY` and `GATE_ORIGINS` in the environment change the plan. Without `GATE_ADDRESS=0.0.0.0` only this computer reaches the server.
- **For players outside put a proxy with a certificate in front**, such as Caddy: `play.example.org { reverse_proxy 127.0.0.1:8080 }`. The server speaks plain HTTP, and without TLS everybody on the way can read the key of a player.
  Set `GATE_PROXY=1` then: all players come from the address of the proxy, and it says in `X-Forwarded-For` who they are. Without a proxy leave it out, because each player could write there what they like.
- One address may hold 32 connections (`GATE_FROM_ONE`), open one more each second after the first 40, and send 512 KB a second; one connection may send 64 KB. What is more waits, and who goes on for ten seconds has to go.
- `gate.serve_worlds` has a world for each room, and players find it by a code: see [lobby.md](lobby.md#the-server).
- The file of the world has the keys of all players. Start the server as a user of its own, with `umask 077`.
- `/healthz` answers while the server lives. The log has each page that somebody asked for, and never a key.

The package is [`servers/gate`](../servers/gate/gate.blood). [Bloodline](https://github.com/anything-that-has-blood/bloodline) serves the pages, and what a game adds: put a `bl.Web` of your own in the place of `gate.Pages`, for accounts or a list of best scores.
It lies outside `packages`, because no game needs HTTP to run. A game that wants a server names it in its `workspace.blood`, and then calls `blood pkg lock`:

```
members: ["...", "bloodbit/packages/*", "bloodbit/servers/*", "server"]
grants: [
    Grant { via: ["http", "schedule"], caps: [.Clock] }
    Grant { via: ["http", "tls"], caps: [.Fs] }
    Grant { via: ["http", "tls.io"], caps: [.Fs, .Net] }
]
```

### A page and a program as players

- **A page** has the lines of [`examples/cove/web/head.html`](../examples/cove/web/head.html) in its own `web/head.html`. It connects when `?server` stands in the address: the server leads there from `/`. The same page without a server plays alone.
  The key of the player stays in the browser. A connection that ends comes back by itself.
- **A program** gets its lines from [`servers/bridge`](../servers/bridge/bridge.blood) (`blood build bridge.main --release -o dist/bridge`), which keeps the key in a file:

```sh
mkfifo down
BLOODBIT_MESSAGES=1 dist/cove < down | dist/bridge ws://127.0.0.1:8080/play dist/cove.key > down
```

### How many players

A turn may take 16.7 ms. On one thread of a Xeon at 2.3 GHz, with all players on the small island of `cove`, a turn takes 0.05 ms for 16 players and 0.5 ms for 64, and each player gets 3 or 9 KB a second.
Most of it is `see` and the difference, 20 times a second for each player. It grows with the square when all stand together, so in a large world `see` must look only near the player, for example with a grid.

## The server alone

`gate` is made of this, and a program with other connections can use it too. `realm.opened(world, text)` makes the server, or takes it up again where the text of the last one ended. It knows no network.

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
| `realm hands 7 311 0,0,0 90,90,1*3` | The game: it has view 7, and here are its hands from the 311th on: where the stick points, from -127 to 127, and what is held. |
| `realm view 8 7 900 312 (...)` | The server: view 8, as the difference to view 7, of turn 900, with 312 hands counted. |
| `realm full`, `realm elsewhere` | The server, before it ends a connection: no place is free, or the same player went on in another window. |

- Lines can come late, twice, in another order or not at all. Each has all that the other side did not confirm. A test loses a quarter of them and lets the others take 3 to 8 turns, in both directions.
- A line that is wrong changes nothing. Nobody can do more turns than the clock has: hands that come faster wait.
- **The key is a secret of the player**, like a password. It goes from the program round the game straight to the server. The game never hears it, because the messages of a game stand on its tapes and in reports of problems.

## The way of the lines

A **WebSocket** carries them.

| | Page | Blood 0.0.26 | |
| --- | --- | --- | --- |
| WebSocket | every browser | in the package `http`, both sides | goes through each proxy, one connection for each player |
| WebRTC | every browser | nothing: ICE, DTLS and SCTP would have to be written | for players without a server between them |
| WebTransport | new browsers | needs HTTP/3, which is early there and needs C libraries | needs a certificate also for a try at home |

WebSocket goes over TCP: a packet that is lost holds up all that comes after it, for one way there and back. The others are shown a little later anyway, and the own figure does not wait, so a short stop stays unseen. The lines would also bear a way
that loses some, so WebTransport can take its place later without a change of a game.

## Limits

- Tried on one computer with Linux: two and 40 players over sockets in `blood test`, pages in a hidden Chrome, two programs with the bridge, and lines that come late, twice, mixed or not at all without a network between.
  Nobody tried it between two computers, on Windows, or behind a proxy.
- One thread plays the world, and one answers HTTP. A world that needs more must be cut into several servers, each with its file.
- The limits for one address count what is a WebSocket already. How fast somebody asks for pages only the proxy can limit. On Windows the server does not learn the address without a proxy.
- Who changes their program can still see what `see` gives, and can let a program press the keys.
- The bridge works where a shell has pipes: Linux and macOS. Phones have no way for a program yet. The page has a stick and a button for fingers, but nobody tried it on a true phone.
- There are no accounts: the key is enough to know a player again. [A lobby](lobby.md) has the rooms.
