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

## Lips

What a mouth does with a voice, from its sound and in any language: how far it is `open` (ah), `wide` (ee, s) and `round` (oo), and how `loud` it is, each from 0 to 1. `lips.mouth()` says the same as one word: `.Quiet`, `.Closed`, `.Open`, `.Wide` or `.Round`.

```blood
let track = app.lips("assets/hello.ogg") ?? sound.LipTrack {} // in start: listens to the whole file once
app.scene.speak(ada, track.at(app.sounds.at(voice) ?? -1.0)) // in each turn, with the voice that app.play gave
app.scene.speak(ada, app.microphone_lips())                  // what a player says now, after app.microphone(true)
```

- `scene.speak` moves the shapes that the model has, with the names of ARKit (`jawOpen`), Oculus (`viseme_aa`), VRM (`aa`) or VRoid. It answers false when there are none: then move a mouth of your own by the numbers, as [the case `lips`](../examples/farewell/cases.blood) does.
- [Film scenes](cutscene.md#faces) do all this by themselves.
- `tools/bit farewell.cases open`, case `lips`, shows it, also with your own voice.
- **To change it by hand**: `tools/bit lips assets/hello.ogg` writes `assets/hello.lips`, lines such as `0.42 open 60 wide 20 loud 80` or `0.55 closed loud 40`. Give `app.lips` this file instead, and the game does not listen at all.
- Without the text, listening takes less than 2 ms for each second of a voice (Intel Xeon at 2.3 GHz), once.
- It works with numbers only, without a model or a service, and the same file gives the same mouth on each system. The microphone is not on the tape, so use its mouth to show it and not for rules.

How it works: 100 times a second it takes the pitch away and keeps the tones that the throat lets through. The lowest of them rises when the jaw opens. The balance of the tones round 1,000 and 2,000 Hz tells wide from round. A sound with only low tones is a closed mouth, a hiss is a nearly closed one.

How well: four people read 240 sentences (CMU ARCTIC, English), and for each moment it is known which sound they say. The likeness of the mouth to these sounds, where 1 is the same and 0 is chance:

| | open | wide | round | by letters, open |
| --- | --- | --- | --- | --- |
| from the file | 0.74 to 0.78 | 0.56 to 0.67 | 0.39 to 0.50 | 0.04 to 0.12 |
| while somebody speaks | 0.66 to 0.78 | 0.55 to 0.72 | 0.39 to 0.51 | |

Limits:

- `m`, `b` and `p` nearly close the mouth, but only 31 to 64 % of these moments are called closed. The others are mostly called round, though the jaw is nearly shut then (`open` 0.10 to 0.15, in a pause 0.01 to 0.08). Nobody tried yet whether the short dip of loudness, the low murmur of an `m` or the silence before the burst of a `b` or `p` tells them apart. `n` closes it like `m`, though the lips of a person stay open, and `l` looks round.
- The English `oo` of many people is said with the tongue in front, and then it looks partly wide.
- One voice for each file. Music or noise behind it spoils the mouth. Nobody tried a whisper, a song or a child.
- The microphone is some 40 ms late, and it needs the first moments of a voice to learn how loud and how high it is.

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
