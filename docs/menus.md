# Menus

`app.menu` puts panels, words, buttons, lists and more on the window. Mouse, fingers, keys and gamepad work in all of them. The example
[`bazaar`](../examples/bazaar/bazaar.blood) uses everything on this page. The names of all calls: `tools/bit api Menu`.

## A look of your own

```blood
app.menu.style(bloodbit.Style { words: 0xf5e6c8, box: 0x2f1d12, button: 0x7d4c25, mark: 0xe9a13b, size: 17, corner: 7, font: "assets/pirata.ttf" })
```

One call in `start` changes all menus, also the hints and the pause menu. Fields that you do not name keep a dark, quiet look. `box_picture` and `button_picture` are
pictures as frames: their corners of `cut` pixels keep their size. A second value gives the look to one panel only: `app.menu.style(look, panel)`. Without a call the menus look as before.

**Words over the game without a box**: `outline: 2.0` draws a line of two points round each letter, in `outline_colour` (black at first), and `clear: 1.0` takes the box away. So a speed or a name stays
readable over snow, sky and shadow. Labels, buttons and check boxes have the line, fields to write in do not. The example [`caption`](../examples/caption/caption.blood) has a slider for it.

## Phones

You do nothing for them. A point of a menu is as large as a point of the system, so 16 points are easy to read on a dense screen too. All that lies on a side or in the middle of the
window, `app.label(words, x, y)` and `menu.move_to` keep away from the notch and the bars, also after the phone turns, while the picture and a control that fills the window reach its edges. Both sides
keep the same distance, so the middle stays the middle. A press on a `menu.field` opens the keyboard above which the field stays; Enter, the back button and a press elsewhere close it.

The small buttons for the pause and the view lie in the upper right corner. A panel at `.TopRight` leaves it to them by itself: it stands below them on a phone that stands, and beside them on one that lies.
The other panels at the upper and the lower edge go up or down as far as the stick and the buttons need, and stay there when their words get shorter again. The stick and the buttons keep their size and their place when the player takes larger letters.
A panel that is too high for that, one at `.Left`, `.Right` or `.Middle`, and what you put there by hand (`move_to`) does not move: `app.thumbs()` has the places of all buttons for fingers, and `check menus` names what is under one, and a stick or a button that leaves the window.
A phone that lies is only 232 points high with very large letters: three lines fit above the stick. `airmail` shows its dial or its long sentence there, not both.

`tools/bit GAME resize 1688 780 phone look` shows a phone that lies, `resize 780 1688 phone` one that stands: two pixels for each point, a notch, and the stick and buttons of `app.touch`.
`check menus` looks at both, and also at what opens behind each button that is there at that moment. For what lies deeper, go there first: `tools/bit GAME click Settings check menus`. Such a window is only 390 points wide, so a long row needs `menu.columns(grid, 1)` there, and with `app.fingers()` the buttons on the glass may do the work of a list.

## Lists and long words

`menu.list(panel, 300.0, 250.0)` is a column that scrolls when more is in it than fits: with the wheel, a finger, the bar, and with the keys, which bring each control into view. In a narrow window it gets narrower, as `menu.text` does.
`menu.scroll(panel)` is a column as high as what is in it, which scrolls only while the window is too low: put the long part of a panel into it, and the panel fits a phone that lies, also with very large letters.
`menu.text(panel, words, 330.0)` breaks long words into lines of that width, and shorter ones as long as the window is narrower.

## The mouse and the keys

- All of a panel takes the click, also a drawing or a label in it. While the game has the mouse with `app.catch_mouse(true)`, the menus feel no mouse: call `app.catch_mouse(false)` before a panel with buttons.
- `menu.focus(button)` lets Enter, Space and the lower button of a gamepad press it. A button keeps the keys after a click too, so Space and the arrows do not reach the game: `menu.focus(bloodbit.Control {})` gives them back. A hidden button has no keys.
- `menu.under_mouse()` is true while the mouse is on a panel or a list: ask it before the wheel moves the camera. `menu.writes()` is true while the player writes in a field: the keys do not reach `app.input` then.

