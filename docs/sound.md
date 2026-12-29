# Sound

How to play sounds. Where they come from is on the page [Get and make sounds](foley.md).

Files (Ogg Vorbis, WAV) or numbers, heard from a node of the scene or everywhere. The example with all of this page is [`hark`](../examples/hark/hark.blood); it makes its sounds from numbers.

```blood
let hit = app.sound("assets/hit.ogg")                       // in start
app.play(hit, from: ball, volume: 0.8)                      // in turn
```

Labels of `Playback`: `volume`, `pitch`, `repeat`, `from` (a node; the sound follows it), `near` (so far away it is as loud as the file), `reach` (farther nobody hears it), `group`, `fast`, `begin` (so many seconds into the sound), `waits` (silent while the pause menu is open, as the sound of a node is).

A file with more than 512 KB, such as music, stays on the disk: the engine reads parts of about 4 seconds while it plays, so an hour of music needs some hundred KB of memory. A game sees no difference.
`app.sounds.playing(voice)` follows the clock of the game and not the loudspeaker, so a tape ends the same on each computer, also when a part came late. A late part makes a short pause, and then the sound is where it would be without it.
## From anywhere in the game

`app.play(app.sound_at("assets/click.ogg"), group: app.sounds.group_of("effects"))` needs nothing that `start` kept: the file is read once, and the first call makes the group.
`app.sounds.set_volume(app.sounds.group_of("effects"), 0.8)` is for the settings, `app.sounds.count_in(group)` for no more than some voices at once, and `app.sounds.since(sound)` for a coin that must not ring again at once.

## Music that follows the game

```blood
app.music([calm, drums], tempo: 96.0)                       // in each turn; the same music again changes nothing
app.layer(1, if danger { 1.0 } else { 0.0 })                // from the next bar on
```

- The layers are files of the same length. They begin in the same moment and go round for ever. Only the first is heard at the start. There are at most 8.
- Other music takes over on the next bar, exact to one moment of the sound. `when: .Beat` or `.Now` in the `Score` changes that, `app.music([])` ends it.
- `app.beat()` counts the beats, for lights and jumps. It follows the clock of the game, so a hop can be some thousandths of a second beside the loudspeaker.

## Many a little different

`let steps = bloodbit.variants([one, two, three])` in `start`, then `me.steps.play(mut app, volume: 0.5)`. It never takes the same one twice in a row, and changes pitch and volume a little.
`app.sounds.steps(.Grass)`, `.Stone` or `.Wood` gives five steps in this form, [from numbers](foley.md#sounds-from-numbers).
Its dice are its own, so sounds change nothing in the game and tapes stay the same.

## What lies between

- **Walls**: `app.muffle(me.space, WALLS)` in each turn. Things behind bodies of these layers of a `bump.Space` are dull and quieter. Five lines tell how much is hidden, so a sound comes round a corner softly.
- **Places**: `app.sounds.zone(at: .., size: .., echo: 0.7)` echoes for somebody inside, and `sound: .Some(wind), volume: 0.6` is heard only there. `soft` is how many metres before the box it begins.
  `app.sounds.no_zones()` takes all away.
- **Speech**: `app.sounds.hush(music, speech, 0.3)` makes the group `music` quiet while something in the group `speech` plays. Groups come from `app.sounds.group(1.0)`.
- **Speed**: `fast: true` lets a car sound higher when it comes and lower when it goes (Doppler).

## Is it right?

`tools/bit GAME hear` says what sounds, how loud, from which side and behind how much of a wall:

```
sound 8: -18 dB, left, behind a wall 84 %, again and again
sound 10: -28 dB, left, behind a wall 84 %, pitch 1.02, again and again
music: beat 5.5, layers 100 % 0 %
group 1: 25 % while somebody speaks
```

`tools/bit GAME hear all` listens from the start to this moment: what clips, what covers what, which sound begins too late, which change and which action has none, with a picture of the loudness ([judge.md](judge.md#ears-what-a-player-heard)).

In a test `trial.app.hearing()` gives the same lines, and `app.sounds.behind(voice)` is a number.
