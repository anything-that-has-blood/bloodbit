# Messages: a program or a page round the game

Another program can say what happens in a game, and hear what the player does there: a server, a script, a page with the game in it. The engine has only the door. Connections, accounts and the state of the
world belong to the program outside. [`examples/errands`](../examples/errands/errands.blood) is a market square that is played like this.

```blood
for line in app.messages() { me.obey(mut app, line) }      // in `turn`: what came since the last one, in its order
app.post("clicked ada")                                    // to the outside
```

- A message is one line of text. JSON is a good form: `@derive(std.Json) struct Errand { who: str, to: str = "" }`, then `std.json.decode<Errand>(line)` and `std.json.encode(news)`.
- `app.scene.go(ada, map.path(at, door), speed: 1.6)` lets somebody walk there by one call, and `scene.arrived()` says when to answer. `app.look_after(ada)` shows the player who is meant.
- While a menu of `app.pause` stands before the game, messages wait for the next turn.
- Say `app.post("ready")` in `start`. Then the other side knows when it can send what the game must know first.
- Messages are input, like keys: a tape has them, so `load`, `same` and a report after a crash play them again. A report shows them to whoever reads it, so send no secrets.
- What other people wrote does not belong on a tape: a line that begins with `private ` is not among `app.messages()` but in `app.private_messages()`, without this word, and nothing keeps it. [The lobby](lobby.md) says the names of players this way.

A package that carries lines on a way of its own, as the lobby does, hands them to the game with `app.pass_on(line)` in `before`, and takes the lines of the game with `app.take_posts("peers ")` in `after`. Each must follow from the messages alone, so that a tape plays the same.

## A program

`BLOODBIT_MESSAGES=1` opens the door: standard input goes in, standard output comes out. Errors and notes of the engine go to standard error.

```sh
(echo '{"who":"ada","to":"forge","does":"Mends a gate"}'; cat) | BLOODBIT_MESSAGES=1 dist/errands
```

The other program must read what the game says, or the game waits when the pipe is full. When that program ends, the game goes on. Phones have no such door.

## A page

```js
document.addEventListener("bloodbit", () => {              // the door is open; put this script into web/head.html
    bloodbit.onmessage = (line) => console.log(line);
    bloodbit.send({ who: "ada", to: "forge" });            // a text, or a value that becomes JSON
});
```

A page that shows the game in a frame uses `postMessage`, both ways with `{ bloodbit: ... }`:

```js
addEventListener("message", ({ source, data }) => { if (source === frame.contentWindow) hear(data.bloodbit); });
frame.contentWindow.postMessage({ bloodbit: { who: "ada", to: "forge" } }, "https://games.example.com");
```

The game hears only a page of its own origin. Another one must stand in its `web/head.html`: `<meta name="bloodbit-parent" content="https://my.example.com">`.
A page in a hidden tab stands still, and all messages come in the first turn after it.

## Tests

- `tools/bit errands 'message {"who": "ada", "to": "forge"}' wait 4` sends one, and the answer has a line `posted ...` for what the game said.
- In Blood: `trial.turn([.Message("...")])`, then `trial.app.posted()`.
- In a file of `BLOODBIT_HANDS`: `10 message {"who":"ada","to":"forge"}` in frame 10.

## A server

`app.send_letter(bloodbit.Letter { name: "news", to: "https://example.org/news.txt" })` asks a server for a text. With `words: "..."` it sends them as a `POST`. The answer is a message in a later turn: `news 200`, and the text behind the end of this line.

- The number is that of HTTP. `news 000` says that no whole answer came within 40 seconds, or that it was longer than 64 KB. It follows no address to another place.
- The game never waits, and [a tape](games.md#the-loop) has the answer.
- At most four letters are on their way at once. It is for short texts now and then, not for a game over a network: that is [peers.md](peers.md) and [realm.md](realm.md).
- It works in the apps for phones too, there only with `https://`. Say in `start` what your letters tell about the player, or `app.collects([])` when it is nothing: `tools/bit pack` writes it [for Apple](shipping.md#privacy-and-age). A page needs a server that allows other sites (CORS).
- A hidden game sends nothing, except to the server in `BLOODBIT_SERVER`. In a test `trial.letters` has what the game wrote, and `trial.exchange_letters()` sends it to a server that the test started.
- What you send says something about a player. Ask them first, as [tally](tally.md#the-player-decides) does.
