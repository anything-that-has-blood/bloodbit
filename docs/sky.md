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
- **The light from all round** and the reflections come from the same sky. So does what `scene.surroundings` and `scene.probes` capture: they look again when the sun has moved by about half a degree, or the wind the clouds by a kilometre. `scene.ambient` does not count.
- **All that is far** fades into the colour of the air before it, also clear and glowing things. `scene.fog` lies over that: use it for a mist in a valley, not for the distance.

A night is dark, as it is without lamps. `scene.exposure`, or `scene.adaptation`, makes a twilight brighter.

## The numbers

`tools/bit api Air` lists them all. The first values are a clear day on the Earth.

- `ground`: the height of the sea in the world. The air is thickest there, and after 100 km it ends.
- `haze`: dust and drops. 0 is the clean air of high mountains, 1 a clear day, 5 a hazy one with a white rim and a large glow round the sun.
- `thick`: how much air there is. `colour`: what it scatters. A red one gives a red sky with a blue evening.
- `land`: the colour of the ground where the scene has nothing, as seen from far above.
- `centre`: the middle of a round planet, and `radius` from there to the sea. Without a centre, up is up everywhere, and the ground is flat.

For a round world around the start, with the sea at height 0: `.Some(.{ centre: .Some(.{ y: -6360000.0 }) })`. Places of the world are exact at such distances ([worlds.md](worlds.md)). A whole planet with ground is the package [`globe`](globe.md), and `shape.air(eye)` there gives its air.

## Sun, moon and stars

The optional package `heavens` knows where they stand over a place on the Earth at a time. Name it in `package.blood`, then:

```blood
let sky = heavens.Heavens.new(mut app.scene, .{ colour: 0xffffff, energy: 2.0, reach: 300.0 })
sky.show(mut app.scene, heavens.Moment.at(2026, 9, 24, 18.5), heavens.Spot { north: 43.5, east: 7.0 })
```

- `new` makes the sun of the scene, so do not make another one. Call `show` in each turn, after the camera has moved.
- The hours are those of Greenwich (UTC). `moment.later(seconds)` is a time after it, and it goes back with a number below 0.
- In the scene x is east, y is up, and north is -z. On a [round world](globe.md) the spot is the middle of the world, and `up: shape.up(eye)` as the last value of `show` says where the eye has its night.
- The moon has its true phase, and at night its light takes the place of that of the sun. `moonlight` is brighter than in nature, `starlight` says how bright the stars are, and `moon_size` makes the moon larger, as painters do.
- `moment.view(spot)` only gives the ways and how much of the moon is lit, for a sundial, a calendar or a tide.
- The stars are the 2,061 brightest ones in their places and colours. Planets, the band of the Milky Way and eclipses are not there. The air bends no light, so the sun sets some minutes earlier than in a calendar.

## Clouds

```blood
app.scene.clouds = .Some(.{ cover: 0.4, low: 1200.0, high: 3000.0, moved: .{ x: (app.seconds * 12.0).to_f32() } })
```

Clouds with a body, in `scene.air` only. The camera flies into them and out again without an edge. They throw shadows on the land, on all things and on each other, get red in the evening, and hide the stars at night.

