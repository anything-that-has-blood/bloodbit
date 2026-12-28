# A film of a game

A trailer or a short promo needs no recorder. The engine writes each frame as a picture with even turns of 1/60 s, and `ffmpeg` joins them with the sound. The game may take longer than real time for a frame, and the film is still smooth.

## Every frame as a picture

A [hands file](engine.md) plays the game and asks for the pictures: one line `FRAME shot PATH` for each frame.

```sh
mkdir -p dist/film
{ echo "6 press 32"; for i in $(seq 300 359); do echo "$i shot dist/film/$i.png"; done; } > dist/film.txt
BLOODBIT_HANDS=dist/film.txt BLOODBIT_PICTURE=dist/film/end.png BLOODBIT_FRAMES=362 dist/siege
ffmpeg -framerate 60 -start_number 300 -i dist/film/%d.png -frames:v 60 -c:v libx264 -crf 17 -pix_fmt yuv420p shot.mp4
```

- **Always set `BLOODBIT_PICTURE`.** Only then all turns have the same length. Without it the same frame number shows another moment in each run.
- Look for the good moment first: a picture each 40 frames, joined to one sheet with `-vf scale=400:-1,tile=6x3`. Then take 60 frames round it.
- The size is that of `Window` in the game: `width: 1920, height: 1080`. Change it in a copy of the repository, not in the game.
- Several shots can be drawn at once, each by its own start of the program. Two builds in one checkout cannot run at once.
- Eight seconds of film in 1920 x 1080 took 32 s with two or three programs at once on an RTX 3070. The pictures need much room, so keep them out of `/tmp`.

## Titles and scenes

Make them in the engine too, as a program with one shot for each start: `app.words()` gives the name of the shot, and `app.font` can be another one in each.

- Count the frames in `turn` and make everything from that time, `time = frames / 60`. No state means that each cut can be changed alone.
- Large letters: `app.scene.words("TITLE", height: 4.6, pixels: 420, facing: false, rim_width: 0.0)` before a camera with `flat: 9.0`, `scene.sky = .None` and a black `scene.background`. A camera that comes a little nearer all the time keeps a still title alive.
- Shine and water are one [filter](packages.md#filters): add the blurred `picture(at)` to itself, and below a line show the mirrored picture with waves in `at.x`.
- Words over a game: draw them white on black and use their brightness as `alphamerge` in `ffmpeg`.
- Zoom slowly into the picture of a game, from 1.13 on: that hides the hints at its rim.

## The cut and the sound

- Write the times down first, as one list for picture and sound. At 120 beats a minute a beat is 30 frames, so each cut falls on a beat.
- Make the sound [from code](foley.md#songs-and-effects-from-code), with an impact at each title and a whoosh just before each cut.
- About one second for each game and two for a title is enough. Show numbers only when they stand in [measures.md](measures.md).
- Check it: a sheet with two pictures a second shows the whole film to an agent, `ffmpeg -af ebur128=peak=true` tells the loudness (-14 LUFS, peak at most -1). A person judges the music and the cut.
