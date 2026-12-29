# A lobby

The optional package `lobby` lets players find each other: one opens a room and gets a code of five letters, the others write it down and are in the same game. It works for games with [the same input](peers.md) and for games where [a server decides](realm.md).
[`puck`](../examples/puck/puck.blood) shows the first way and [`cove`](../examples/cove/cove.blood) the second one.

![The window of the lobby in cove, with a code and the players in the room](pictures/lobby.png)

**There is no server of bloodbit.** Each developer runs their own, one small program. A game without one says so in clear words in the same window, and goes on: the computer plays the others.

## In the game

```blood
struct Puck { match_: peers.Match<Table>, lobby: lobby.Lobby, ... }

Puck { match_: peers.begin(table()), lobby: lobby.open("puck-1"), ... }                          // in `start`

fn parts(mut me: Puck, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.lobby, mut app) }
```

- **The name has the version of the rules**: change `puck-1` to `puck-2` when the rules change. Players with two versions do not meet, and the window says why.
- `lobby.open("chess-1", 4)` is for four seats: the match begins when all are here, and `peers` gets its `peers seat 0 of 4` from the server. `lobby.open("cove-1", 16, false)` is for a world where up to 16 come and go at any time.
- **The window is there already**: a button at a corner of the picture, with a name, a new room, a code to write or to pick with a gamepad or a finger, and who is in the room. The button comes when the program round the game says that there is a server, or that there is none.
  `lobby.at(.TopLeft)` in `start` puts it elsewhere, and `lobby.show_window(true)` opens it from a button of your own. A game with its own languages needs the words that begin with `lobby.`: `tools/bit GAME check` names them.
- A window of your own asks `wire`, `code`, `seat`, `others`, `no` and calls `make()`, `join(code)`, `leave()`, `call_me(name)`, `invitation()`.
- Names of other people are not among the [messages](messages.md) that a tape keeps, so no rule of the game may ask them. `lobby.name_of(seat)` is for what stands on the screen.

**An invitation** in a page is a link: `Copy a link` gives the address of the page with the code behind `#join=`. Who opens it is in the room as soon as the server answers. A browser sends to no server what stands behind `#`, so the code is in no log.
A program has no address, so there the button copies the code.

### Strangers who play as well

```blood
rooms.finds = true                 // in `start`: the window gets the button `Find a player`
me.lobby.won(0)                    // at the end of a round: the seat that won it; `draw()` when nobody did
```

- The hall takes two who play about as well (at most 100 points apart after Elo, 15 more with each second of waiting), and who come from the same part of the world. After 20 seconds somebody from another part will do.
  The part of the world comes from the clock of the computer (`Europe/Rome` is `europe`); a program says it with `BLOODBIT_REGION=europe` before `bridge`. A server far from its players stays far, so run one for each part when the way counts.
- **A win counts only when all in the room say the same**, only between strangers and only after 20 seconds, so nobody can give wins to themselves or to a friend. Who leaves in the middle of a round, or pulls the plug, has lost it.
  Call `won` when no late message can take the end back, in `puck` one second after the last goal. Two who agree to cheat can still do it: a list of the best with prizes needs a world on the server.
- In a world of `realm` nobody waits: the hall leads into the fullest open room of the same part of the world, or makes a new one. Nobody wins there, so `won` changes nothing.
- A game does not see the number, and a player neither. It belongs to the name of the game without its version.

A code has only consonants, so no word comes out by chance, and no letter looks like a number. `lobby.code_in(text)` finds it also in small letters and with gaps.

## The server

For a game of `peers` there is a ready program:

```sh
sh tools/build.sh hall && tools/bit web puck
HALL_GAMES=puck-1 HALL_PAGE=dist/puck-web GATE_KEEPS=dist/puck.players dist/hall      # then open http://127.0.0.1:8080 in two windows
```

It carries what the players press from one to the other, so it works through each router. Each player sends and gets 6 to 18 KB a second. On one thread of a Xeon at 2.3 GHz the lines of 1,000 players in 500 matches cost 0.9 ms in each turn of 16.7 ms, without the sockets. For a game with a world, call `gate.serve_worlds` in the place of `gate.serve`, with a function that makes the first world of a room:

```blood
provide { gate.RoomPages("dist/cove-web") } { gate.serve_worlds(beach, lobby.Rules { games: ["cove-1"] }, gate.plan(gate.Plan { computers: 4 })?)? }
```

