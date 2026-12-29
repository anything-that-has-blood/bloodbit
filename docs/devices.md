# Wheels, sticks and other devices

For games that are played with more than keys, a mouse and a gamepad.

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
