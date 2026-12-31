#extension GL_EXT_samplerless_texture_functions : require

// Words that GLSL keeps for itself and Godot's language does not.
#define active active_
#define cast cast_
#define common common_
#define external external_
#define filter filter_
#define fixed fixed_
#define goto goto_
#define half half_
#define input input_
#define inline inline_
#define interface interface_
#define long long_
#define namespace namespace_
#define noinline noinline_
#define output output_
#define partition partition_
#define public public_
#define resource resource_
#define sample sample_
#define short short_
#define sizeof sizeof_
#define smooth smooth_
#define static static_
#define superp superp_
#define template template_
#define this this_
#define typedef typedef_
#define union union_
#define using using_

const float PI = 3.14159265359;
const float TAU = 6.28318530718;
const float E = 2.71828182846;

layout(std140, set = 0, binding = 0) uniform Frame {
    mat4 VIEW_MATRIX;
    mat4 INV_VIEW_MATRIX;
    mat4 PROJECTION_MATRIX;
    mat4 INV_PROJECTION_MATRIX;
    // One for each step of the shadows, and the metres of one pixel in it.
    mat4 engine_sun_views[4];
    vec4 engine_sun_pixels;
    // Towards the sun, as the camera sees it; w: 1 when the sun casts shadows.
    vec4 engine_sun_way;
    // w: how many steps the shadows have.
    vec4 engine_sun_colour;
    vec4 engine_ambient_light;
    vec2 VIEWPORT_SIZE;
    float TIME;
    float engine_shadow_pixel;
    bool IN_SHADOW_PASS;
    bool engine_parallel;
    bool engine_soft_shadow;
    // The tangent of half the angle that the sun covers in the sky; 0 for shadows with the same rim everywhere.
    float engine_sun_wide;
    // w of the middle: 1 when a tint lies over the world. w of the extent: 1 when the picture has an alpha.
    vec4 engine_tint_middle;
    vec4 engine_tint_extent;
    // The place of the camera of the picture, also while a lamp or a mirror looks.
    mat4 MAIN_CAM_INV_VIEW_MATRIX;
    // x: how many lamps, y: how many shadow pictures lie side by side, z: the pixels of one of them, w: 1 when the cells of the picture have more lamps.
    vec4 engine_counts;
    vec4 engine_sky_top;
    vec4 engine_sky_middle;
    vec4 engine_sky_ground;
    // Four for each lamp: place and kind; the way to it and the cosine of the rim; colour and reach; the softness, the first shadow picture, the size of its pixels. A point has its room in place of the way, the rim and the softness, see `engine_in_room`.
    vec4 engine_lamps[256];
    mat4 engine_lamp_views[48];
    // From the world to where it was on the last picture.
    mat4 engine_before;
    // The colour and the density; the height of the ground, how much thinner with each metre, the glow of the sun, and where fog by distance ends.
    // The fourth numbers of the centre and of the extent are where fog by distance begins and its curve.
    vec4 engine_fog;
    vec4 engine_fog_shape;
    vec4 engine_fog_centre;
    vec4 engine_fog_extent;
    // The seconds of the scene; z: the TIME of the picture before; w: 1 more than the shadow picture that sees all from above for the rain, 0 without one.
    vec4 engine_moment;
    // Where the picture of the surroundings was taken, and half the size of the room; w: 0 without one, 1 far away, 2 in a room, -1 while it is taken.
    vec4 engine_around_at;
    vec4 engine_around_room;
    vec4 engine_probes[8];
    // x: how bright the surroundings are, y: how much of the matt light comes from them, z: how much of the colour of the fog.
    vec4 engine_around_share;
    // With air: the height of the eye that its picture was made for, the radius of the planet and the farthest distance in it, all in kilometres, 0 for a picture without air; w: the cosine of the sun to the zenith there.
    vec4 engine_air;
    // The way up in the world, and the height of this eye in kilometres. The way to the sun, and half the angle of its disc.
    vec4 engine_air_up;
    vec4 engine_air_sun;
    // The two sides of the picture with the shadows of the clouds, and how far the eye is from its middle, in metres; all 0 without one.
    vec4 engine_shade_right;
    vec4 engine_shade_ahead;
    // How many rows of copies lie before those of the last picture. The second one holds a number with a point: how many metres away rays find everything, or 0 without an end.
    // Then where the pages of the shadow of the sun stand in `engine_crowd`, 0 without them, and the part of the shadow picture that its steps have.
    uvec4 engine_half;
    // How wet all things are, how much rain falls, and where the middle of the scene lies in a square of 256 metres.
    vec4 engine_rain;
    // The sky as it is seen; w of the first: 1 when its light on rough things has the other colours of `engine_sky_top` and so on.
    vec4 engine_dome_top;
    vec4 engine_dome_middle;
    vec4 engine_dome_ground;
    // What rough facets give back, for `engine_returned`.
    vec4 engine_furnace[81];
};
layout(set = 0, binding = 1) uniform texture2D engine_shadow_map;
layout(set = 0, binding = 2) uniform samplerShadow engine_shadow_compare;
layout(set = 0, binding = 4) uniform texture2D engine_tint;
layout(set = 0, binding = 5) uniform sampler engine_tint_sampler;
layout(set = 0, binding = 6) uniform texture2D engine_lamp_map;
layout(set = 0, binding = 7) uniform texture2D engine_around;
#if defined(MANY_LAMPS) || defined(PAGES)
// How many of the first lamps shine everywhere, the first row of the cells and the first one of their names; how deep the first layer of cells is, and how many there are for each step of the logarithm.
// Then 256 lobes of `lobes.blood`. Then the lamps, as in `engine_lamps`, and those with a surface: middle and 3 for a panel or 4 for a tube, the way to it or along it and half its size across, light and reach, half its height, shadow as before, how it is turned. `crowd.blood` writes all of it.
// Behind it stand the pages of the shadow of the sun, see `pages.blood`.
layout(std430, set = 0, binding = 10) readonly buffer EngineCrowd { uvec4 engine_crowd[]; };
#endif
#ifdef AIR
layout(set = 0, binding = 9) uniform texture2D engine_air_map;

