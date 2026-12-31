# Film scenes as text

The optional package `cutscene` plays a scene from a short text: who goes where, says what, and is seen by which camera. The example [farewell](../examples/farewell/farewell.cutscene) uses it.

![Ada comes to the gate to say goodbye to Ben](pictures/farewell.png)

```
== farewell
camera both Ada, Ben in 1
and Ada walks to Ben
and Ben turns to Ada
Ben: The last light. I must go before they close the gate. #late
camera over Ben to Ada
Ada: Then take my lantern. #lantern
  send lantern
set gate = 1 in 1.6
and Ben turns to gate
Ben walks to gate, wood
  wait 1.5
  Ada: You had better come back! #better
hide Ben
```

- **Nobody writes times.** A walk lasts as long as the way needs, and a line as long as its voice, or as somebody needs to read it. A scene that somebody changes stays in step.
- **It begins where all stand** in the game, and the game goes on from where they stand at its end.
- **Played or skipped, it leaves the same world**: places, turns, lights, values, what is hidden, and all that was sent. Each of them follows from the time alone, and a skip is the last moment of the scene.

## In a game

```blood
// start: reads assets/meeting.cutscene, or a path with an ending
let film = cutscene.open(mut app, "meeting")
film.person("Ada", ada)
film.person("Ben", ben, high: 1.75)
film.place("gate", geo.place(0.0, 0.0, -6.0))
film.path("wall", [first, second, third])       // for a camera that rides along it
film.lamp("lantern", lantern, light)            // the light that the lamp was made with

// parts
call.part(mut me.film, mut app)

// turn
if near && app.input.did("talk") { me.film.begin(mut app, "meeting") }
if me.film.ended() { me.walker.at = app.scene.position(me.ada) }
if !me.film.busy() { me.walk(mut app) }
```

- `busy()` is true while a scene plays. Then the game leaves its people, its camera and its keys alone. It can hide its hints: `app.hints(!me.film.busy())`.
- `ended()` is true for one turn, after the end and after a skip. A walker of the game takes the new place there.
- `number("gate")` is the value of `set gate = 1`, also between and after scenes. `send lantern` is `app.heard("lantern")`, once, also after a skip.
- `now()` is the name of the scene. `skip()` ends it in the next turn. `begin` while a scene plays ends that one first.
- `person` takes `walk` and `run` in metres a second, `gait` for the names of clips as in `scene.stride`, and `high`, the height for the cameras. Without `high` the figure is measured with all that it holds up.
- **Skip**: the first key, click or finger shows a button for three seconds, and the next press on it skips, so nobody loses a scene by a key. Escape stays the pause menu, and a pause stops the scene, its voices and its sounds.
- The camera of the game comes back in `film.back` seconds, or at once after a skip. A scene without a line `camera` leaves it alone.
- `film.lift = 104.0` puts the words higher than 24 points from the lower edge, when something of the game stands there, such as the bar of the sandbox.

## Times

One line comes after the other: it begins when the line above it has ended.

- `and` before a line: it begins together with the line above it. The next line waits for both.
- **What stands further in** happens meanwhile, one after another, and begins with the line above it. The next line waits for all of that too.
- `wait 1.5` is a rest. `camera`, `send`, `show`, `sound` and `music` take no time, and neither does what has no `in SECONDS`.

## People

