# Wheels, sticks, pens and other devices

For games that are played with more than keys, a mouse and the sticks of a gamepad.

## Wheels, pedals, flight sticks and throttles

![A kart from the seat: a steering wheel, pedals and a bend with kerbs](pictures/kart.png)

A game names levers and not axes, as `app.action` names actions and not keys. [`examples/kart`](../examples/kart/kart.blood) is a kart with a wheel that pushes back.

```blood
app.lever("steer", "Steer")                                    // in `start`
app.lever("gas", "Gas")

let steer = app.input.lever("steer")                           // in `turn`: -1 to 1, to the right
let gas = app.input.lever("gas")                               // 0 to 1
app.grip("steer", push: -load, spring: 0.2, damper: 0.1)       // what the hands feel
```

| Names | From, to | Keys | Gamepad and fingers |
| --- | --- | --- | --- |
| `steer`, `roll` | -1 left, 1 right | A, D, arrows | left stick, also the tilt of a phone after `app.tilts()` |
| `pitch` | -1 away, 1 to the player | W, S, arrows | left stick |
| `yaw` | -1 left, 1 right | Q, E | right stick |
| `gas`, `brake` | 0 to 1 | W, S, arrows | triggers |
| `clutch`, `handbrake` | 0 to 1 | Shift, space | the next free button |
| `throttle` | 0 to 1, stays where it is | Shift, Control | both triggers |

- Another name says it itself: `app.lever("flaps", "Flaps", less: [.F], more: [.R], rest: .Some(.Stays))`. `rest` tells where the lever goes when nobody touches it: `.Middle`, `.End` or `.Stays`.
- `app.put_lever("throttle", 0.6)` puts a lever that stays, for example when a flight begins in the air.
- The strongest of all things that pull a lever counts. So a wheel, pedals from another maker and a handbrake work together, and the keys still do.
- A pedal may rest at either end of its axis or in the middle: the place where it stood at the start is nothing. Nothing jumps when somebody plugs a thing in or pulls it out.
- The first guess is the usual order of the axes. It is wrong for some things, so give the player the settings: `app.pause_menu()` or `app.settings(panel)`.

### What the player sets

While such a thing is plugged in, the settings have a page "Wheel and stick". There the player moves or presses what each lever and each action shall be. For each lever there are a dead zone, how gentle it is at first, the part of the way that is already
the whole lever (0.3 of a wheel with 900 degrees are 270 degrees) and the direction, and for each thing how strong its force is. All of it stays for each thing, also when it was away. `bloodbit.GearWords` has the words for another language.

### Force

`app.grip` is for one turn, so say it in each one. It ends by itself in a pause, when another window gets the keys, and at most half a second after a game that hangs or crashes.

- `push` goes from -1 to 1 to the side to which the lever counts, `spring` pulls to the middle, and `damper` makes it heavy.
- What feels right in a car: a pull to the middle that grows with the load of the front tyres and gets **less** when they begin to slide, a shake on a kerb, a damper on grass. `Kart.feel` in the example has it in ten lines.
- Without motors nothing happens, and the game does not have to ask. Only the first two axes of a thing can push.

### Test it without a wheel

- `tools/bit kart lever gas 1 for 2 lever steer 0.4 for 1 look`: an agent pulls a lever. All of it is on the tape.
- `trial.pull("steer", -0.5, 1.0)` in a test, and `trial.app.pulled("steer", x)` gives the events for one turn. `app.grip_of("steer")` is the force that the game asked for.
- `tools/bit browser kart gear Racing_Wheel axis 1 1 for 2 look`: the same in the page.

### Limits

- **No person has tried a true wheel or stick yet**, and nobody has felt the force. The tests use the virtual devices of SDL, which have axes and buttons but no motors.
- Browsers tell axes and buttons but give no force. They do not tell the kind of a thing, so its name decides, and they tell nothing before the first button or movement. Phones keep the gamepad and the fingers.
- Most wheels have a switch for PC mode. Some need the driver of their maker, on Linux for example `hid-logitech-hidpp`.
- All of these things belong to the first player, also when there are two wheels.

## The gyroscope, the touchpad and the light of a gamepad

