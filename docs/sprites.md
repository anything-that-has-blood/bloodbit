# Sprites and sounds from models on your computer

A whole 2D game from words: characters with all their animations, a stage, effects, letters, sounds and songs. Free models make them on your own graphics card, and the package `sprites` turns them into hard pixels in as many sizes
as you want. [ruckus](../examples/ruckus/ruckus.blood) is made this way: nothing in its picture is painted by code. The key 1 changes between its two sizes.

You need Linux, a card with 8 GB, 32 GB of memory, and 60 GB on the disk. All was tried with an RTX 3070. The times on this page come from there.

## The way

```sh
sh tools/models/models.sh get                                             # once: the programs and models, with a check of each file
sh tools/models/models.sh make examples/ruckus/words.txt made             # pictures, videos and sounds from words, into the folder made
tools/bit sprites examples/ruckus/made.txt made                           # from there to the files of the game, in both sizes
```

Two lists are all that a game writes. **`words.txt`** says what the models make. **`made.txt`** says what the game takes from it. Keep both with the game: then everybody can make a character again, or add one.
`make` does only what is not there yet, so stop it when you want. `make LIST FOLDER pip-run` makes one thing again: change its words, or write another seed behind the size, `704 7`. The same words and the same seed give the same character and movement again, but not the same bytes: a graphics card does not always round alike.

| Step | Line in `words.txt` | Model | Time for one |
| --- | --- | --- | --- |
| 1. Draw a character, three times | `draw \| pip-2 \| SEED \| 1024x1024 \| words` | FLUX.2 klein 4B | 15 s |
| 2. Choose one. It stands on a clean ground | `stand \| pip \| pip-2 \| 560 \|` | none | 1 s |
| 3. It stands and runs, as videos | `move \| pip-run \| pip \| 704 \| words` | Wan 2.2 5B | 3 min |
| 4. Large attacks, as videos | `attack \| pip-smash \| pip \| 512 \| words` | Wan 2.2 A14B with two LoRAs | 5 min |
| 5. Poses: jump, guard, hurt, small attacks | `change \| pip-jump \| pip \| 768 \| words` | Qwen-Image-Edit 2511 | 1 min |
| 6. Stage, things, letters | `draw \| stage-sky \| 1 \| 1536x864 \| words` | FLUX.2 klein 4B | 15 s |
| 7. Effects | `draw` for the first moment, `move` for the rest | both | 3 min |
| 8. Sounds, three takes each | `sound \| hit \| SECONDS \| \| words` | Stable Audio 3 small sfx | 6 s on the processor |
| 9. Songs | `song \| temple \| SECONDS \| BEATS \| words` | ACE-Step 1.5 | 45 s |

One fighter of ruckus has 2 `move`, 2 `attack` and 14 `change`: about 40 minutes of the card, and none of yours.

**Look after step 1, before anything else.** All later pictures come from the one that you choose. Paste the three drawings beside each other and choose the one that still reads when it is small.

## Words that work

- **The first picture**: "Pixel art fighting game sprite, 16-bit style, large crisp square pixels, few flat colors, thick dark outline. Cute compact proportions: very large head, one third of the whole height". Then who it is, with two or three large
  things in strong colours: a red scarf, a wide hat. Then "Full body, exact side view, faces right, empty space around. Plain flat pure green background, no shadow, no ground, no text."
- A large head is what makes a face readable at 32 pixels. Thin things vanish: ask for a wide short sword, not for a long one.
- **Green for characters, blue for effects and for green things.** Smoke and fire on green get a green rim.
- **A video** wants the look first and then one movement: "runs fast on the spot like on a treadmill, the legs step in a steady fast cycle". Say that the character stays in the centre and keeps its look.
- **An attack** says the start, the blow and the way back: "lifts his sword high behind his head, then makes a big step forward and cuts down very hard in one fast attack, then goes back to the first pose".
- **A pose** is one sentence about the body: where the arms are, how the knees are, where it looks.
- **Letters** come in rows of five to seven, with "wide empty gaps between the letters". A whole alphabet in one picture has faults. Titles such as "FIGHT!" come well as one word.
- **A sound** says how often and how long: "one short dry hit". Without that you get a row of them.

## The list of the game

