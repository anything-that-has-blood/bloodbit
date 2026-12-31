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

While the window of the lobby is open, the hints of the keys and the stick of a phone are away, because the box needs their place. What the game chose with `app.hints` holds again when it closes.
`tools/bit GAME check` does not see this window by itself: without a server there is no button for it. Say the lines of a server, then look:

```sh
tools/bit puck "message lobby open" "message lobby room QWFPG 0 2" "message lobby here 0 1" press Tab check menus
```

### A direct way

```blood
rooms.direct = true                // in `start`, for a game of `peers`: the window gets `Connect directly to the others`
```

Then what the players press goes from one browser to the other, and no longer through the server. **It shows each player the internet address of the other one**, which tells roughly where somebody lives and can be used to disturb their connection, and **with a VPN it can be the true one**. So nothing of it happens before all of these agree:

- the game with `direct`, the server with `HALL_DIRECT=1` or `lobby.Rules { direct: true }`, and **both players**. The switch asks a question that says what the others will see, and its first answer is no.
- A yes for a room with a code is kept for the next one, until the player turns it off. **A yes for friends is none for strangers**: in a room from the search the question is another one, its yes holds for that match only, and so does each room that began with strangers, also when somebody comes later with its code.
- Block and report end the direct way at once, and there is no new one. The other player is not told why, only that the lines go through the server.

**The window says which way it is**: `Connected directly`, or `Through the server, until all agree and a direct way is found`. `lobby.is_direct(seat)` tells it to the game, and `lobby.agree()` is for a window of your own that asks the same question.

- **The match does not notice the change.** A line has all that the other one did not confirm, so it may come on both ways or on one. A new way carries the lines beside the server until it held for a second. When nothing was confirmed on it for a fifth of a second, all lines go through the server again, before a match has to wait (half a second).
  While the direct way works, about four lines in a second still go through the server and keep that way open.
- With more than two players each two have a way of their own. The server carries the lines until all others can be reached directly.
- **Only what the players press goes there.** Messages, voices, names, reports and who won stay with the server. What comes directly counts only as hands of the seat at the other end, with the letters, the length and the rate that the server allows. A cheat can do there what they can do through the server, and no more.
- **Only between two pages.** A program and an app for phones go through the server as before, also together with a page: the way of a browser (WebRTC) needs its own encryption (DTLS) and its own transport (SCTP), which Blood does not have, and the library of others for it is large.
- A world of [`realm`](realm.md) stays on the server, because the server decides there. `direct` changes nothing in it.

**A browser must learn its own address** to find a way out of a home. The server tells it, when you name a UDP port:

```sh
HALL_DIRECT=1 GATE_STUN=3478 HALL_GAMES=puck-1 HALL_PAGE=dist/puck-web dist/hall
```

- Open this UDP port in the firewall, beside the one of the page. **A proxy for HTTP does not carry it**: the port must reach this program directly. When it has another name than the page, write `GATE_STUN=stun.example.org:3478`.
- Without `GATE_STUN` only players in the same network find each other directly. bloodbit names no server of others: such a server would learn who plays.
- It answers one question of STUN (RFC 8489) and nothing else, over IPv4. An answer has 32 bytes for a question of 20 or more, an address gets 20 at once and then two in a second, and all together at most 960 in a second. Everything else gets no answer.
- **No browser gets an address of the other one before both have named all of their own**, because it sends something there by each way out of its computer. The server compares them with the address from which it sees the player. Another one of the same family (IPv4 or IPv6), a question without an answer, or nothing after 20 seconds, and this player has no direct way in this room.
  An address that comes later, because the network of the computer changed, ends it too. So nobody can send the browser of another player to a stranger.
- Addresses of the other family cannot be compared, so nobody hears them, and two players whom the server sees in different families stay with the server. Addresses inside of a home go only to somebody whom the server sees in the same home.
- **This finds a browser that goes round a VPN, but it is no promise.** When the VPN breaks during a match, the browser may go on past it and show the true address before the page knows. Without `GATE_STUN` the server learns no address of the world, so it cannot find such a way; then only players in one home are connected, or behind one VPN. And a browser that does not say that a question had no answer hides one way out. That is why the question to the player says it. Whoever needs their VPN to hide them should say no.
- Some routers let no direct way through, often those of phone networks and companies. There is no relay beside the server, so these players go on through it.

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
| That they agreed to a direct way | in memory | until they leave the room |
| The addresses that two browsers tell each other for a direct way | in memory, until both named all of theirs | at most 20 seconds, or until one of them ends it |
| What they said with their voice | nowhere: each line goes on at once | not at all |
| A report: when, in which game, the sums of both keys, the name, the reason, and the lines that the reporter got | the file of `GATE_REPORTS` | 30 days |
| The address of somebody who reported | in memory, so that three reports from one home count as one | a day |

