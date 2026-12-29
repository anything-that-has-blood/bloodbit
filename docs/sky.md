# Sky and air

```blood
app.scene.air = .Some(.{})
app.scene.sun(at: .{ x: -4.0, y: 7.0, z: -2.0 }, colour: 0xffffff, energy: 2.0)
```

This is all that a true sky needs. The colours come from what air does with the light of the sun, so nobody chooses them: a dark blue above and a bright rim at noon, a red sun and a yellow rim in the evening, blue shadows,
mountains that fade into the distance, a black sky with a thin blue rim from space. Turn the sun, and the day goes on. [aloft](../examples/aloft/aloft.blood) shows all of it, and [alps](../examples/alps/alps.blood) a day in a valley.

A game that does not set `scene.air` has none of its cost, and `scene.sky` stays the choice for a drawn sky, a panorama or colours that somebody chooses.

## What changes with air

- **The sky** and the disc of the sun. `scene.sky` does not count while there is air.
- **The light of the sun**: its energy and its colour are those outside of the air. Give it white (`0xffffff`) and an energy near 2. At noon the air takes a tenth of it, in the evening most of it and first the blue, and after sunset all.
- **The light from all round** and the reflections come from the same sky. So does what `scene.surroundings` and `scene.probes` capture: they look again when the sun has moved by about half a degree. `scene.ambient` does not count.
- **All that is far** fades into the colour of the air before it, also clear and glowing things. `scene.fog` lies over that: use it for a mist in a valley, not for the distance.

A night is dark, as it is without lamps. `scene.exposure`, or `scene.adaptation`, makes a twilight brighter.

## The numbers

`tools/bit api Air` lists them all. The first values are a clear day on the Earth.

- `ground`: the height of the sea in the world. The air is thickest there, and after 100 km it ends.
- `haze`: dust and drops. 0 is the clean air of high mountains, 1 a clear day, 5 a hazy one with a white rim and a large glow round the sun.
- `thick`: how much air there is. `colour`: what it scatters. A red one gives a red sky with a blue evening.
- `land`: the colour of the ground where the scene has nothing, as seen from far above.
- `centre`: the middle of a round planet, and `radius` from there to the sea. Without a centre, up is up everywhere, and the ground is flat.

For a round world around the start, with the sea at height 0: `.Some(.{ centre: .Some(.{ y: -6360000.0 }) })`. Places of the world are exact at such distances ([worlds.md](worlds.md)).

## Sun, moon and stars

The optional package `heavens` knows where they stand over a place on the Earth at a time. Name it in `package.blood`, then:

```blood
let sky = heavens.Heavens.new(mut app.scene, .{ colour: 0xffffff, energy: 2.0, reach: 300.0 })
sky.show(mut app.scene, heavens.Moment.at(2026, 9, 24, 18.5), heavens.Spot { north: 43.5, east: 7.0 })
```

- `new` makes the sun of the scene, so do not make another one. Call `show` in each turn, after the camera has moved.
- The hours are those of Greenwich (UTC). `moment.later(seconds)` is a time after it, and it goes back with a number below 0.
- In the scene x is east, y is up, and north is -z.
- The moon has its true phase, and at night its light takes the place of that of the sun. `moonlight` is brighter than in nature, `starlight` says how bright the stars are, and `moon_size` makes the moon larger, as painters do.
- `moment.view(spot)` only gives the ways and how much of the moon is lit, for a sundial, a calendar or a tide.
- The stars are the 2,061 brightest ones in their places and colours. Planets, the band of the Milky Way and eclipses are not there. The air bends no light, so the sun sets some minutes earlier than in a calendar.

## Long views

`app.scene.camera(near: 0.3, far: 400000.0)` shows a hand before the eye and a mountain in 300 km in one picture, without flicker. The depth is kept so that far things have as many steps as near ones: about a centimetre at 200 km.
So `far` can be as large as the game needs. Three things to know:

- Two surfaces that lie closer than a few centimetres at 200 km still fight. Let a shore be steep enough where the land goes into the sea.
- The shadows of the sun reach as far as `reach` of `scene.sun` says, not as far as the view.
- Far land needs fewer corners: `land` has levels for it, and `aloft` makes a net that is fine in the middle and coarse at the rim.

## In a shader

A look of your own is in the air like all others, and `render_mode fog_disabled` takes it out. A look that is `unshaded` gets no light of the sun, but it fades with the distance.

## How it works, and what it costs

After Sébastien Hillaire, *A Scalable and Production Ready Sky and Atmosphere Rendering Technique* (2020). Two small pictures hold what depends only on the air. One picture of 256 x 384 for each camera has the sky, the light of the sun at each height
and the air before things in 32 distances. It is painted again only when the sun, the height of the camera or the air changes, never for a turn of the camera. Each pixel of a thing then reads it five times.
It works in browsers and on phones in the same way.

The numbers of the card are tested against `stage.Echo` on the processor, and those against 4,000 rays of light that go through the air by chance.

Not there yet: clouds, and the path tracer (`scene.ray_tracing`), which still sees `scene.background` instead of this sky.
