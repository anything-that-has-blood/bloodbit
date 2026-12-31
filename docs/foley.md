# Get and make sounds

Four ways to the sounds and songs of a game. How to play them is on the page [Sound](sound.md), and [who decides](art.md#agents-ask-first) is the developer.

## Find them

```sh
tools/bit search wooden door creak --kind sound --licence cc0
tools/bit add freesound:NUMBER                      # needs a free key, see the page about assets
tools/bit add ~/Downloads/impacts.zip --only wood   # a pack that you have
```

[Freesound](https://freesound.org) has almost every noise there is, and [Kenney](https://kenney.nl/assets?q=audio) has tidy packs for menus and impacts. `add` turns everything into Ogg Vorbis and notes the author. [More places](assets.md#where-assets-come-from).

## Make them from words

`sh tools/models/models.sh get sounds` brings the models once. They run on your computer. Then a list says what you want:

```
sound | door  | 2  |     | a heavy wooden door creaks open slowly, close, dry, no music
sound | hit   | 1  |     | one short dry punch on cloth, close, no echo
song  | march | 60 | 110 | proud small orchestra, snare drum, brass melody, instrumental, no vocals
```

```sh
sh tools/models/models.sh make sounds.txt made      # three takes of each sound, one of each song
```

The numbers are the seconds, and the beats in a minute for a song. Then cut them for the game with a second list and `tools/bit sprites list.txt made`:

```
sound door door-2 0.8
sound hit hit-1 0.95
song march march-1 0.7
```

It cuts the silence away, makes them equally loud, and looks for the place where a song can go round for ever. [ruckus](../examples/ruckus/words.txt) has a full list that works.

**Words that work**

- Say **how often and how long**: "one short dry hit". Otherwise you get a whole row of them.
- Say **how near and in which room**: "close, dry, no echo". The game adds its own [echo and walls](sound.md#what-lies-between).
- Name the **thing and the material**, not the idea: "a sword glides along a metal shield" is better than "epic block".
- **Listen to all three takes.** One is often clearly better. For a sound that comes often, keep all three and let [`variants`](sound.md#many-a-little-different) mix them.
- Voices of creatures work well ("a small goblin grunts once, angry"). Real words do not.

### Songs

Name the instruments, the mood and the speed, and say "instrumental". Ask for about a minute: that leaves room to find a good loop. [Music in layers](sound.md#music-that-follows-the-game) needs parts of one and the same song, so take that from a musician or a pack: two generated songs do not fit on each other.

## Sounds from numbers

Steps on grass, stone and wood are ready, five of each, without a file, a key or a licence:

```blood
let steps = app.sounds.steps(.Stone)                 // in `start`; also .Grass and .Wood
if app.scene.stepped(hero) { me.steps.play(mut app, from: hero) }
```

`tools/bit adventure.cases#steps open` plays them one ground after the other.

For a beep or a click no file is needed, and it is the right start for every new game:

```blood
let jump = pixel.blip(220.0, 640.0, 0.12)            // from low to high in a tenth of a second
app.play(app.sounds.make(jump), volume: 0.6)
```

[hark](../examples/hark/hark.blood) and [the recipe adventure](../recipes/adventure/sounds.blood) build wind, bells and small tunes this way.

## Songs and effects from code

The package `audio` of Blood is a studio without samples: drums, basses, plucked notes, impacts, risers and a master with a set loudness. It writes a file, and the game plays that file like any other.
Use it for a song with a steady beat, a film or a sting. The same program gives the same sound each time, and nobody else has a right to it.

Give it a folder of its own beside the game, so that the game does not carry the package. `workspace.blood` is `Workspace { members: ["tune"], toolchain: "0.0.27" }`, and `tune/package.blood`:

```blood
Package {
    name: "tune"
    entry: "tune.main"
    caps: [.Fs, .Stdio]
    deps: [Dep { name: "audio", source: .Blood, caps: [.Fs] }, Dep { name: "audio.sfx", source: .Blood, caps: [.Fs] }]
}
```

`tune/tune.blood` is a whole song of eight seconds:

```blood
namespace tune

fn ns(seconds: f64) -> u64 { (seconds * 1000000000.0).to_u64() }

fn music() -> audio.Buffer {
    let score = audio.Score.new(audio.Groove.straight(120.0), audio.Key.d_minor(), ns(8.0))
    score.drums(audio.Rack.braun_kit(), .Kick, 1, 4, "x...x...x...x...", "9...8...9...8...")
    score.drums(audio.Rack.braun_kit(), .ClosedHat, 1, 4, "..x...x...x...x.", "..5...5...5...5.")
    score.reese(audio.Rack.warm_analog_sub(), 1, 4, "1.11..1.1.11..2.", "8.67..8.8.67..8.", 2, 12.0, audio.ReeseTone {})
    score.pluck(audio.Rack.glass_fm_pluck(), 3, 4, "1..5..8..5..2..6", "6..4..5..4..6..4", 4)
    score.bounce_raw(audio.KitBank.empty())
}

pub fn main() -> u8 needs { std.sys.Fs, std.sys.Stdio } {
    let track = audio.sfx.Track.new(ns(8.0), audio.SR)
    track.mix_buffer(music(), 0, 0.0)
    track.add_cinema_impact(4.0, 1.0, -8.0)
    track.strike(ns(6.0), .Wood, 210.0, 90.0, 0.7, 0.0, 0.4)
    let done = track.master_clean(-14.0, -1.0)
    let report = audio.analyze_qa(done, -14.0, 1.0, -0.9)
    std.sys.Stdio.eprintln("$report")
    let bytes = try { audio.encode_wav_i24(done)? } catch { _ => return 1 }
    try { std.sys.Fs.write("tune.wav", bytes)? } catch { _ => return 1 }
    0
}
```

```sh
blood pkg lock && blood build tune.main --release -o tune.bin && ./tune.bin    # about a second for a short song
tools/bit add tune.wav                                                         # in the game: as Ogg Vorbis
```

- A step in a pattern is a sixteenth, so 16 of them are a bar. Digits in the first text are notes of the key, digits in the second are how loud they are. Bars count from 1, and the last one is played too.
- At 120 beats a minute a beat is 0.5 s and a bar 2 s: then cuts and hits stand on round times.
- An agent cannot hear it, so read the report: `passed`, `integrated_lufs` near -14, `click_count: 0`, `clipped_samples: 0`. When `sub_db` is far above `low_db`, a phone plays almost nothing: put the bass an octave higher.
- A person judges the song itself.

## Are they good?

`tools/bit GAME hear all` tells what clips, what is too quiet, what comes too late, and which action has no sound at all ([judge](judge.md#ears-what-a-player-heard)). A person should listen once too: no tool knows whether a sound is funny.