```
size large 1.3333
size small 0.6667 outline

sheet pip 90 84 42 73 46 22 pip
loop pip-idle 8
pick pip-smash 3 7 11 13 14 24 27 32
still pip-jab1 pip-jab2

burst boom 72 14 boom 0 2 5 8 11 13 15 16
cut near 600 32 stage-near green
whole sky 500 270 32 stage-sky
letters abc 13 4
glyphs ABCDEFG abc-1

sound smash smash-3 0.95
song temple temple-1 0.8
```

| Line | What it makes |
| --- | --- |
| `size FOLDER SCALE [outline]` | One size of all pictures. The numbers of all other lines are in units of the game, and `SCALE` is how many pixels a unit has. `outline` draws the outline new, see below |
| `sheet NAME WIDE HIGH FEET_X FEET_Y TALL COLOURS BASE` | A picture with frames of this size, one row for each line below it. The character `BASE` is `TALL` units high, and its feet are at this place of each frame |
| `loop VIDEO COUNT` | Looks for two moments of the video that are alike, and takes so many frames between them |
| `pick VIDEO FRAME...`, `clip VIDEO FIRST LAST COUNT` | These frames, or so many between two |
| `still PICTURE...` | Poses beside each other |
| `burst NAME SIDE COLOURS VIDEO FRAME...` | An effect: the whole square of the video is the frame |
| `cut NAME WIDE COLOURS PICTURE [green]` | A thing without its ground. `green` keeps leaves on a green ground |
| `whole NAME WIDE HIGH COLOURS PICTURE` | A picture that has no ground, such as a sky |
| `letters NAME TALL COLOURS`, `glyphs LETTERS PICTURE` | Letters in one row. `_` leaves out one that is drawn wrong |
| `sound NAME TAKE LOUD [FROM TO]` | Cut where it begins to be heard, as loud as this, as Ogg Vorbis |
| `song NAME TAKE LOUD` | Finds two moments that sound alike, so that the song goes round for ever |

**What keeps a character the same**: one first picture, one scale, one place for the feet, and one palette for all of its frames. The models drift a little, and these four take the drift away.

## Two sizes

Make each size from the large pictures of the models, never the small one from the larger one.

- **From about 50 pixels up** the outline of the drawing stays. Each pixel takes the colour that most of its square has.
- **Below that** the outline is thinner than a pixel and falls apart into dots. With `outline` the tool drops it and draws a new one, one pixel wide, round the finished shape. Eyes stay, and inner lines become a darker colour.

The game counts in units and asks a table of pictures for `at * grain`, so its rules never know the size. In ruckus two players on a network can even see different ones.

```blood
let art = if app.chosen("fine") { me.large } else { me.small }            // two tables from `pixel.file`, made in `start`
me.screen.resize(if app.chosen("fine") { 640 } else { 320 }, if app.chosen("fine") { 360 } else { 180 })
me.screen.art(art.floor, at.scale(art.grain))
```

## What went wrong

| Fault | Way out |
| --- | --- |
| The figure stands still in the video, or its legs melt | Give the 5B model 704 x 704 and not 512, and a first picture with smooth large shapes |
| The face or the sword changes in an attack | The 5B model cannot fight. Take `attack` |
| White splashes round a blow | The words against them are in `models.sh`: "splash, water, sparks, particles" |
| klein cannot turn a character or give it a pose: it adds a second sword | Take `change` (Qwen) for each pose, also for a view from the front or from behind |
| A monster or an animal gets a shirt in a pose | Write "It wears nothing, only plain grey fur" in its `change` lines |
| A character looks the other way, or stands on its head | Say where the feet and the face are: "the feet are lower than the head", "the face points to the right as before" |
| Green or teal parts of a character vanish | Choose other colours for it, or a blue ground |
| A sound comes late | `sound` cuts the silence away: the models leave up to 0.4 s before it |
| A video fails when a game runs beside it | The card is full. Close the game |

## Licences

What the models make may go into a game, also into one that is sold. FLUX.2 klein 4B, Qwen-Image-Edit and Wan 2.2 have the Apache licence 2.0, ACE-Step 1.5 has MIT. Stable Audio 3 has the Stability AI Community License: free as long as you earn less than
one million dollars a year. Read them again before you sell something, because licences change. FLUX.2 klein 9B and dev are not for games that earn money, so they are not here. Do not ask for characters or for the style of somebody else.
