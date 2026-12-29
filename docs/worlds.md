# Large worlds

A place in the world is a `geo.Place`: three `f64`. It is less than a millionth of a millimetre wrong at 6,400 km from the middle, so a game can have a whole planet.
All that is relative stays `f32`: the way between two places, a size, a speed, the place of a node below another one.

```
let hut = app.scene.group(at: .{ x: 6400000.0 })                  // a literal needs no other form
app.scene.box(1.0, 1.0, 1.0, parent: hut, at: .{ y: 0.5 })        // counts from the hut
let way = app.scene.position(hut).sub(me.at)                      // Place - Place is a Vec3
me.at = me.at.add(way.normalized().scale(4.0 * app.seconds))      // Place + Vec3 is a Place
```

- **Which calls take a place**: nodes, cameras, lamps, stamps, lines, particles, sounds, the bodies, casts and joints of `bump`, the walker, `ways`, `land`, `voxel` and `wreck`. `geo.Where` is a turn, a stretch and a place, `geo.Sight` a line from a place, `geo.Room` a box at a place.
- **From one to the other**: `way.place()` is the place so far from the middle, `place.vec3()` the way from the middle to the place. The second one loses digits far away: take `place.sub(near)` with something near.
- `geo.Where.seen(place)` is a place as a thing sees it, `geo.Sight.from_place(place)` a line for somebody who counts from there.
- `roads`, `plans`, `goods`, `folk`, `retro`, `lightmap` and `flat` count in `Vec3` from a middle of their own. A town of them has one place in the world: add it at the border, `town.add(spot)`.
- **The same everywhere**: bodies move in whole steps of 4 nanometres, so the same tower falls the same way in the middle and 6,400 km away, bit for bit.

## Shaders

A shader stays `f32`. All places in it (`MODEL_MATRIX`, `INV_VIEW_MATRIX`, `world_vertex_coords`) count from the middle of the world while the camera is at most 4096 m from it on each axis.
So a world of a few kilometres needs nothing of what follows. Farther away they count from a point near the camera, which moves in whole steps of 1024 m. `app.scene.picture_middle()` is this point: give a shader a place as `place.sub(app.scene.picture_middle())`.
A pattern that repeats after 1, 2, 4 ... 1024 m does not jump when the point moves.
`app.scene.keeps_middle = true` leaves the point in the middle of the world. Use it when the shaders draw other patterns by the place, and the world is not wider than some kilometres.

In the frame in which the point moves, things have no way of their own for `.Gathered` edges.