| Line | What it does |
| --- | --- |
| `Ada walks to well`, `Ada runs to gate, wood` | goes there, by all these places. Straight, or [round walls](#ways-round-walls). To a person: stops before them |
| `Ada walks to well in 4` | arrives in 4 seconds, faster or slower than she walks. She never goes faster than she runs: when that is too slow, it is told before the scene |
| `Ada stands at well` | is there at once |
| `Ada turns to Ben` | turns, to a person or a place |
| `Ada looks at Ben`, `Ada looks ahead` | only the head. Without it all look at who speaks |
| `Ada plays Wave` | a clip once, for as long as it is |
| `Ada keeps Sit_Idle`, `Ada rests` | a clip again and again, until they walk, play another one or rest. A clip that is kept stays after the scene |
| `hide Ada`, `show Ada` | |
| `Ada (glad): words #id voice` | says it, in the form of a [story](story.md). `: words` alone is a voice without a person |

A line with an `#id` has the name `SCENE.ID` for [other languages](people.md), and the name of a person can stand there as `people.Ada`. With `voice` it is `voices/SCENE.ID.ogg` beside the file.

## Ways round walls

```blood
// start, after the space has its walls, its tables and its shut doors
let gate = ways.Link { name: "gate", from_: before_it, to: behind_it, price: 1.6 }
film.ways(ways.Map.of(me.space, area), [gate])            // an area with all rooms of the scene
```

With this map of the package [`ways`](ways.md) all people of the text find their own way: `Ada walks to window` goes round the table and through the door. Without it they walk straight, as before.

- **Doors**: a link has the name of a value. `set gate = 1 in 2` opens the link `gate`, also from a line further down that begins meanwhile. Whoever comes earlier waits before it until it stands still.
- **Two people do not go through each other.** One goes round the other, walks a little faster or slower, waits, or ends beside a place that is taken. The middles of two people stay `film.apart` metres from each other, 0.7 at first: more for figures with wide heads. People of the scene who only stand there count too.
- **All of it is found when the scene begins**, before its first picture, so a skip and a saved game in its middle leave the same world. Two people take less than a millisecond, four who all cross each other 5, at worst 25 (Intel Xeon at 2.3 GHz).
- **What cannot be is told before the scene** in `app.faults`, with its line: no way leads there, and which `set` would open the door; somebody cannot arrive in time; two people find no way round each other. Then they go straight. A place without a floor is told at the start of the game already.
- `tools/bit farewell "cutscene walks farewell"` tells it for each walk without playing: metres, seconds, corners, doors, and how long somebody waits.
- `film.ways` again takes another map, for another level or after the walls changed. The film does not see what moves by itself, such as a cart or a guard of the game.

## Cameras

They know people, not numbers. Each follows its people, fits a wide and a narrow window, and stays on one side of them, so that nobody seems to change places.

| Line | What it shows |
| --- | --- |
| `camera close on Ada` | her face, from beside the one she talks to |
| `camera on Ada` | all of her |
| `camera over Ben to Ada` | Ada over the shoulder of Ben |
| `camera both Ada, Ben` | all of these, also more than two |
| `camera from tower to Ada` | from a place, and it turns with her |
| `camera along wall to Ada in 6` | rides along a path. Without `to` it looks where it goes |

`in 2` at the end of the others makes a soft way from the camera before instead of a cut. `, other side` stands on the other side of the two.

## Everything else

| Line | What it does |
| --- | --- |
| `light lantern 0.2 in 1` | how strong a light is |
| `set gate = 1 in 2` | a value of the game goes there |
| `sound bell from Ada` | `bell.ogg` beside the file, from a person or from everywhere |
| `music evening`, `music off in 3` | other music, `evening.ogg` beside the file |
| `send lantern` | tells the game |
| `black in 1`, `clear in 1` | the picture goes and comes back. After the scene it comes back by itself |

A line with `#` and a space is a remark.

## Talks of a story

A talk that stands in a [story](story.md) already, with its facts and quests, is one line here:

```
== meeting
camera talk
talk gate
Ben walks to wood
```

```blood
film.with_story(mut app, me.talk.story)                             // start: its voices and its words
me.film.begin_with(mut app, "meeting", mut me.talk.story)          // instead of begin
```

- `talk gate` says the lines of the scene `gate` that the story would say now. The story goes on at once, so its facts and what it sends count from the start of the film scene, also when it is skipped.
- A choice of the player cannot be in it: `app.faults` names the line, and the story stays at its choice. End the film scene there, and let the story ask.
- **`camera talk`** goes to who speaks: twice over the shoulder of the other one, then twice from near, until the next line `camera`. It also works without a story.

## Faces

A model with [shapes for its face](assets.md) uses them by itself:

- **Mood**: `Ada (sad): Oh.` sets the shape with this name, `Sad`, as long as the line lasts. A model without it stays calm.
- **Lips**: the mouth follows the [sound of the voice](sound.md#lips): open, wide, round, closed and quiet. A line without a voice goes by its letters. It looks for shapes such as `jawOpen`, `mouthOpen` or `viseme_aa`; `film.person("Ada", ada, mouth: "Open")` names another one that opens.
- **Lips by hand**: `tools/bit lips voices/gate.halt.ogg` writes a text beside the voice. Change it, and write `lips` behind `voice` in the line: `#halt voice lips`. Then the game reads the text and does not listen.
- **Eyes** blink when a shape has `blink` in its name.
- `film.lips("Ada")` has `open`, `wide`, `round` and `loud` from 0 to 1, for a figure that the game moves itself. `film.mouth("Ada")` is only how far it is open.

## For agents

```sh
tools/bit farewell again wait 0.5 "cutscene play farewell"      # its cuts with their times and words, and the next line
tools/bit farewell moments 2.9 6.8 11.6 15.3 20.6               # one sheet with a picture of each cut
tools/bit farewell "cutscene check"                             # what is wrong in them
```

- `check` names the line in the text and the second: somebody is hidden or outside of the picture, a wall or another person stands before a face, somebody walks through a wall, and words that nobody can read in their time or that need more than three lines. It knows what has played until then, so play the whole scene.
- In a test: `film.watches = true`, play the scene to its end, and `assert film.told == []`, as in [the tests of farewell](../examples/farewell/farewell_tests.blood).
- Mistakes in the text stand in `app.faults` at the start, with the line and the name that was meant: also people, places and lights that the game has not named.
- `"cutscene where"` says which scene plays and how far it is, `"cutscene scenes"` which there are, and `"cutscene cuts"` gives the list again.
- `tools/bit farewell.cases open` shows a person each camera, the light, the faces, the lips and the ways alone.
- A figure without clips glides, so a scene can be made with boxes first.
- Without [`film.ways`](#ways-round-walls) people walk straight from place to place and do not see walls.
- A file that a level opens in `enter` is there some frames later. `begin` waits for it, `begin_with` does not. A scene with `black` in it belongs into `start`, because its shader must be there from the start.
