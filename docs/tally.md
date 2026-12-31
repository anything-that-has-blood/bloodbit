# After the release: what players do, new values, experiments

The optional package `tally`. A game that does not name it has none of its code.

- **Statistics**: where players stop, how long they need for a level, how many pictures come late.
- **Settings**: other prices or levels from your server, without a new version of the game.
- **Experiments**: half of the players get another value, and the answer says whether the difference is larger than chance.

[`examples/coins`](../examples/coins/coins.blood) notes how long each round took. [`examples/orchard`](../examples/orchard/orchard.blood) has all of it.

```blood
struct Shop { tally: tally.Tally = tally.Tally { server: "https://tally.example.org", version: "1.2.0", settings: ["prices"] }, prices: Prices = Prices {}, ... }

fn parts(mut me: Shop, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.tally, mut app) }

me.tally.note("round", seconds)                    // a number under a name
me.tally.begin("level_3")                          // a place; then `end()` when it is won, `leave()` when the player gives up
me.tally.ask(mut app)                              // the question, after a round: once, and only with a server
if app.renew("prices", mut me.prices) { ... }      // new values from the server, or from a saved file
let price = if me.tally.tries("cheap_hat") { 1 } else { 3 }
me.tally.result("cheap_hat")                       // the player bought it
```

All of it belongs in `turn`: the answer of the player is read after `start`.

## To see it

```
$ tools/bit tally orchard
.cache/home/Orchard/tally.txt
caught: 12 times, from 3.0 to 12.0, half of them below 9.5, together 104.0
day_1: begun 6 times, ended 5 times (83.3 %), half of these in less than 13.05 s, left once, half of these before 13.05 s, late pictures: 0.0 of 1000
```

- `tools/bit tally FILE` reads the file of a server: the same words for all players together.
- `tools/bit GAME "tally log"` tells it for a hidden game, `"tally file"` gives the lines, and `"tally page"` opens the page for the player. `"tally say yes"` answers the question, `"tally try cheap_hat b"` plays one side of an experiment and notes nothing.
- `note` is for things that happen now and then. More than 200 entries in a minute are a mistake, which `tools/bit` shows.
- A picture is late after 0.04 s (`late`). A place with less than 60 pictures tells nothing about them. A pause does not count.
- A game that ends in the middle of a place leaves it there. When the system ends the game, the next start notes it, at most 30 seconds too short.

## What an entry has

A line of text: a kind, a name from the code of the game, and a number.

```
begin level_3 0
end level_3 43.217
late level_3 1.2
tried cheap_hat.b 0
```

- **It has nothing else**: no time, no date, no player, no computer.
- A name has letters, digits, `_` and `-`, and at most 40 of them. So a game cannot note what somebody typed. Another name is a mistake that `tools/bit` shows.
- The entries lie in `tally.txt` beside the saves of the player, at most 1,000; then the oldest go. It is text, and whoever wants to can read it or delete it.

## The player decides

- **The first answer is no.** Until the player says yes, the entries stay on their computer. What was noted before a yes stays there also after it.
- **A no stays.** It throws away all that was noted, nothing is noted from then on, and the game does not ask again. A new start or an old saved game changes nothing about it.
- `ask` stops the game and puts the question, with "No" chosen first. Without a server it does nothing.
- **`me.tally.show(mut app)` opens a page with every line that the game keeps**, a button that deletes all, and one to change the answer. Put a button for it into your settings. While `me.tally.is_open()`, hide your own labels and call `app.hints(false)`, so that the page has a phone for itself.
- With a switch of your own: `answer_now()` and `agree(.Yes)` or `agree(.No)`.
- The words are in `Tally.words`. With [languages](people.md) give them as `tally.title`, `tally.about`, `tally.yes`, `tally.no`, `tally.look`, `tally.page`, `tally.is_open`, `tally.is_yes`, `tally.is_no`, `tally.nothing`, `tally.delete`, `tally.stop` and `tally.back`.

**What goes out after a yes**, once a minute and at the end: the new entries, the version of the game, the system (`windows`, `linux`, `macos`, `web`), and a number that is new for each letter, so that a letter that comes twice counts once.

