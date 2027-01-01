# Languages, and games for all people

`examples/coins` has all of this in few lines: three languages, larger words, subtitles, and a menu for them.

![The coin game in German with very large words and a subtitle](people.png)

## Words in a file

`app.languages("words")` in `start` reads `assets/words.toml`, with one table for each language:

```toml
[en]
language = "English"
count = "{found} of {all} {all:coin|coins}"
again = "Again"

[de]
language = "Deutsch"
count = "{found} von {all} {all:Münze|Münzen}"
again = "Noch einmal"
```

- `app.tell(control, "count", [("found", "3"), ("all", "12")])` puts the words on a label or a button. When the player changes the language, they change by themselves.
  When the game wrote other words over them with `app.say`, those stay.
- `app.word("count", [...])` gives the words as text, for all other places. `if app.language_changed() { ... }` is the turn to ask for them again.
- `{found}` is a value. `{all:coin|coins}` takes the word that belongs to the number, by the rules of the language: English and German have two forms, Polish and Russian three, Arabic six, Japanese one.
- `language` is the name of the language in its own words, for the button in the settings.
- The words of the engine are in tables of the same language: `[de.pause]` (`title`, `hint`, `go_on`, `settings`, `again`, `quit`, `back`), `[de.settings]` (`sound`, `full`, `picture`, `fine`,
  `middle`, `fast`, `press`, `on`, `off`, `language`, `letters`, `normal`, `large`, `huge`, `subtitles`) and `[de.actions]` with the name of each `app.action`, and `way` for the words of `app.hints`.
  English ones are there without a table.

The player gets the language of the system, else the first one of the file. The settings have a button for another one; `app.speak("de")` does the same, and the engine keeps it. Without a window
the game has the first language, so that pictures and tests are the same on each computer. Save the file while the game runs, and the words change at once.