// These stand in `air_seen.glsl`.
vec3 engine_air_sun_at(vec3 world);
vec3 engine_air_sunlight(vec3 world);
vec3 engine_air_sky(vec3 way);
float engine_air_clear(vec3 way);
void engine_air_before(vec3 way, float metres, out vec3 light, out vec3 through);

// The light of the sun as it comes to the eye.
vec3 engine_sun_seen() {
    return engine_sun_colour.rgb * engine_air_sunlight(INV_VIEW_MATRIX[3].xyz);
}

// The disc of the sun, a little darker at its rim.
vec3 engine_air_disc(vec3 way) {
    float off = length(way - engine_air_sun.xyz), wide = engine_air_sun.w;
    if (wide <= 0.0) return vec3(0.0);
    float soft = max(length(fwidth(way)), 0.00001);
    if (off > wide + soft || asin(clamp(dot(way, engine_air_up.xyz), -1.0, 1.0)) < engine_air_horizon(engine_air_up.w, engine_air.y)) return vec3(0.0);
    float inner = sqrt(max(1.0 - off * off / (wide * wide), 0.0));
    return engine_sun_colour.rgb * engine_air_sun_at(INV_VIEW_MATRIX[3].xyz) * (min(1.0 / (wide * wide), 1000.0) * (0.4 + 0.6 * inner) * (1.0 - smoothstep(wide - soft, wide + soft, off)));
}
#else
vec3 engine_sun_seen() { return engine_sun_colour.rgb; }
#endif

vec3 engine_around_light(int tile, vec3 way, float row) {
    vec3 place = ENGINE_AROUND_TILES[tile];
    vec2 pixel = place.xy + engine_pixel_of(way, place.z) + vec2(0.0, row * ENGINE_AROUND_SIZE.y);
    return textureLod(sampler2D(engine_around, engine_tint_sampler), pixel / vec2(textureSize(engine_around, 0)), 0.0).rgb;
}

// The surroundings as a surface with this roughness sees them.
vec3 engine_around_seen(vec3 way, float rough, float row) {
    float level = clamp(rough, 0.0, 1.0) * 4.0;
    int tile = int(min(level, 3.0));
    return mix(engine_around_light(tile, way, row), engine_around_light(tile + 1, way, row), level - float(tile));
}

// The colour of the fog in a way of the world, and how much of it lies over so many metres from a height.
vec3 engine_fog_colour(vec3 way) {
    vec3 sun = mat3(INV_VIEW_MATRIX) * engine_sun_way.xyz;
    float glow = pow(max(dot(way, sun), 0.0), 12.0) * engine_fog_shape.z;
    vec3 air = engine_fog.rgb;
    if (engine_around_share.z > 0.0 && engine_around_at.w > 0.5) air = mix(air, engine_around_seen(way, 0.5, 0.0), engine_around_share.z);
    return air + engine_sun_seen() * glow;
}

// These stand in `fog.glsl`.
vec2 engine_fog_span(vec3 eye, vec3 way, float far);
float engine_fog_amount(float height, vec3 way, float far);
float engine_fog_of_sky(vec3 way);

// The sky stays free above, and goes into the fog at the horizon.
vec3 engine_sky_fog(vec3 sky, vec3 way) { return engine_fog.w <= 0.0 ? sky : mix(sky, engine_fog_colour(way), engine_fog_of_sky(way)); }
