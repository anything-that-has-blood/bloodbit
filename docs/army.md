# Armies: selection, orders, formations and fog

The optional package `army` is for games with many units: strategy, tactics, a siege with helpers. The player chooses units and sends them, they go in formation and get narrow in a gate, they fight whom they see, and
land that nobody of a side sees lies in the fog. [`examples/rampart`](../examples/rampart/rampart.blood) has 200 against 200, and a wall between them with one gate.

![200 chosen units before a wall with one gate. Their orders lie on the ground, and all that they do not see is dark](pictures/rampart.png)

It builds on [ways](ways.md) (the map of the floor), [ecs](ecs.md) (the units), [orders](orders.md) (orders as data, steps on another thread) and [plans](plans.md) (marks on the ground).

```blood
let map = ways.Map.of(space, room, ways.Person { radius: 0.4, cell: 0.5 })
let ground = army.Ground.new(80, 80, 2.0, height, { x, z => height(x, z) + walls(x, z) })   // squares of 2 m: where one stands, and what hides
let all = army.Army.new(move map, move ground, [army.Kind { name: "sword" }, army.Kind { name: "bow", reach: 24.0, notices: 26.0 }])
all.muster(0, 0, 200, geo.place(0.0, 0.0, 40.0), geo.vec2(0.0, -1.0))                       // side, kind, count, place, and where they look

war: orders.Simulation.new<army.Army, army.Command, army.Shown>(move all, 0.05)             // in the game: 20 steps in a second, on another thread
fn job(box: u64) { let _ = orders.job<army.Army, army.Command, army.Shown>(box) }
```

A game with more rules puts the `Army` into a world of its own and calls `army.step(0.05)`, `army.ask(command)` and `army.give(command)`.

## The player

```blood
me.choice.open(mut app)                                              // in `start`: the actions with their buttons
me.war.see { _, new, part =>                                         // in each turn
    sent = me.choice.turn(app, new, height)                          // an Option<army.Command>
    me.choice.mark(app, mut me.marks, new, height)                   // rings, the frame, and the orders on the ground
}
if sent is .Some(command) { me.war.give(command) }
```

| | Mouse and keys | Gamepad | Fingers |
| --- | --- | --- | --- |
| Point | the mouse | the right stick | |
| One unit | click | A | tap |
| All of its kind on the window | double click | A twice | tap twice |
| Many | drag a frame | hold A, a circle grows | drag a frame |
| All | C | left shoulder | button |
| Send them | right button | B | tap on the ground or on an enemy |
| Where they look at the end | drag with the right button | | |
| Attack, guard or patrol there | R before it | X before it | button |
| Formation | F | Y | button |
| One more order behind the others, or more units | Shift | right shoulder | button |
| Groups | Ctrl and 1 to 9 make one, 1 to 9 take it | cross up makes one, right takes the next | |
| Stop | X | cross down | |

An order on an enemy is an attack, and one on a unit of the own side follows it. The camera is a `bloodbit.Survey` with `pull: .Never, stick: false, right: false`, so that it leaves these buttons free.

## Orders

`army.Command { who, order: army.Order { deed, to, whom, looks }, later, shape }`. Those who get the same order become one band, and stay one until some of them get another order.

| Deed | What they do |
| --- | --- |
| `.Move` | go there, and fight nobody on the way |
| `.Attack` | go there and fight all whom they see on the way, or go for the enemy `whom` |
| `.Guard` | stay there, drive away who comes near, and come back |
| `.Patrol` | go there and back for ever, and attack |
| `.Follow` | stay behind the unit `whom` |
| `.Stop`, `.Form` | forget all orders; take another formation and keep the orders |

A band without an order guards the place where it is. What units did cannot be undone, so `Simulation.undo` does nothing here.

## Formations

- `.Line` is four rows deep, `.Column` is long, `.Wedge` is a point. `army.field.gap` is the space between two places.
- A band has one way, with the free room to the left and to the right at each metre (`ways.Map.free`). Each row takes as many units as fit there, so a formation gets narrow before a gate and wide behind it.
- The first row waits for those who are late, and for those who fight.
- Units push each other softly, and step to the right when somebody comes towards them. Who gets no farther for two seconds pushes less, so that nobody stands in the way for ever.

## Sight and fog

- `Ground` has squares with two heights: `floor`, where one stands, and `top`, which hides what is behind it. Each side counts how many of its units see a square.
- `army.sees(side, place)` is now, `army.knows(side, place)` is ever. Units find only enemies that their side sees, and an arrow needs a free line.
- `army.show(side)` gives only what that side may know: its units, the enemies in sight, and `sight` with 0, 1 or 2 for each square. Give a bot the same thing, and it cannot cheat.
- `army.Fog.new(mut app, ground)` and `fog.show(mut app, shown.sight)` paint these same numbers over all that stands there, soft at the edge. Only the part that changed goes to the card.
- After a wall fell: `army.field.ground.change(floor, top)`, `army.field.map.refresh(space, room)`, then `army.look_again()`.
- A view goes at most 31 squares far. Take larger squares for a farther sight.

## Speed

Milliseconds for one step of the rules, which is 0.05 s of the game, on another thread than the picture. Ryzen 7 5700X, five times 300 steps, while other programs used all of the processor four times over.
`blood build rampart.measure.main --release -o dist/measure && dist/measure` prints it again.

| Units | Best step | Half of the steps are below | 95 of 100 are below |
| --- | --- | --- | --- |
| 400, which meet in the gate and fight | 0.37 to 0.40 | 0.6 to 1.4 | 2.2 to 7.6 |
| 5,000 on 160 x 160 m, nearly all on their way to the gate | 7.7 to 9.7 | 11 to 30 | 29 to 68 |

What one side sees (`army.show`) takes 0.02 ms and 0.15 ms. Nobody measured 5,000 who all fight at once.

## For agents

```sh
tools/bit rampart "orders give band 0 move 0 -20"        # also attack, guard, patrol; `follow unit 12`, `stop`, `form`; behind it `later`, `line`, `column`, `wedge`
tools/bit rampart "orders tell side 0"                   # what they do, how much land they see and know, and all bands
tools/bit rampart "orders tell why 12"                   # why this unit does what it does, or stands still
tools/bit rampart "orders tell band 0" "orders tell unit 12" "orders tell sees 12" "orders tell sight 0 -20"
```
