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
  Tab and the button Back of a gamepad open it too, unless the game sets `has_key = false`.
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

### Messages

```blood
rooms.chats = true                 // in `start`: the window gets the messages of the room and a line to write
```

**Nobody can write until both sides turn it on**: the game with `chats`, and the server with `HALL_CHAT=1` or `lobby.Rules { chats: true }`. Players can be children, so think about it first: a game for small children needs no messages, or only ones to choose from.
Each player can turn it off in the window, and then sends and gets nothing.

- **Block**: each hears nothing more from the other, in this game and in each later one, and the search brings them together no more. The other one is not told.
- **Report**: bad words, voice, name, cheats, or something else. It also blocks. The server writes one line of JSON into the file of `GATE_REPORTS`, with the last lines that the reporter really got: at most 20 from the last five minutes. Somebody who just left can still be reported.
  After reports from three different homes a player can write and say nothing for a day (`lobby.Rules.reports`).
- **Read the reports, or turn the messages off.** `about` in a report is the player: put it into `HALL_QUIET` and they stay quiet for good. No program can judge what is meant.
- A line has at most 200 letters, five come at once and then one each two seconds, and the same one not twice. `HALL_RUDE` is a file with words that become stars, one in each line. There is no list from bloodbit: each game and each language needs its own, and people find ways round it.
- The newest line stands above the button for some seconds. `lobby.said` has the last 50, `lobby.write(text)` sends one, and `lobby.words_of(seat)` is for a sign over a figure.
- What others write is on no tape and in no report of a problem, so a rule of the game may not ask it.

### Voice

```blood
rooms.talks = true                 // in `start`: the window gets `Hear the others`, and then `Speak with my microphone`
```