With a direct way the other players see the address too, and what they do with it nobody can limit. Without `GATE_KEEPS` and `GATE_REPORTS` nothing goes into a file. The log has none of it. **Write these lines into the words about privacy of your game**, and say who reads the reports. A player who deletes their key cannot be found again, not even by you. The server knows no account, no age and no e-mail address. Who deletes the data of the page, or the file of the key, is somebody new.

## The lines

The program or the page round the game carries each line that begins with `lobby`, `peers`, `realm`, `chat`, `voice` or `direct` as it is, apart from those that the page itself needs, and says these itself:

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
| `direct can`, `direct may friends` | The page, to the game: it can connect directly. The server: this room may, and whether it is one of `friends` or `strangers`. |
| `direct on friends`, `direct off` | The game: this player agrees for this kind of room, or not. |
| `direct begin 1 7 offer 3478`, `direct end 1 7` | The server, to the page: connect to seat 1 (connection 7; the other page gets `answer`), and ask at this port for the own address. The game does not hear it. |
| `direct to 1 7 self ...`, `direct to 1 7 at ADDRESS PORT` | The page, to the server, which says it to the other page as `direct from 0 7 ...`: the keys of the connection at once, and an address to try when both pages are done. Neither the game nor its tape has them. |
| `direct to 1 7 done`, `direct to 1 7 unsure` | The page, to the server: these were all addresses, or it cannot know them all, and then there is no direct way. |
| `direct up 1`, `direct down 1` | The page, to the game: the connection to seat 1 stands or is over. |
| `direct send 1 81 79 peers ...`, `direct heard 1 80 81 peers ...` | The game, to the page, and back: a line for or from seat 1, with its number and the newest number from there. |
| `lobby slow`, `lobby quiet`, `lobby reported` | The server: too many lines; this player can write and say nothing for a day; the report is written. |
| `private name 1 Ada`, `private chat 1 Hello`, `private voice 1` with the letters, `private blocked 1 3` | The server: what somebody calls themselves, what they wrote and said, and whom this player blocked. Lines that begin with `private` are in `app.private_messages()` and on no tape. |

`lobby.Hall` is the server without a network: `hall.meet(wire, address)`, `hall.hear(wire, line)`, `hall.gone(wire)`, `hall.step()`, `hall.tell()` and `hall.ended()`, as for [`realm`](realm.md#the-server-alone).

## Limits

- Tried on one computer with Linux: two pages in a hidden Chrome with nothing in common, two programs with the bridge, players over sockets in `blood test`. The voice went from one page to another with the microphone that Chrome makes up, and nobody has judged it with their ears. Nobody tried it between two homes, on Windows or behind a proxy.
- A player who deletes their key is new for the server: a block and a quiet day do not hold somebody who knows this. Only accounts can, and there are none.
- One program holds all rooms. When it ends, the rooms are gone, and the games say so and go on with the computer.
- Without a [direct way](#a-direct-way) everything goes through the server. That works through each router and shows nobody the address of another one, but it costs the way there.
- The direct way was tried with two pages in one hidden Chrome on a Mac, with the server on the same computer: a line took 0.6 ms directly and 11 ms through the server (the middle one of 131 each, at about 22 pictures a second), because the server hands lines on 60 times a second. How much a true way saves depends on how far the server is.
  **Nobody tried it through a true router, between two homes, in Firefox, in Safari or on a phone.** Chrome hides the addresses of a home behind names, and those names were not found on that Mac, also without bloodbit; the test had this turned off. When names are not found, two players in one home stay with the server.
  A true VPN was not tried either: in the test a small proxy and a small server for the question made up the addresses.
- Phone apps have no microphone yet, a page on a phone has one.
- Friends from a store such as Steam need its program: that is [#48](https://github.com/anything-that-has-blood/bloodbit/issues/48).