```blood
app.tilts()                                                    // in `start`: gamepads and phones tell how they turn
app.pad_light(0xff3030)                                        // a colour, for example of the health or of the player

me.turn -= app.input.swung.x                                   // the seat 0 or the phone, in radians to the right
me.lift += app.input.swung.y                                   // and up
if app.input.pad_finger() is .Some(at) { }                     // 0 to 1 to the right and down; `pad_finger(1)` is the second one
let moved = app.input.pad_rubbed()                             // how far the first finger moved in this frame
```

- `bloodbit.Walk` aims with it after `app.tilts()`, without another line: [`breach`](../examples/breach/breach.blood). The stick turns far, and the hands do the fine part.
- Give the player a switch, because a phone looks round with each movement of the hand: `app.option("aims", "Turn the phone to look", false)` keeps it, and `app.tilts(on)` does it, as in the bag of [`tarn`](../examples/tarn/tarn.blood). While it is off, no turn reaches the game.
- One turn of the gamepad is one turn of the eyes, and a hand that only trembles moves nothing. A game with a rifle can count it less: `swung.scale(0.5)` for your own camera.
- `input.spun(seat)`, `pad_finger(0, seat)`, `pad_rubbed(seat)` and `pad_light(colour, seat)` are for the other players.
- DualShock 4, DualSense, the Pro Controller of the Switch and the Steam Deck have a gyroscope. The pads for Xbox have none, so the stick stays the other way.
- Browsers tell nothing of the three. An agent: `tools/bit breach spin 0.5 0.1 for 1 look`; a test: `trial.spin(0.5, 0.1, 1.0)`.

## A pen that knows how hard it presses

![Ink on paper: a bamboo, a circle that gets thinner, hills and a red seal](pictures/brush.png)

```blood
for tip in app.input.pen_strokes() {                           // all places since the last frame, the oldest first
    me.line_to(tip.at, 1.0 + 8.0 * tip.pressure, tip.erases)
}
if app.input.pen() is .None { }                                // no pen is near: take the mouse
```

- `PenTip` has the place in points of the window as `input.mouse`, the pressure from 0 to 1, how far the pen leans (`lean`, in radians to the right and down), and whether the player turned it round (`erases`) or presses its button (`presses`).
- A pen tells more places than there are frames. Draw all of `pen_strokes()`, and a quick line stays round.
- The menus and `input.mouse` know the pen as a mouse, so nothing else changes.
- Pages have it too. [`brush`](../examples/brush/brush.blood) draws with a pen, the mouse and the touchpad of a gamepad.
- An agent: `tools/bit brush pen 300 200 700 400 hard 0.9 for 1 look`, and in a page `tools/bit browser brush drag 300 200 700 400 hard 0.9 look`.

No person has tried a true gyroscope, touchpad or pen yet: the tests use the virtual ones of SDL and of Chrome.

## A microphone, after the player agreed

![A paper bird flies to a ring over the bars of a voice](pictures/hum.png)

```blood
app.microphone(true, about: "Hum or sing to fly.")             // in `start`: asks the player once

if app.input.loudness > 0.4 { }                                // 0 is silence, speech is about 0.5, and 1 is as loud as it gets
if !app.hears() { }                                            // no: leave another way to play
let sound = app.microphone_sound()                             // the numbers since the last turn, 44,100 a second, from -1 to 1
```

- **The player agrees first.** The engine asks in the window, the game stands still until the answer, and the answer stays. `app.ask_microphone()` asks again, for a button in the menu of the game. `app.microphone(false)` closes it. A browser asks once more by itself.
- **No tape has what the microphone hears.** The tape has only `input.loudness`, when it changes. So take `loudness` for the rules of the game, and `microphone_sound()` only to show it or to send it. While a tape or an agent plays, it is empty, and the true microphone stays closed.
- Say in `about` when the sound leaves the computer. `bloodbit.MicrophoneWords` has the words for another language.
- A room is never silent: count from about 0.35 on, as [`hum`](../examples/hum/hum.blood) does, or measure the room in the first second.
- `bloodbit.loudness_of(sound)` gives the loudness of any numbers.
- An agent: `tools/bit hum loud 0.7 for 1 look`; a test: `trial.sing(0.7, 1.0)`. Both say yes to the question. `tools/bit browser` gives the page a false microphone that beeps.
- Phones have no microphone for games yet: the packed apps ask for no permission, so `loudness` stays 0 there. Nobody tried a packed app on macOS with a microphone.
