# Play a film (package `reel`)

![A small cinema with an open curtain: a film of a kart on the screen, over rows of seats](pictures/matinee.png)

A film from a file, on a screen in the scene or on the whole window, with its sound: an intro, a scene between two levels, a television in a room. To record a game as a film, see [Film a game](film.md).

Add `reel` to the `package.blood` of the game, as [`examples/matinee`](../examples/matinee/matinee.blood) does.

```blood
let film = reel.film(mut app, "assets/trip.webm")               // in `start`
let screen = app.scene.quad(6.4, 3.6, material: film.material)  // any mesh can be the screen
film.play(mut app, bloodbit.Playback { from: screen })          // the sound comes from there

me.film.turn(mut app)                                           // in each `turn`
if me.film.ended { app.go_to("village") }
```

On the whole window, for an intro that the player can leave:

```blood
film.fill_window(mut app)                                       // black at the sides when it has another shape
film.play(mut app)
if me.film.ended || app.input.did("skip") { me.film.pause(mut app); me.film.leave_window(mut app) }
```

- `play`, `pause` and `jump(mut app, seconds)`. `at`, `seconds`, `playing` and `ended` tell where it is, and `repeat` begins it again at its end.
- Words, buttons and subtitles of `app.menu` are over the film. The scene behind `fill_window` still costs its time: hide what is heavy.
- `film.shade()` is the mean colour of the picture, for a lamp that shines with the film. `film.picture` is the picture alone, for a shader or a material of your own.
- The film goes by `app.seconds`. So it waits in the pause menu, and it is slow when the game is slow. The sound follows the clock of the film, and so do the pictures.
- A film goes away with the level whose `enter` made it. For one that ends in the middle, `film.close(mut app)` gives back its memory, its texture and its material.
- A file that cannot be read gives an `app.fault` with the reason, and `film.trouble` has it too. The screen stays black.

## Make the file

WebM with VP8 and Vorbis. It costs no fee, and browsers play the same file.

    ffmpeg -i film.mp4 -c:v libvpx -b:v 2M -c:a libvorbis film.webm

- **Give it the size of the screen that shows it.** 640x360 is enough for a screen in a room.
- `-g 30` puts a whole picture into each second at 30 pictures a second. The file is larger, and a jump is faster.
- 8 seconds at 640x360 with sound are 645 KB in the example. `tools/bit pack` and `tools/bit web` take the file with the game.
- VP9, AV1, H.264, Opus, clear pictures (alpha) and films from the network do not work.

## What it costs

Another thread reads the pictures, and three are ready before their time. A game does nothing for it, and names no job. The thread of the game only puts the finished picture on its texture.

| Film | The turn of the game, mean and longest, before | Now |
| --- | --- | --- |
| 640x360, 30 pictures a second | 0.8 ms, 4.6 ms | 0.003 ms, 0.02 ms |
| 1920x1080, 30 pictures a second | 8.1 ms, 32 ms | 0.004 ms, 0.07 ms |
| 1920x1080 in Chrome | 8 to 11 ms, 37 to 45 ms | 10 ms, 24 ms |

M4 Pro, 580 turns of 1/60 s, without the way of the picture to the card, which is as before. The program needs 25 MB more for 1920x1080, and 8 to 13 MB for 640x360.

- **A slow computer** keeps its frames. When its thread cannot read the film in time, the pictures come later than the sound until the next whole picture, where the film catches up. `-g 30` keeps that under a second or so.
- **A jump** shows its picture one or more turns later. At most twelve pictures are read at once, so a jump far from a whole picture takes some more.
- **A browser** has one thread. There each turn reads a part of the next pictures, so the work is the same and the longest turn is shorter. 1920x1080 is too much for most games there.

## Test it

`trial.wait(1.0)` plays one second of the film, see [the test of the cinema](../examples/matinee/matinee_tests.blood). A bot does not read the pictures, because nobody looks.

- `at`, `playing` and `ended` go only by the time of the game, on each computer and with each number of threads.
- In a test, without a window and for `tools/bit` each turn waits for the other thread at its end. So a picture is always there in the same turn, and two runs show the same. A page reads the same share in each turn, whatever its clock says.
- In a window nobody waits: on a slow computer a picture, and with it `film.shade()`, can come some turns later. Use them for what the player sees, and `film.at` for the rules.

The reader gives exactly the pictures of all 61 test films of VP8 from the makers of the format. Seven short ones, and one of our own, are in `packages/vp8/samples` and `packages/reel/samples` and run with each test.