For the letters of each language see [Icons and languages](menus.md#icons-and-languages).

## What the player can set

`app.pause_menu()` or `app.settings(panel)` has a row for each of these when the game has a use for it:

- **Language**, with more than one in the file.
- **Size of words**: normal, large (1.25) and very large (1.5). It makes all menus larger, also the words on the buttons for fingers. These buttons and the stick keep their place.
- **Subtitles**: `app.subtitle(bark, "bark")` gives a sound its words, a name in the file or the words themselves. They stand on the window while the sound plays, with an arrow to the side from
  which it comes. A sound that the player is too far away to hear has none.
- **Keys and buttons**: the first key of each action. With a gamepad in the hands the same list shows and changes the buttons of the gamepad.

## Screen readers

A screen reader says which part of a menu has the keys, with its label and its state, and what `app.announce("You found a key")` says. It knows all controls that the player can reach now, in their order. It can walk through them, give one the keys, and press, switch or move it itself. It reads a field and writes it, and knows which letter the caret passes and what is selected. A game does nothing for it: `app.pause_menu()`, all of `app.menu` and the question after F12 have it.
Pressing Escape in `coins` gives "Paused, Go on, button", then "Settings, button" and "Sound, slider, 100 %".

| | How | Tried with |
| --- | --- | --- |
| Browser | the page has the words in a part that screen readers watch (`aria-live`), and each control as a true `button` or `input` that nobody sees, at its place and in the order of the menu | no screen reader yet, only the text of the page and clicks on its controls: `tools/bit browser` |
| Linux | AT-SPI ([`reader.blood`](../packages/window/reader.blood)) | Orca 46.1 on X11, from its log, when it knew only the control with the keys. The rest only with the questions of a program: `tools/speech/linux.sh` |
| Windows | UI Automation ([`said.c`](../packages/window/said.c)) | no screen reader yet, only the questions of a program: `tools\speech\windows.ps1` |
| macOS | NSAccessibility ([`said.m`](../packages/window/said.m)) | no screen reader yet, only the questions of a program: `sh tools/speech/macos.sh`, and inside of one program `sh tools/speech/inside.sh` |
| Phones | not yet | |

- **What is there**: the window with its title, and in it each control to which Tab or the arrows can go: a button, check box, slider or field with its name, its state and its place. Of an open dialog only its own, and while a list of choices is open only its button. A control that the player must scroll to has no place until it gets the keys. Words that nobody can reach with the keys are not there, so say what matters with `app.announce`.
- **Without a screen reader nothing happens**: on Linux one thread sleeps until the system says that one is on, also while the game runs already. A game without a window opens no connection, and without a bus it plays as always.
  Windows opens its library when a program asks for the first time. Windows and macOS tell when a program asks, and only then the game looks at its controls. A browser never tells it, so a page always has them.
- **Only what changed is told**: a control that is new, has other words, another state or another place, and the order when it is another one. While something moves, its place waits until it rests. `app.spots()` gives a test all controls as a screen reader knows them, and `app.keyed_spot()` the one with the keys.
  The look at a menu with 400 controls takes 0.1 ms in a turn on an M-series Mac, and nothing without a screen reader.
- **What it wants goes the way of a key.** The wish waits with the keys for the next turn, on the thread of the game, and there it becomes Enter, or Left and Right for a slider; a place such as 40 % moves the slider itself, at least one of its steps. It stands on the tape as `did-ask`, so a replay does the same.
- **A wish for a control that is gone does nothing.** Each one brings the number of the control and a mark of its words and its state. When the player cannot reach it by then (another menu lies over it, a dialog is open), or it says something else ("Buy" became "Sell", the box was switched), the game drops the wish. A press also gives the control the keys, and scrolls to it. Where a slider stands is not in the mark.
- **A field** tells its name (the label beside it, or else its hint) and its words. What a screen reader writes takes the place of all of them, in one line, as if the player had typed it: `menu.changed` tells the game. Words that are longer than the field takes are refused whole.
  On Linux single letters go in and out too, but two such changes within one turn both begin from the words before it.
- **The caret and the selection** of a field are told when they move, whoever moves them, and a screen reader can set both. It asks for the letter, the word and the line at any place. The caret stays where a screen reader put letters in or took them out.
  It can also ask where a letter is on the screen; only in a browser the element has no places that fit the letters of the game.
  The game counts letters, each a scalar of Unicode, and so does AT-SPI. Windows, macOS and browsers count units of UTF-16, where an emoji has two: `said.c`, `said.m` and the page change one into the other, and never cut an emoji in two.
  A field has one line and one selection. There is no field with more lines yet; one would also need an answer for the line of each letter.
- **No field hides what is typed**: `app.menu` has none for passwords, so the words of each field are told. One that hides them must give `App.spoken` no words.
- **To try it without one**: `tools/bit coins wait 1 press Escape reader hears press Down reader press reader set 40 look`, with `reader keys`, `press`, `less`, `more`, `set 40`, `write WORD` and `select 2 5` (the letters between these two places, and the caret at the second one; the same number twice only moves the caret) for the control that has the keys, or for another one: `reader press on Settings`. `reader hears` lists all, and says of a field where the caret stands and what is selected. `tools/bit browser dist/coins-web` knows them too, with `reader all` in place of `hears`, and uses the elements of the page.
- **Why not AccessKit**, which has all three systems behind one C interface: it is written in Rust, so each release would need one more ready library for each system. For Linux alone it brings about 110 packages of others and 2 MB for each finished game.
  D-Bus is a socket with simple messages, so Blood speaks it itself, without a library. Windows and macOS have theirs built in, and the controls need only a few hundred lines there.
- `sh tools/hidden.sh sh tools/speech/linux.sh dist/coins dist/paint` asks the bus for all controls of the pause menu, as a screen reader does, gives one the keys, opens the settings, moves the slider and switches a check box, and then writes into the field of `paint`, moves its caret and selects there. It needs `at-spi2-core` and `gdbus`. The CI runs it, and those for Windows and macOS, when a file for them changed (`speech.yml`).
- To hear a game yourself: `orca --debug-file=orca.log`, then the game. The lines with `SPEECH OUTPUT` in the log are what Orca said.

## Checks

- `tools/bit GAME check words` finds words that a language does not have, places for values that differ, too few forms for numbers, and words that do not fit: it looks at the open menu in each
  language and, also with very large words, in five windows: the present one, a computer, a wide screen, and a phone that lies and that stands.
- `tools/bit GAME check colours` finds words that are hard to read (a contrast under 3, as the WCAG counts it), and things that most people see at once but that look like what is round them to
  people who mix up red and green, or blue and yellow. One man of twelve does. A rim, another brightness or a sign repairs it.
- `check` without a word does both of them too. It looks at one place and time: open a menu first to check it, `tools/bit coins press Escape check words colours`.
- `tools/bit GAME language de look`, `letters huge look` and `eyes green look` (or `red`, `blue`) show the picture that such a player sees.
- For colours that a game chooses, a test: `assert bloodbit.least_difference([red_team, blue_team]) > 0.07`. `bloodbit.FOR_ALL_EYES` has eight that everybody can tell apart.