## Copy and paste

A field of a menu copies, cuts and pastes by itself, with Ctrl and C, X and V, on a Mac with Cmd. For words that belong to no field, such as the code of a level, a saved game or an invitation:

```blood
if menu.clicked(copy) { app.copy_words(level.words()) }
if menu.clicked(paste) { app.paste_words() }                              // behind a button: it asks for what is on the clipboard
if app.pasted() is .Some(words) { me.level = read(words) ?? me.level }    // in a later turn, also after Ctrl+V without a button
```

- `app.pasted()` has the words for one turn, up to 16 MB with all their lines. A field that has the keys takes them for itself, in one line.
- **They come from outside, so they can be anything.** Read them as a file from a stranger: what is wrong gives a message and no crash.
- A browser gives the clipboard only after a click or a key, and with `paste_words` some ask the player first. When the player says no, nothing comes. Ctrl+V needs no question, so say it beside the button.
- `tools/bit GAME paste some words` pastes in a test, and `tools/bit browser dist/GAME-web paste some words` in the page. A tape and a report hold what was pasted, as they hold what was typed ([shipping.md](shipping.md)).

## Signs over things

```blood
let sign = app.sign(guard, 2.0)          // 2 metres over the node
app.menu.label(sign, "Guard")
let health = app.menu.bar(sign, 1.0, 0x7cc25a)
```

The sign follows the node in every frame, behind all panels. It is gone while the node is hidden, behind the camera, or more than `far` metres away (40 at first), and is removed
with the node. Walls do not hide it: `app.scene.cast` tells whether something is between, and `app.menu.show(sign, false)` hides the sign.

## Movement

`menu.open(panel, .Left)` lets a panel come from the left and become clear, `menu.close(panel, .Left)` takes it away again. `menu.tween(control, change, seconds: 0.6, ease: .Out)` has the
changes `.Count(250.0)` (the first number in the words of a label), `.Fill(0.5)` (a bar or a slider), `.Fade(0.4)` and `.Slide(x, y)`. `menu.tweening(control)` asks.

## Icons and languages

After `menu.icon("coin", "assets/coin.png")` the words `"12 [coin]"` show the picture, in labels, buttons and hints. Give the names before the words that use them.
`menu.icon_image` takes the picture from numbers.

Styles inside a line: `"[b]bold[/] and [#fc4]gold[/]"`. The colour has one letter each for red, green and blue, as in CSS, and `[/]` ends the last style. Labels, buttons and hints know them.
Bold letters are thicker and stand as far from each other as the others, so bold words are a little wider.
`menu.spell(label, 12)` shows only the first 12 letters, and `menu.count_letters(label)` says how many there are, for words that come one by one.

Latin, Greek, Cyrillic, Hebrew and Arabic letters are always there. Arabic letters are joined, and lines run from right to left where they must. For Chinese, Japanese or
Korean give a font: `menu.letters_from("assets/noto.ttf")` (TrueType). Such fonts have some megabytes; one with only the letters of the game has some kilobytes.
A field in which the player writes shows Arabic letters unjoined and from left to right. Letters of India and Thailand, which change their shape in other ways, are not joined.

## Parts that are ready

- **Pause**: `app.pause_menu()` in `start` is all. Its settings also have the ratio of the picture, such as 16:9 on a wide screen. Escape, the button Start or a small button on a phone opens it, and so does a caught mouse that gets away (Escape in a browser, another window): go on, settings, start again, quit. While it is open `turn` is not called,
  tweens, particles, clips and the sounds of things stand still. Water and grass, which move by a shader, go on. `app.pause(true)` opens it from the game, `app.paused()` asks,
  `app.start_again()` begins the game again. Where the window shows hints (`app.action`, `app.hints`), the last one is "Escape Pause", or "Start Pause" with a gamepad, and a click on it opens the menu; an action of yours with that key takes its place. `bloodbit.PauseWords` has other words; a line with no words is not there. For more than one language see [people.md](people.md).