**Nobody hears or speaks before four of them agree**: the game with `talks`, the server with `HALL_VOICE=1` or `lobby.Rules { talks: true }`, the player with a switch, and for the microphone also the [question of the engine](devices.md#a-microphone-after-the-player-agreed), whose first answer is no.
The switch for hearing is kept. Speaking ends with each room, so nobody speaks to strangers who forgot that the microphone was on, and the button says `microphone on` while the box is closed.

- **A volume for each player** is beside their name, from nothing to twice as loud: `lobby.volume(seat, 0.5)`. All voices come to about the same loudness first, and all together have a limit, so nobody can hurt ears with a scream or with made up numbers.
- **Block and report** hold for the voice too. **A report has no sound**, because the server keeps none: you read only that it was about the voice, and three homes make somebody quiet for a day.
- Only what is louder than the room is sent. `lobby.talk_key = .Some(.V)` sends as long as the key is held and nothing else, which is better beside loud keys or loudspeakers. A program has no filter against the echo of loudspeakers, a page has the one of the browser: with a program use headphones.
- `lobby.is_heard(seat)` is for a sign beside a figure. As with the messages, no tape has it.
- Up to six speak in a room at once. A pause of the game stops the voice as well.

It is speech as on a telephone: 11,025 numbers a second in 4 bits each (IMA ADPCM), in lines of 40 ms with 300 letters. That is 8 KB a second to the server for each who speaks, and as much from it for each whom somebody hears.
A voice comes about a fifth of a second late, beside the way through the network. On a Xeon at 2.3 GHz one second of speaking costs 0.5 ms of the processor, one second of hearing somebody as much, and ten seconds of six voices in a room of eight cost the hall about 1 ms, without the sockets.
It is Blood alone, so it is the same in a program and in a page. Opus would need about half of the bytes, but it is a large library of others.

A code has only consonants, so no word comes out by chance, and no letter looks like a number. `lobby.code_in(text)` finds it also in small letters and with gaps.

## The server

For a game of `peers` there is a ready program:

```sh
sh tools/build.sh hall && tools/bit web puck
HALL_GAMES=puck-1 HALL_PAGE=dist/puck-web HALL_CHAT=1 HALL_VOICE=1 GATE_KEEPS=dist/puck.players GATE_REPORTS=dist/puck.reports dist/hall
```

Then open http://127.0.0.1:8080 in two windows. Start it as a user of its own, with `umask 077`: the two files are about people.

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
| Whom they blocked, and until when they are quiet | the same | the same |
| What they wrote | in memory: the last 20 lines, with who got them | 5 minutes, at most 6 |
| What they said with their voice | nowhere: each line goes on at once | not at all |
| A report: when, in which game, the sums of both keys, the name, the reason, and the lines that the reporter got | the file of `GATE_REPORTS` | 30 days |
| The address of somebody who reported | in memory, so that three reports from one home count as one | a day |

Without `GATE_KEEPS` and `GATE_REPORTS` nothing goes into a file. The log has none of it. **Write these lines into the words about privacy of your game**, and say who reads the reports. A player who deletes their key cannot be found again, not even by you. The server knows no account, no age and no e-mail address. Who deletes the data of the page, or the file of the key, is somebody new.

## The lines

The program or the page round the game carries each line that begins with `lobby`, `peers`, `realm`, `chat` or `voice` as it is, and says these itself:

| Line | Who says it |
| --- | --- |
| `lobby none`, `lobby lost` | The program outside, to the game: there is no server, or it does not answer now. |
| `lobby region europe` | The program outside: the part of the world. |
| `lobby invited BCDFG`, `lobby link https://...#join=` | The program outside: the player came with this code; the address before a code, for an invitation. |
| `lobby hello KEY`, `lobby again KEY` | The program outside, to the server: who comes, and `again` after a broken connection. **The key is a secret of the player**, so the game never hears it. |
| `lobby make puck-1 2`, `lobby join puck-1 BCDFG`, `lobby leave`, `lobby name Ada` | The game, to the server. |
| `lobby look puck-1 2 europe`, `lobby won 0`, `lobby draw` | The game: it looks for strangers from this part of the world, and who won. The server says `lobby looks` until somebody is there. |
| `chat on`, `chat off`, `chat say Hello` | The game: whether this player wants messages, and one of them. |
| `voice on`, `voice off`, `voice` with 300 letters | The game: whether this player wants to hear and be heard, and 40 ms of their voice. |
| `lobby block 1`, `lobby unblock 1`, `lobby report 1 words` | The game: about the player in this seat. |
| `lobby open`, `lobby room BCDFG 1 2`, `lobby here 0 1`, `lobby away 0`, `lobby out` | The server: it hears you; your room, your seat and how many there are; who is there; whose connection broke; you are in no room. |
| `lobby no code`, `game`, `full`, `wait`, `busy`, `lobby elsewhere` | The server: why not. |
| `lobby slow`, `lobby quiet`, `lobby reported` | The server: too many lines; this player can write and say nothing for a day; the report is written. |
| `private name 1 Ada`, `private chat 1 Hello`, `private voice 1` with the letters, `private blocked 1 3` | The server: what somebody calls themselves, what they wrote and said, and whom this player blocked. Lines that begin with `private` are in `app.private_messages()` and on no tape. |

`lobby.Hall` is the server without a network: `hall.meet(wire, address)`, `hall.hear(wire, line)`, `hall.gone(wire)`, `hall.step()`, `hall.tell()` and `hall.ended()`, as for [`realm`](realm.md#the-server-alone).

## Limits

- Tried on one computer with Linux: two pages in a hidden Chrome with nothing in common, two programs with the bridge, players over sockets in `blood test`. The voice went from one page to another with the microphone that Chrome makes up, and nobody has judged it with their ears. Nobody tried it between two homes, on Windows or behind a proxy.
- A player who deletes their key is new for the server: a block and a quiet day do not hold somebody who knows this. Only accounts can, and there are none.
- One program holds all rooms. When it ends, the rooms are gone, and the games say so and go on with the computer.
- Everything goes through the server, also when two players could reach each other directly. That works through each router and shows nobody the address of another one, but it costs the way there. A direct way with WebRTC exists only by hand, in [`ruckus`](../examples/ruckus/web/head.html).
- Phone apps have no microphone yet, a page on a phone has one.
- Friends from a store such as Steam need its program: that is [#48](https://github.com/anything-that-has-blood/bloodbit/issues/48).
