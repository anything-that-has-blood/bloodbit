# Fights, and ways over walls

The optional package `feats` has blows with their times, zones that they hit, combos, block, parry and dodge, a lock on an enemy with its camera, weapons that shoot, and a walker that climbs, hangs on ledges, jumps over low walls, swims, slides and takes cover. Each part works without the others. [`examples/bailey`](../examples/bailey/bailey.blood) uses all of them: a knight, two warriors, and a yard with walls.

![The knight strikes a warrior in the yard](pictures/bailey.png)

| You want | Take |
| --- | --- |
| blows, combos, shields, dodges | [`Fight`](#a-fight) and a [file of moves](#the-moves) |
| a camera for a fight, the next enemy | [`Sight` and `Fight.best`](#lock-on) |
| guns, bows, bullets that fly | [`Guns`](#weapons-that-shoot) and a file of weapons |
| sounds, sparks and shakes of the hits | [`Feel`](#how-a-hit-feels) |
| hang, pull up, climb a box, jump over a wall | [`Mover`](#over-walls), in the place of a `bump.Walker` |
| climb a whole wall, swim, slide, creep, cover | [more ways of the same `Mover`](#ivy-water-beams-and-cover) |
| whether a bar or a blade meets a body, alone | [`feats.swung`](#nothing-is-missed) |

Damage with rules, such as poison and armour, is in [`rules`](rules.md): read `fight.events` and give the harm to it.

## A fight

```blood
struct Play { space: bump.Space, fight: feats.Fight, .. }

let fight = feats.Fight.of(app.content("moves"))                                  // assets/moves.toml
let hero = fight.add(app.scene, figure, 0)                                        // side 0; the zones come from the limbs
fight.arm(app.scene, hero, "sword", sword, .{ y: 0.15 }, .{ y: 1.1 })             // the blade, on the node of the sword
fight.zone(app.scene, hero, "shield", shield, .{ y: -0.2 }, .{ y: 0.2 }, 0.2, shields: true)

fn parts(mut me: Play, mut app: bloodbit.App, mut call: bloodbit.Call) { call.part(mut me.fight, mut app) }

if app.input.did("strike") { me.fight.ask(mut app.scene, hero, "strike") }        // in `turn`
if app.input.did("dodge") { me.fight.ask(mut app.scene, hero, "dodge", wish) }
me.fight.hold(mut app.scene, hero, "block", app.input.does("block"))
walker.walk(me.space, me.fight.way(hero, wish, app.seconds), app.seconds)
if !me.fight.busy(hero) { app.scene.stride(figure, walker.speed) }
me.fight.turn(mut app, me.space, layers: WALLS)                                   // the last line, when all figures stand
for event in me.fight.events { .. }                                               // what happened in this turn
```

- **`Fight.turn` is the last line**: it measures where the limbs are, and a picture shows them there. A line after it that bends a limb makes both differ.
- **`way`** is the wish of the player, as far as the move leaves it, with the way of the move and the push of a blow. It goes to the walker, so a wall stops a dodge. **`yaw`** is the angle: to the target, and no turn while the blade is sharp.
- **Nobody stands in somebody else.** Two who live come no nearer than `fight.apart`, 0.9 m from middle to middle: `way` takes away what leads into the other one, also from a dodge and from the push of a blow, and leaves the way past him. Two who began in one place part slowly. 0 turns it off. For several opponents let each go round to a side of his own, as `Bailey.think` does, or one stands behind the other.
- **An opponent of the computer calls the same `ask`.** Set `fight.all[foe].target = .Some(hero)`.
- **`events`**: `Swing`, `Cut`, `Block`, `Parry`, `Slip` (a dodge saved it), `Break` (the guard is broken) and `Fall`, with who, whom, the zone, the place, the way of the blade and the harm. A game with rules of its own fills `feats.Event` itself and has more words for it: `Clash` (blade on blade), `Blow` (it cuts nothing), `Sever`, `Bash` (with the shield), `Scrape`, `Thump` (a body on the ground) and `Step`.
- **Life, breath and side** are fields of `fight.all[who]`. `fight.revive(mut scene, who, 100.0)` brings one back.
- **Zones** of a person come from the names of the bones: head (harm times 1.6), body, arms (0.6) and legs (0.7). Something without bones gets one zone round all of it. `fight.zones` can be changed.

## The moves

```toml
[slice]
clip = "Slice"
by = "strike"          # the word of the player; without it the name
hits = [0.3, 0.5]      # the blade is sharp
link = 0.6             # from here on the next one of the row may begin
free = 0.8             # from here on anything may begin
harm = 14.0
shock = 20.0           # how hard it stops the other one, and what a guard loses

[back]
clip = "Slice back"
by = "strike"
after = ["slice"]      # so three presses of one key are three blows
```

All times are seconds of the clip, as `tools/bit sandbox` shows them, also with another `speed`.

| Field | What it does |
| --- | --- |
| `yields = ["dodge"]` | what may break it off before the blade is sharp |
| `safe`, `parries` | windows in which nothing hurts, and in which a blow from the front is turned away |
| `holds`, `guards = 120`, `part`, `walks` | as long as the key is down, stop blows from this angle, move only this limb, and leave so much of the walk |
| `goes`, `over`, `toward`, `near` | how many metres it goes and when, `"Ahead"` to the target or `"Wish"` as the player wants, and how near |
| `push`, `stop` | how fast it throws back, and how long both stand still at a hit |
| `tough` | a blow with no more shock than this does not stop it |
| `cost` | breath. Without breath a move with a cost does not begin |
| `blade` | only this one of more blades |

**The rules ask for some words by themselves**: `hurt`, `guarded`, `parried`, `broken`, `dead`. A move with this name, or with `by` one of them, is the answer. With `least = 50` it is only for a shock of 50 or more. `open = 1.6` makes who does it lose more.

A press that comes too early counts for `fight.early` seconds, 0.3 at first.

**A game with rules of its own** can take the file alone, as [steel](../examples/steel/knight.blood) does: `feats.answering(moves, "light", doing)` is the place of the move that answers to a press, `feats.within(move_.hits, time)` says whether a window is open, `move_.strikes()` whether it has a blade at all, and `feats.moves_faults(moves)` names what is wrong in the file.

## Nothing is missed

Between two turns a blade goes along an arc, and each limb along its own. `Fight` cuts the turn into four parts (`feats.PARTS`), puts the zones where they are at the end of each, and sweeps the blade through them with `space.swing`, so a hit does not depend on how many turns a second has. A blade hits one enemy one time in each move. A wall between them stops it: say its layer in `Fight.turn`.

`feats.swung(space, shape, held, (before, now), from_, to)` is this sweep alone, for one part of the turn: the body, the moment and the place, for a rolling log or a propeller. [steel](../examples/steel/duel.blood) uses it for its swords, with bodies of its own.

## Lock on

```blood
me.fight.keep_target(me.space, hero, app.seconds, layers: WALLS)                  // a dead or hidden one is let go
if app.input.did("lock") { me.fight.all[hero].target = me.fight.best(me.space, hero, me.sight.ahead(), layers: WALLS) }
me.fight.all[hero].target = me.fight.beside(me.space, hero, 1.0)                  // the next one to the right
let wish = me.sight.way(app.input.way()).scale(3.4)                               // the stick, as the camera sees it
me.sight.turn(mut app, me.fight, hero, me.space, look, layers: WALLS)             // after `Fight.turn`
```

With a target the camera goes behind the fighter, a little beside the line, and keeps both in the picture, also when a wall is between the two. Without one the player turns it with `look`.

## Weapons that shoot

```toml
[rifle]
rate = 9.0             # shots in a second
holds = true           # as long as the trigger is down
harm = 6.0
spread = 0.3           # degrees beside the aim: at rest,
widens = 0.45          # for each shot more,
widest = 4.5           # at most,
calms = 9.0            # and how fast that ends in a second
kick = [0.5, 0.25]     # what a shot throws the view up and to the side
magazine = 24
reload = 1.4
```

```blood
let guns = feats.Guns.of(app.content("guns"))                                     // assets/guns.toml
let rifle = guns.give(hero, "rifle", spare: 90)

let sight = app.scene.ray(.{ x: 0.5, y: 0.5 }, app.aspect())                      // after `Fight.turn`
let to = me.guns.target(me.fight, me.space, hero, sight, layers: WALLS)
me.guns.hold(rifle, app.scene.world_position(muzzle), to, walker.speed.length())
me.guns.pull(rifle, app.input.does("shoot"))
me.guns.turn(mut me.fight, mut app.scene, me.space, app.seconds, layers: WALLS)
me.sight.kick = me.guns.kick(rifle)                                               // the recoil turns the view
me.feel.tell_shots(mut app, me.fight, me.guns, hero)
```

- **A bullet meets the same zones as a blade**, so shields, dodges, `hurt` and `fight.events` count for it too. `event.move_` is the name of the weapon.
- **`speed`** is for a bullet that needs time, `drop` for one that falls. Without `speed` it is there at once. Between two turns it misses nothing, and a target that moves is measured on its way.
- **Shots leave at their own time inside of a turn**, so a weapon is as fast at 30 turns a second as at 144.
- **More words**: `count = 8` bullets in a shot, `fades = [3, 14]` and `least = 0.2` for less harm far away, `thick` for a ball of fire, `walks` for more spread on the way, `single` to fill it shot by shot, `far`.
- **What one sees is of the game**: `guns.bullets` fly, `guns.landings` came to their end in this turn, `guns.spread(rifle)` opens a cross. [crossbow.blood](../examples/bailey/crossbow.blood) draws bolts and lines.
- `guns.take(rifle, "bow")` puts another weapon into the same hands, and `guns.fill(rifle)` fills it before it is empty.

## How a hit feels

`feats.Feel.new(mut app)` in `start` and `me.feel.tell(mut app, me.fight, hero)` after `Fight.turn`: air that a blade cuts, a dull hit, iron on iron, sparks, dust, a shake of the camera and of the gamepad. The sounds (`feel.noises`) are made from numbers and need no file: put your own into its fields. The short stop at a hit is `stop` of the move.

`Fight` also bends the limb that was hit, the arm behind a shield, and the arm that struck, without a line in the game: `scene.jolt` and `scene.give_way` over the clip. A figure without limbs stays as it is. A game with rules of its own calls `feats.give(mut scene, event, own, foe)` for each event, with the names of the limbs in `feats.Limbs`, and `scene.give_way(figure)` in each turn.

## Over walls

```blood
let mover = feats.Mover { walker: bump.Walker { height: 1.8, radius: 0.3, layers: STONE } }
mover.fit(app.scene, figure)                                                      // in `start`: how long the arms are
me.mover.turn(me.space, .{ go: wish, jump: app.input.did("jump"), drop: app.input.did("drop") }, app.seconds)
me.mover.show(mut app.scene, figure, me.space, app.seconds)                       // place, clips, hands and feet
```

**No level needs a mark.** At each jump, and in the air, it looks for edges in the bodies of the space before it:

| The edge is | It |
| --- | --- |
| lower than `walker.step` | walks up |
| up to the shoulders, and there is room on it | goes onto it |
| a little higher, so low that the feet of who hangs there would be in the ground | goes onto it too |
| up to the shoulders and thin, and it runs | jumps over it, without losing its speed |
| as high as the hands come with a jump | hangs on it |

Who hangs goes along with left and right, up with jump or a long push ahead, down with `drop`, and away from the wall with jump and back. A ledge on a lift takes it along. The hands lie on the edge and the feet stand at the wall. `Mover` plays the clips "Hang", "Rise" and "Vault", or those in `mover.clips`. A figure without such clips gets them from [poses](poses.md): [climb.poses](../examples/bailey/make/climb.poses).

`mover.stance` says what it does now. `leap` is how high it jumps, `reach` how near a wall must be, `shuffle` how fast it goes along.

## Ivy, water, beams and cover

```blood
let mover = feats.Mover { climbs: IVY, .. }                                       // a layer of the space
me.mover.water = if in_lake { .Some(lake_high) } else { .None }                   // in each turn
me.mover.turn(me.space, .{ go: wish, jump, drop, low: app.input.does("low"), cover: app.input.did("cover"), aim: app.input.does("shoot") }, app.seconds)
```

| It | How |
| --- | --- |
| climbs a whole wall | jump at a body in the layer `climbs`: up and down with ahead and back, round corners, onto the top by itself. Round a corner it goes on to the same side as long as the player holds the direction. The body needs the layer of the walls too: `STONE \| IVY` |
| swims | when the water reaches its chest. `jump` goes up and `drop` down, `mover.under` counts the seconds with the head under water, and jump at a bank climbs out |
| slides, creeps | `low` out of a run, and `low` while it stands. It is `mover.low` times as high, and stays low while something is over it: `mover.squeezed` |
| takes cover | one press of `cover` near a wall. It goes along the wall and stops at the end. `aim` looks round that end, or over a low wall. `mover.looks_out()` is true when it can shoot, and `mover.muzzle(at)` lifts the weapon over the wall. The same press or a way from the wall ends it |

`mover.lean()` is how far it is out of the cover, for a camera of your own. The clips are "Swim", "Float", "Slide", "Creep", "Crouch" and "Cover", from the same [poses](../examples/bailey/make/climb.poses). In the yard one button does it all: near a warrior Shift dodges, else it brings the knight down or into cover.

## What an agent can ask

    tools/bit bailey "fight list"                      # life, breath, move and target of each
    tools/bit bailey press J wait 1 "fight why 0"      # what became of the last blow: how near the blade came, or what stopped it
    tools/bit bailey "fight zones 1"                   # the zones and blades in numbers
    tools/bit bailey "fight draw" press J wait 0.4 look   # zones, blades and the way of the blade as lines
    tools/bit bailey press Space "mover why"           # the edges before the hero, and why one does not count
    tools/bit bailey hold F 0.5 wait 1 "guns why 0"    # what became of the last bullet: how near it came, what it hit, how far beside the aim it left
    tools/bit bailey check parts                       # moves that can never begin, clips that are not there

`tools/bit bailey.cases open` shows each moment alone, with knobs, for a person who judges it.