- **Settings**: sound, the fineness of the picture, the size of the words, the language, subtitles, the whole screen, and the first key (or button of the gamepad) of each `app.action`. The player presses a key, and an action that had it gets the old one.
  A game with `app.lever` has one more page there while a wheel, pedals, a flight stick or a throttle is plugged in: which axis or button does what, and how it feels (`GearWords`).
  All of it stays with `app.save`. They are in the pause menu; `app.settings(panel)` puts them into a menu of your own. The pause menu scrolls in a small window and puts its two columns below each other in a narrow one. Keep the words of `app.option` short: 22 letters fit a phone that stands with very large letters.
  `app.option("rain", "Rain")` in `start` adds a check box of the game, for example for an effect that costs time. `app.chosen("rain")` asks for it in `turn`, and `app.choose("rain", false)` switches it, for example with a key.
- **Bags**: `let bag = menu.bag(panel, 6, 24)` is a grid of cells. `menu.give(bag, bloodbit.Goods { icon: "apple", count: 3, words: "Apple" })`, `menu.take(bag, "apple", 2)`, `menu.lay(bag, cell, goods)`
  and `menu.goods(bag, cell)`. The player drags a thing to another cell, also of another bag, or presses one cell and then the other. `menu.changed(bag)` tells it to the game.
- **Small map**: `let map = app.map(panel, hero, 170.0, metres: 60.0)` shows the hero in the middle. `app.map_mark(map, node, 0x7cc25a)` adds a dot, and `app.map_ground(map, shapes)` the ground in metres:
  `bloodbit.Stroke.box`, `disc`, `line` and `shape`. `turns: true` turns the map with the hero.
- **Arrows** to enemies or goals out of sight: `app.point_to(enemy, hero, colour: 0xff3b26, far: 18.0)` stands round the middle of the window while the camera does not see the node. A near one is larger, and the six nearest are there.
- **Charts**: `let chart = menu.chart(panel, 340.0, 110.0, .Lines)` (or `.Bars`, `.Shares`), then `menu.plot(chart, [bloodbit.Series { name: "bread", values }], days)` as often as it changes. The mouse over the chart or the slider below it
  chooses a time, and its values stand below in words, also for keys, a gamepad and a screen reader. `menu.chosen_time(chart)` tells it to the game. A series without a colour gets one that colour-blind players can tell from the others.
- **Values over time**: a `bloodbit.History` in the world gets `add(value)` once a day. `last(30)` gives exact values, up to 64 of them. `all()` gives everything, the older days in stretches of 8, 64 and 512 with mean, lowest and highest.
- **Large tables**: `let table = menu.table(panel, ["Name", "People"], 10)` shows 10 rows, and `menu.fill(table, rows)` gives it thousands of `bloodbit.TableRow { number, cells: [.Words("mill"), .Number(4.0)] }`.
  A press on a head sorts, the field above searches, and the wheel or the slider goes through the rows. `menu.chosen(table)` is the `number` of the row that was pressed in this turn, for example to show the house.
- **Shapes of your own**: `let place = menu.drawing(panel, 200.0, 100.0)`, then `menu.draw(place, [bloodbit.Stroke.disc(50.0, 50.0, 20.0, 0xff8800)])`, as often as it changes.

## A menu built by hand

`app.menu.ui` is the tree of controls behind `app.menu`, in the shape of Godot's, for a game that wants its own layout and its own look down to the pixel. Its calls have the names of Godot's
(`ui.new_h_box_container()`, `ui.control_set_custom_minimum_size(node, size)`), and `tools/bit api Engine` lists them. A control is a number; `ui.node_add_child(parent, child, false, 0)` puts it into the tree.