- `cover`: how much of the sky they take, from 0 to 1. All stand between `low` and `high` over the sea: thin ones become a layer, thick ones heaps.
- `thick` is how much light they take: 0.2 for a veil, 2 for a thunderstorm. `ragged` is how much the wind tears their edges.
- `moved`: how far the wind has moved them. Let it grow a little in each turn. The shapes come again after 192 km. With `drifts: 3.0` they go by themselves, three times as fast as [the wind of the scene](#wind).
- `steps`: how many times a ray looks into them. 0 takes 64 on a card with ray queries and 32 on all others, phones and browsers too. With fewer than 64 a ray makes up to twice as many steps, so that it does not go past a far cloud, and looks at the light less often in each. 1 is a flat layer with the same shadows: it costs least, but nobody can fly through it.

**The weather of each place** is a map that the game writes. Each cell has a cover, two heights and a thickness, and between cells they go over into each other:

```blood
let weather = bloodbit.Weather { wide: 256000.0, side: 64 }
for _ in 0..64 * 64 { weather.cells.push(.{ cover: 0.2, low: 1500.0, high: 2100.0 }) }
weather.cells[20 * 64 + 28] = .{ cover: 0.9, low: 1200.0, high: 8000.0, thick: 1.5 }
app.scene.weather = weather
```

The heights of a cell must lie between `low` and `high` of `scene.clouds`, so make those as wide as the largest cloud. To let a storm come nearer, move its cells or `weather.centre`; `moved` moves only the shapes. What stands at the edge of the map goes on beyond it.
[aloft](../examples/aloft/aloft.blood) has small heaps over the sea, larger ones over land and one storm.

What they do not do:

- Glass, particles and other things that let light through are painted over the clouds, also when they stand behind them.
- Clouds make no beams in the air below them, and no rain.
- `scene.probes` shows clouds that are up to 120 pictures old, because a probe draws the scene six times. Its clouds lie over glass.
- A camera without perspective has none, only their shadows.

## Wind

One wind for the whole scene. All that asks at the same place gets the same gust.

![A knight on a small planet in the wind](pictures/moonlet.png)

```blood
app.scene.wind = .{ way: geo.vec3(6.0, 0.0, 0.0), gusts: 0.5 }                        // in `start`; metres a second

let air = app.scene.wind.at(place)                                                    // for all that the game moves itself
me.space.blow(app.scene.wind, app.seconds)                                            // before `space.step`: light bodies go along
```

[`examples/moonlet`](../examples/moonlet/moonlet.blood) is a whole program. `tools/bit moonlet.cases open` has the moments to judge, with the wind to try. An RTX 3070 paints the same picture, in 0.4 ms at 1280 x 720.

| | |
| --- | --- |
| `scene.sway`, `scene.drape` | by themselves; `air` says how much, 0.4 without a word |
| `fur.Hair.live` | by itself; `Cut.air` says how much |
| `scene.particles(wind: 1.0, drag: 3.0)` | a part of it from 0 to 1; more `drag` takes it on sooner. Smoke, leaves, snow, a flag |
| Plants of `land.Tiles` | by themselves, while `tiles.weather.wind` is zero |
| Bodies of `bump` | `space.blow(wind, seconds, layers)`: wide and light ones the most. It wakes what it can move. `space.blow_on(body, air, seconds)` is the same for one body in air of your own |
| `fur.Coat` | `coat.wind(mut app.scene, app.scene.wind.at(place).scale(0.08))` |
| Clouds | `scene.clouds = .Some(.{ drifts: 3.0 })`: so many times as fast as the wind |
| Aircraft of [`flight`](flight.md) | `fleet.step(mut space, app.scene.wind, ..)` |
| Boats, arrows, sounds | the game asks `wind.at(place)`, and `bump.AIR` is the weight of a cubic metre of air |
| A shader of the game | put `${bloodbit.WIND}` below its first line and call `wind_at(place, 0.0)` with a place of the world, as the grass of `moonlet` does |

- `gusts` is how much stronger and weaker it gets, as a part of its speed. `size` is how many metres lie between two strong gusts, and they go with the wind: a flag moves first, and the next one behind it a moment later.
- `wind.at(place, 0.5)` is the wind there half a second ago.
- `way` may change in each turn, slowly: particles that fly already take the new way too.
- **The same input gives the same wind**, to the last bit on each system. Gusts are no chance, and the scene moves them with its own time. Shaders have the same numbers but for a rounding.
- A game without a wind pays nothing for it.

### A rule of your own: draughts

A draught is a place with a wind of its own, whole in the middle and nothing at `reach`:

```blood
app.scene.wind.draughts = [
    bump.Draught { at: fan, reach: 5.0, way: geo.vec3(0.0, 0.0, 9.0) }                // a fan or a shaft
    bump.Draught { at: storm, reach: 12.0, turn: 14.0, out: -4.0, way: geo.vec3(0.0, 5.0, 0.0) }    // a whirl that draws all in and up
    bump.Draught { at: yard, reach: 8.0, open: 0.0 }                                  // no wind behind the house
]
```

The game may move them, add to them and take them away in each turn. Shaders know the four that are nearest to the camera; all else knows all of them. `scene.particles` with a [`Force`](api.md) push only their own particles.

- The wind does not know walls: put a draught with `open: 0.0` behind them. A whirl turns round the y axis, also on the side of a planet.
- On a small planet each place has [its own gravity](bump.md#gravity-of-a-place).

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

The clouds are painted at half the size of the picture, and each picture adds to those before. The way of their light is short in the picture: six looks to the sun, and beyond them a picture of the shadows as the sun sees them, once for 48 km round the
camera and once for 384 km. What a drop of water scatters again and again is a formula that was fitted to rays that go through a cloud by chance. After Andrew Schneider, *The Real-time Volumetric Cloudscapes of Horizon Zero Dawn* (2015), and
Sébastien Hillaire, *Physically Based Sky, Atmosphere and Cloud Rendering in Frostbite* (2016). A test compares the card with 6,000 small steps on the processor.

With `scene.ray_tracing`, `scene.hybrid` and `scene.diffuse_rays` the rays see the same sky with its clouds. Each place that they meet gets the sun through the air and the clouds above it, and what is far fades, also in a mirror.
A picture of only rays (`scene.ray_tracing`) has the stars and the moon of `heavens` too, and its clouds before the eye are the same picture as in all others. In a mirror the clouds come from the picture of the surroundings.
A test compares a hill in 20 km and ground under clouds with the picture without rays. On an RTX 3070 the light and the sky are the same by eye in the three ways.

A look of your own with `render_mode stars` or `render_mode moon` stands in the picture of only rays as those of `heavens` do: rays take the ways, the colours and the sizes from its mesh and its numbers, and not its text. `heavens.blood` shows which numbers they are.
