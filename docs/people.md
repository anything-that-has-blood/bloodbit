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

A screen reader says which part of a menu has the keys, with its label and its state, and what `app.announce("You found a key")` says. It can press this button, switch this check box and move this slider itself. A game does nothing for it: `app.pause_menu()` and all of `app.menu` have it.
Pressing Escape in `coins` gives "Paused, Go on, button", then "Settings, button" and "Sound, slider, 100 %".

| | How | Tried with |
| --- | --- | --- |
| Browser | the page has the words in a part that screen readers watch (`aria-live`), and the control as a true `button` or `input` that nobody sees | no screen reader yet, only the text of the page and clicks on its control: `tools/bit browser` |
| Linux | AT-SPI ([`reader.blood`](../packages/window/reader.blood)) | Orca 46.1 on X11, from its log. Presses only as messages in tests |
| Windows | UI Automation ([`said.c`](../packages/window/said.c)) | no screen reader yet, only the questions of a program: `tools\speech\windows.ps1`. Its presses were not tried yet |
| macOS | NSAccessibility ([`said.m`](../packages/window/said.m)) | no screen reader yet, only the questions of a program: `sh tools/speech/macos.sh`. Its presses only inside of one program: `sh tools/speech/inside.sh` |
| Phones | not yet | |

- **What is there**: the window with its title, and in it the one control that has the keys, as a button, check box, slider or field. Words that nobody can reach with the keys are not there, so say what matters with `app.announce`.
- **Without a screen reader nothing happens**: on Linux one thread sleeps until the system says that one is on, also while the game runs already. A game without a window opens no connection, and without a bus it plays as always.
  Windows opens its library when a program asks for the first time. On macOS each move of the keys tells the system, which drops it when nobody listens.
- **What it wants goes the way of a key.** The wish waits with the keys for the next turn, on the thread of the game, and there it becomes Enter, or Left and Right for a slider; a place such as 40 % moves the slider itself, at least one of its steps. It stands on the tape as `did-ask`, so a replay does the same.
- **A wish for a control that is gone does nothing.** Each one brings the number of the control and a mark of its words and its state. When another control has the keys by then, or this one says something else ("Buy" became "Sell", the box was switched), the game drops the wish. Where a slider stands is not in the mark.
- **What a screen reader cannot do**: go to another control by itself, because only the one with the keys is there, and write into a field. The player does both with the keys.
- **To try it without one**: `tools/bit coins wait 1 press Escape reader hears press Down reader press reader set 40 look`, with `reader hears`, `press`, `less`, `more` and `set 40` for the control that has the keys. `tools/bit browser dist/coins-web` knows them too, without `hears`, and uses the control of the page.
- **Why not AccessKit**, which has all three systems behind one C interface: it is written in Rust, so each release would need one more ready library for each system. For Linux alone it brings about 110 packages of others and 2 MB for each finished game.
  D-Bus is a socket with simple messages, so Blood speaks it itself, without a library. Windows and macOS have theirs built in, and one control needs only a few hundred lines there.
- `sh tools/hidden.sh sh tools/speech/linux.sh dist/coins` asks the bus for the names in the pause menu, as a screen reader does, opens the settings, moves the slider and switches a check box. It needs `at-spi2-core` and `gdbus`. The CI runs it, and those for Windows and macOS, when a file for them changed (`speech.yml`).
- To hear a game yourself: `orca --debug-file=orca.log`, then the game. The lines with `SPEECH OUTPUT` in the log are what Orca said.

## Checks

- `tools/bit GAME check words` finds words that a language does not have, places for values that differ, too few forms for numbers, and words that do not fit: it looks at the open menu in each
  language and, also with very large words, in five windows: the present one, a computer, a wide screen, and a phone that lies and that stands.
- `tools/bit GAME check colours` finds words that are hard to read (a contrast under 3, as the WCAG counts it), and things that most people see at once but that look like what is round them to
  people who mix up red and green, or blue and yellow. One man of twelve does. A rim, another brightness or a sign repairs it.
- `check` without a word does both of them too. It looks at one place and time: open a menu first to check it, `tools/bit coins press Escape check words colours`.
- `tools/bit GAME language de look`, `letters huge look` and `eyes green look` (or `red`, `blue`) show the picture that such a player sees.
- For colours that a game chooses, a test: `assert bloodbit.least_difference([red_team, blue_team]) > 0.07`. `bloodbit.FOR_ALL_EYES` has eight that everybody can tell apart.