Each room has a world of its own, which ends when nobody is in it any more. All of [what `realm.md` says about the program](realm.md#the-program-of-the-server) holds here too: put a proxy with a certificate in front. Set `GATE_PROXY=1` behind it, because then the limits below need the address that the proxy saw.

### A page and a program

- **A page** needs one line in `web/head.html`: `<meta name="bloodbit-lobby" content="wss://play.example.org/play">`. With an empty `content` the server is the one that the page came from, and it leads from `/` to `/?rooms`; opened anywhere else, the page has no server.
  A page on another site, such as itch.io, must stand in `GATE_ORIGINS`.
- **A program** gets its lines from `servers/bridge`, with `rooms` as the last word:

```sh
sh tools/build.sh bridge && mkfifo down
BLOODBIT_MESSAGES=1 dist/puck < down | dist/bridge wss://play.example.org/play dist/puck.key rooms > down
```

A connection that breaks comes back by itself. The seat stays free for 20 seconds; after that the others play on without this player.

## Strangers

- **Codes**: there are 3.2 million. After ten wrong ones an address has to wait 30 seconds for each next try, also with another key. Who guesses with a thousand computers can still find one: do not hide a secret behind a code.
- **Names** lose signs that are not seen, that turn the direction of the words or that pile up, are at most 20 letters long, and cannot be a picture of the menu.
- **Lines**: nobody speaks for another seat, and between two games go only numbers. A line of more than 4,096 letters is dropped, and one of more than 16,384 ends the connection.
- **Floods**: a connection may say 64 KB a second and an address eight times as much. What is more waits, and who goes on for ten seconds has to go. An address may hold 32 connections (`GATE_FROM_ONE`) and open one more each second after the first 40.
  A school or a company has one address for all: give it more there. For IPv6 the first half of the address counts, which is one home.

### What the server knows, and for how long

| What | Where | How long |
| --- | --- | --- |
| The key of a player, a number by chance that their browser or program made | only a sum of it (SHA-256), in memory | until 20 seconds after they left |
| Their name, their room and their seat | in memory | the same |
| Their address | in memory, for the limits | until 5 minutes after their last wrong code, else until a minute after they left |

| How well they play, in each game | under the sum of their key, in memory and in the file of `GATE_KEEPS` | until they did not come for 90 days |

Without `GATE_KEEPS` nothing goes into a file. The log has none of it. The server knows no account, no age and no e-mail address. Who deletes the data of the page, or the file of the key, is somebody new.

## The lines

The program or the page round the game carries each line that begins with `lobby`, `peers` or `realm` as it is, and says these itself:

| Line | Who says it |
| --- | --- |
| `lobby none`, `lobby lost` | The program outside, to the game: there is no server, or it does not answer now. |
| `lobby region europe` | The program outside: the part of the world. |
| `lobby invited BCDFG`, `lobby link https://...#join=` | The program outside: the player came with this code; the address before a code, for an invitation. |
| `lobby hello KEY`, `lobby again KEY` | The program outside, to the server: who comes, and `again` after a broken connection. **The key is a secret of the player**, so the game never hears it. |
| `lobby make puck-1 2`, `lobby join puck-1 BCDFG`, `lobby leave`, `lobby name Ada` | The game, to the server. |
| `lobby look puck-1 2 europe`, `lobby won 0`, `lobby draw` | The game: it looks for strangers from this part of the world, and who won. The server says `lobby looks` until somebody is there. |
| `lobby open`, `lobby room BCDFG 1 2`, `lobby here 0 1`, `lobby away 0`, `lobby out` | The server: it hears you; your room, your seat and how many there are; who is there; whose connection broke; you are in no room. |
| `lobby no code`, `game`, `full`, `wait`, `busy`, `lobby elsewhere` | The server: why not. |
| `private name 1 Ada` | The server: what somebody calls themselves. Lines that begin with `private` are in `app.private_messages()` and on no tape. |

`lobby.Hall` is the server without a network: `hall.meet(wire, address)`, `hall.hear(wire, line)`, `hall.gone(wire)`, `hall.step()`, `hall.tell()` and `hall.ended()`, as for [`realm`](realm.md#the-server-alone).

## Limits

- Tried on one computer with Linux: two pages in a hidden Chrome with nothing in common, two programs with the bridge, players over sockets in `blood test`. Nobody tried it between two homes, on Windows or behind a proxy.
- One program holds all rooms. When it ends, the rooms are gone, and the games say so and go on with the computer.
- Friends from a store such as Steam need its program: that is [#48](https://github.com/anything-that-has-blood/bloodbit/issues/48).