- A server sees the IP address of who writes to it, and a page also says what browser it is and from which site. `servers/hub` writes none of that down.
- What the server has cannot be told from what others sent, so nobody can delete the part of one player there. Say that in your privacy notes, and [what the stores want to know](shipping.md#privacy-and-age).
- A letter without an answer goes out again, later each time, up to an hour apart.
- The settings are asked for before a yes too. That question says nothing about the player, but the server sees the IP address. With `settings` empty nobody asks.

## The server

```
sh tools/build.sh hub
HUB_ADDRESS=0.0.0.0 HUB_FOLDER=hub dist/hub
tools/bit tally hub/tally.txt
```

[`servers/hub`](../servers/hub/hub.blood) is one small program on [Bloodline](https://github.com/anything-that-has-blood/bloodline), without a window. It takes letters at `/letters` and appends them to `hub/tally.txt`, each with its day. It gives the files of `hub/settings`.

| Variable | What it does |
| --- | --- |
| `HUB_ADDRESS`, `HUB_PORT` | `127.0.0.1` and `8124` without them |
| `HUB_FOLDER` | the folder with `tally.txt` and `settings`, `hub` without it |
| `HUB_PAGE` | the folder of a game from `tools/bit web`, which this server also serves |
| `HUB_MOST` | so many bytes `tally.txt` has at most, 256 MB without it |

- It speaks plain HTTP. For players outside, a proxy such as Caddy in front of it has the certificate. Turn the log of the proxy off, or it keeps the addresses. Phones take only `https://`.
- **Anybody can send letters to it**, true ones and false ones. The server only takes what has the form of an entry. Do not pay anybody by these numbers.
- A server of your own needs two answers: `POST /letters` with 204 when it has the text, and `GET /settings/NAME.toml`.
- To try it: `BLOODBIT_SERVER=http://127.0.0.1:8124` takes the place of each server, also for a hidden game. Without it a hidden game sends nothing. In a page, a line `tally server https://...` from [the page](messages.md) names the server when the game has none, see [orchard](../examples/orchard/web/head.html).

## Settings

`settings: ["prices"]` asks the server for `settings/prices.toml` at the start and every ten minutes (`looks`). The game takes it with `app.renew`, as if somebody had saved the [content file](content.md).

- The text goes through the same types and limits as your own file. So give each number its limits: `@bloodbit.Content(low: "0", high: "99") hat: i32`.
- **A server that is slow, gone or hostile changes nothing.** One wrong value, a text of more than 64 KB, one that was cut, or an address that leads elsewhere: the game keeps the values that it has.
- They are values, never code. A name that is not in `settings` is not taken.
- The next start begins with the values of the game again, until the server answers.
- On a phone the system asks the server, and it works as elsewhere. `tools/bit pack` gives an app with a `server` the right to use the network, and tells Apple what `tally` collects.
- [The tape](games.md#the-loop) has the answers of the server, so a report or a problem plays again without it.

## Experiments

`tries("cheap_hat")` is true for half of the players who said yes, and always the same for one player. All others get false: they play the game that everybody knows.

- The half comes from a number between 0 and 16,383, so many players share each. It stays on the computer of the player and never goes out with the letters. The tape has it, and with it a [report after a crash](shipping.md#reports-after-a-crash).
- `result("cheap_hat")` counts once for each player, the first time. With a number it also says how much: `result("cheap_hat", coins)`.

```
experiment cheap_hat
  a: 512 players, 61 with a result (11.9 %), 14.0 in the mean
  b: 498 players, 94 with a result (18.9 %), 15.0 in the mean
  How many: the difference is larger than chance. Two equal groups show one like this in 0.2 of 100 experiments
  How much: the difference is not larger than chance. Two equal groups show one like this in 18.6 of 100 experiments
```

- "How many" is the exact test of Fisher, "how much" the t-test of Welch, both for two sides. "Larger than chance" means less than 5 of 100. The tests compare both with numbers from books, and with 400 experiments between two equal groups.
- **Choose the number of players before you begin, and read the answer once, when you have them.** Who looks each day and stops at the first "larger than chance" finds one much more often than 5 times of 100.
- Of twenty experiments without any effect one says "larger than chance" all the same. Do a surprising one again.
- "How much" compares only those who have a result. When the groups differ in "how many", they are other people, and "how much" can mislead.
- When one group is much larger than the other, players of one group get lost, for example in a crash. Then there is no answer.

## What is missing

- Purchases in the stores of phones are in [shipping.md](shipping.md). A server that checks them is in [till.md](till.md). Those of Steam are open.