- **Boxes**: `new_style_box_flat` with `style_box_flat_set_bg_color`, `_corner_radius_all`, `_border`, `_border_widths` (a rim on one side), `_shadow` and `_anti_aliasing_size`, or `new_style_box_line` for a separator. A box goes into
  a theme with `theme_set_stylebox(theme, "panel", "PanelContainer", box)`, or to one control with `control_add_theme_stylebox_override`.
- **Boxes that come again**: finish a box with `let box = ui.style_box_share(box)`. Boxes of the same look are one box then, so a panel that is made again and again takes no more memory.
- **Letters**: `new_font_file` with `font_file_set_data(font, bytes)`. `theme_set_font` and `theme_set_font_size` are for all kinds of controls, `theme_set_font_of(theme, "Button", font)` and `theme_set_font_size_of` for one, and
  `control_add_theme_font_override` for one control. `font_file_set_subpixel(font, true)` lets small letters stand on parts of pixels, as in Godot from the start. `font_get_string_width`, `font_get_ascent` and `font_get_height` measure words.
- **Knobs and marks**: `theme_set_icon(theme, "grabber", "HSlider", texture)`. A knob keeps the size of its picture.
- **Layout**: rows, columns, grids, `new_h_flow_container` (goes on below when it is full), `new_center_container`, `new_margin_container`, scrolling boxes and separators. `control_set_flags` tells how a control uses its room,
  `control_set_anchors_and_offsets_preset`, `control_set_anchors` and `control_set_offsets` where one hangs that is in no container.
- **What the player does**: a control tells it with a number that you choose, `base_button_on_pressed(button, 7)`, and `app.menu.signals` has the numbers of this turn. `base_button_on_toggled`, `range_on_value_changed`,
  `slider_on_drag_ended`, `line_edit_on_text_submitted`, `control_on_mouse_entered`, `control_on_mouse_exited`, and `control_on_mouse_pressed` for a panel or a drawing. `control_is_hovered`, `control_is_held` and `control_get_local_mouse_position` ask.
  With `control_set_mouse_filter(label, 1)` a label in a button gives the mouse on to the button. `control_set_mouse_default_cursor_shape(button, 2)` shows a hand.
- **Words and icons**: `label_set_alignment`, `label_set_clip_text` and `label_set_text_overrun_behavior(label, 3)` (points at the end), `button_set_icon_alignment(button, 1, 0)` (the icon above the words),
  `button_set_text_alignment`, `base_button_set_toggle_mode`, `line_edit_set_max_length`, `line_edit_select`, `line_edit_selection` and `line_edit_select_all`.
- **Drawings**: `new_control` shows what `control_draw(node, strokes)` gives it, in points from its corner: `engine.Stroke` has `Disc`, `Box`, `Line`, `Shape`, `Path` (a line through points), `Lines` (many short ones, for a map), `Words`,
  `Picture` and `Frame` (a style box). Give new strokes only when something changed. A drawing feels no mouse until `control_set_mouse_filter(node, 0)`, and `control_set_clip(node, true)` cuts it off at its box.
- **Colour and size of a whole panel**: `canvas_item_set_modulate(node, colour)` multiplies a control and all in it with a colour, `canvas_item_set_self_modulate` the control alone, and `control_set_scale` with `control_set_pivot_offset`
  makes it larger or smaller without a new layout. `canvas_item_set_texture_filter(node, 4)` shows a picture from its smaller copies, for icons that are much smaller than their file.
- **Icons from bytes**: `let image = ui.new_image()`, `ui.image_load_svg_from_buffer(image, bytes, 4.0)` (four times as large as the file says), `ui.image_generate_mipmaps(image)`, then `ui.image_texture_create_from_image(image)`. `image_load_from_buffer` reads PNG, JPEG and WebP,
  and `image_create_from_data(width, height, false, 5, pixels)` takes four bytes for each pixel.
