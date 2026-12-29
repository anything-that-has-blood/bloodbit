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
- The film goes by `app.seconds`. So it waits in the pause menu, it is slow when the game is slow, and a tape shows the same picture in the same turn. The sound follows the pictures.
- A file that cannot be read gives an `app.fault` with the reason, and `film.trouble` has it too. The screen stays black.

## Make the file

WebM with VP8 and Vorbis. It costs no fee, and browsers play the same file.

    ffmpeg -i film.mp4 -c:v libvpx -b:v 2M -c:a libvorbis film.webm

- **Give it the size of the screen that shows it.** 640x360 is enough for a screen in a room.
- `-g 30` puts a whole picture into each second at 30 pictures a second. The file is larger, and a jump is faster.
- 8 seconds at 640x360 with sound are 645 KB in the example. `tools/bit pack` and `tools/bit web` take the file with the game.
- VP9, AV1, H.264, Opus, clear pictures (alpha) and films from the network do not work.

## What it costs

Each picture is read on the thread of the game. On an AMD Ryzen 7 5700X with much other work beside it, 640x360 took about 2 ms for a picture, 24 to 30 times a second. The time grows with the number of pixels, so 1920x1080 is too much for most games.
After a jump at most twelve pictures are read in one turn, so a jump far from a whole picture takes some turns.

## Test it

`trial.wait(1.0)` plays one second of the film, see [the test of the cinema](../examples/matinee/matinee_tests.blood). A bot does not read the pictures, because nobody looks.

The reader gives exactly the pictures of all 61 test films of VP8 from the makers of the format. Seven short ones, and one of our own, are in `packages/reel/samples` and run with each test.
