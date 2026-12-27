# Get and make sounds

Three ways to the sounds and songs of a game. How to play them is on the page [Sound](sound.md), and [who decides](art.md#agents-ask-first) is the developer.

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

For a beep, a step or a click no file is needed, and it is the right start for every new game:

```blood
let jump = pixel.blip(220.0, 640.0, 0.12)            // from low to high in a tenth of a second
app.play(app.sounds.make(jump), volume: 0.6)
```

[hark](../examples/hark/hark.blood) and [the recipe adventure](../recipes/adventure/sounds.blood) build steps, wind and bells this way.

## Are they good?

`tools/bit GAME hear all` tells what clips, what is too quiet, what comes too late, and which action has no sound at all ([judge](judge.md#ears-what-a-player-heard)). A person should listen once too: no tool knows whether a sound is funny.
