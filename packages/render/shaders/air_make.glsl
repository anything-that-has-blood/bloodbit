#ifdef IN_FRAGMENT
// Paints the pictures of the air: `THROUGH` is the light that comes through all of it, `AGAIN` the light that is scattered more than once, and `SHEET` what the looks read.
layout(location = 0) out vec4 painted;
layout(std140, set = 0, binding = 0) uniform Numbers {
    // The radius of the planet and that of the end of its air, the height of the eye, the farthest distance.
    vec4 planet;
    // What the clean air and the haze scatter in a kilometre, and how much less with each kilometre up.
    vec4 clean;
    vec4 haze;
    // What the haze and the ozone swallow. Then how far ahead the haze throws the light, and the cosine of the sun to the zenith.
    vec4 haze_lost;
    vec4 ozone;
    // The colour of the land below, and the light of the sun outside of the air.
    vec4 land;
    vec4 sun_light;
};
#ifndef THROUGH
layout(set = 0, binding = 1) uniform sampler smooth_sampler;
layout(set = 0, binding = 2) uniform texture2D through_map;
#endif
#ifdef SHEET
layout(set = 0, binding = 3) uniform texture2D again_map;
#endif

const float AIR_PI = 3.14159265359;

struct Medium { vec3 clean; vec3 haze; vec3 lost; };

Medium medium_at(float height) {
    float high = max(height, 0.0);
    Medium found;
    found.clean = clean.rgb * exp(-high * clean.w);
    found.haze = haze.rgb * exp(-high * haze.w);
    found.lost = found.clean + found.haze + haze_lost.rgb * exp(-high * haze.w) + ozone.rgb * max(0.0, 1.0 - abs(high - 25.0) / 15.0);
    return found;
}

// How far it is from a height to a ball that stands so high over the sea, -1 for never. `inner`: the first time, for the ground.
// Written so that a height of a metre is not lost in a radius of 6,000 km.
float to_ball(float height, float rise, float ball, bool inner) {
    float half_way = (planet.x + height) * rise, more = (height - ball) * (2.0 * planet.x + height + ball);
    float under = half_way * half_way - more;
    if (under < 0.0) return -1.0;
    float root = sqrt(under);
    float far = inner ? (half_way < 0.0 ? more / (-half_way + root) : -1.0) : (half_way > 0.0 ? -more / (half_way + root) : -half_way + root);
    return far < 0.0 ? -1.0 : far;
}

// Where the steps of a way lie: close together at its lowest place, where the air is thick.
float step_at(float share, float lowest, float whole) {
    float turn = sqrt(lowest) / (sqrt(lowest) + sqrt(whole - lowest) + 0.0000001);
    if (share < turn) { float left = 1.0 - share / turn; return lowest * (1.0 - left * left); }
    float right = (share - turn) / max(1.0 - turn, 0.0000001);
    return lowest + (whole - lowest) * right * right;
}

vec3 depth_along(float height, float rise, float whole, int steps) {
    float lowest = clamp(-(planet.x + height) * rise, 0.0, whole);
    vec3 sum = vec3(0.0);
    float last = 0.0;
    for (int i = 0; i < steps; i++) {
        float next = step_at((float(i) + 1.0) / float(steps), lowest, whole);
        sum += medium_at(engine_air_height(height, planet.x, rise, (last + next) * 0.5)).lost * (next - last);
        last = next;
    }
    return sum;
}

#ifndef THROUGH
// The light of a far sun through all the air, and none behind the planet. The rim of the planet takes the disc bit by bit.
vec3 sun_at(float height, float rise) {
    float from = planet.x + max(height, 0.0);
    float top = sqrt(planet.y * planet.y - planet.x * planet.x);
    float above = sqrt(max(height, 0.0) * (2.0 * planet.x + max(height, 0.0)));
    float edge = -above / from;
    float far = max(to_ball(max(height, 0.0), max(rise, edge), planet.y - planet.x, false), 0.0);
    float least = planet.y - from, most = above + top;
    vec2 at = vec2((far - least) / max(most - least, 0.0001), above / top);
    vec3 light = textureLod(sampler2D(through_map, smooth_sampler), (at * vec2(255.0, 63.0) + 0.5) / vec2(256.0, 64.0), 0.0).rgb;
    return light * smoothstep(-0.0047, 0.0047, rise - edge);
}

#ifdef SHEET
vec3 again_at(float height, float rise) {
    vec2 at = clamp(vec2(rise * 0.5 + 0.5, height / (planet.y - planet.x)), 0.0, 1.0);
    return textureLod(sampler2D(again_map, smooth_sampler), (at * 31.0 + 0.5) / 32.0, 0.0).rgb;
}

// How much light a way brings and how much of it the air lets through. `ahead`: the cosine between the way and the sun.
struct Seen { vec3 light; vec3 through; };

Seen look(float height, float rise, float whole, float sun_rise, float ahead, int steps) {
    float lowest = clamp(-(planet.x + height) * rise, 0.0, whole);
    float bent = haze_lost.w;
    float clean_part = 0.0596831037 * (1.0 + ahead * ahead);
    float haze_part = 0.1193662073 * (1.0 - bent * bent) * (1.0 + ahead * ahead) / ((2.0 + bent * bent) * pow(max(1.0 + bent * bent - 2.0 * bent * ahead, 0.0001), 1.5));
    Seen seen = Seen(vec3(0.0), vec3(1.0));
    float last = 0.0;
    for (int i = 0; i < steps; i++) {
        float next = step_at((float(i) + 1.0) / float(steps), lowest, whole);
        float at = (last + next) * 0.5;
        float high = engine_air_height(height, planet.x, rise, at);
        float over = clamp(((planet.x + height) * sun_rise + at * ahead) / (planet.x + high), -1.0, 1.0);
        Medium here = medium_at(high);
        vec3 scattered = sun_at(high, over) * (here.clean * clean_part + here.haze * haze_part) + again_at(high, over) * (here.clean + here.haze);
        vec3 passed = exp(-here.lost * (next - last));
        seen.light += seen.through * scattered * (1.0 - passed) / max(here.lost, vec3(0.00000001));
        seen.through *= passed;
        last = next;
    }
    return seen;
}
#endif

// Light that the land throws back to the end of a way.
vec3 land_light(float height, float rise, float far, float sun_rise, float along) {
    float over = clamp(((planet.x + height) * sun_rise + far * along) / planet.x, -1.0, 1.0);
    return land.rgb * sun_at(0.0, over) * max(over, 0.0) / AIR_PI;
}
#endif

#ifdef THROUGH
void main() {
    vec2 at = (gl_FragCoord.xy - 0.5) / vec2(255.0, 63.0);
    float top = sqrt(planet.y * planet.y - planet.x * planet.x);
    float above = at.y * top;
    float from = sqrt(planet.x * planet.x + above * above);
    float height = above * above / (from + planet.x);
    float least = planet.y - from, most = above + top;
    float far = least + at.x * (most - least);
    float rise = far < 0.0001 ? 1.0 : clamp((top * top - above * above - far * far) / (2.0 * from * far), -1.0, 1.0);
    painted = vec4(exp(-depth_along(height, rise, far, 48)), 1.0);
}
#endif

#ifdef AGAIN
// The light of the sun that comes to a place after two and more scatterings, when each place around gets as much as this one.
void main() {
    vec2 at = (gl_FragCoord.xy - 0.5) / 31.0;
    float sun_rise = at.x * 2.0 - 1.0;
    float height = clamp(at.y * (planet.y - planet.x), 0.001, planet.y - planet.x - 0.001);
    float from = planet.x + height;
    vec3 sun = vec3(sqrt(max(1.0 - sun_rise * sun_rise, 0.0)), sun_rise, 0.0);
    vec3 light = vec3(0.0), share = vec3(0.0);
    const int MANY = 8;
    for (int i = 0; i < MANY; i++) for (int k = 0; k < MANY; k++) {
        float rise = 1.0 - 2.0 * (float(i) + 0.5) / float(MANY);
        float turn = AIR_PI * (float(k) + 0.5) / float(MANY);
        vec3 way = vec3(sqrt(1.0 - rise * rise) * cos(turn), rise, sqrt(1.0 - rise * rise) * sin(turn));
        float ground = to_ball(height, rise, 0.0, true);
        float far = ground > 0.0 ? ground : max(to_ball(height, rise, planet.y - planet.x, false), 0.0);
        // Even light to all sides, but the sun stands where it stands.
        float along = dot(way, sun);
        float lowest = clamp(-from * rise, 0.0, far);
        vec3 through = vec3(1.0);
        float last = 0.0;
        for (int step = 0; step < 24; step++) {
            float next = step_at((float(step) + 1.0) / 24.0, lowest, far);
            float middle = (last + next) * 0.5;
            float high = engine_air_height(height, planet.x, rise, middle);
            float over = clamp((from * sun_rise + middle * along) / (planet.x + high), -1.0, 1.0);
            Medium here = medium_at(high);
            vec3 passed = exp(-here.lost * (next - last));
            vec3 whole_step = through * (here.clean + here.haze) * (1.0 - passed) / max(here.lost, vec3(0.00000001));
            light += sun_at(high, over) * whole_step * 0.0795774715;
            share += whole_step;
            through *= passed;
            last = next;
        }
        if (ground > 0.0) light += through * land_light(height, rise, ground, sun_rise, along);
    }
    light /= float(MANY * MANY);
    share /= float(MANY * MANY);
    painted = vec4(light / (1.0 - share), 1.0);
}
#endif

#ifdef SHEET
bool lies_in(vec2 pixel, vec4 part) { return pixel.x >= part.x && pixel.y >= part.y && pixel.x < part.x + part.z && pixel.y < part.y + part.w; }

// The cosine between a way and the sun, from the picture of ways of `engine_air_side`.
float beside_sun(float side, float rise, float sun_rise) {
    return clamp(rise * sun_rise + sqrt(max((1.0 - rise * rise) * (1.0 - sun_rise * sun_rise), 0.0)) * (1.0 - 2.0 * side * side), -1.0, 1.0);
}

// From above the air a way ends at the ground, or the thick air below it would count.
float before_ground(float far, float height, float rise, float start) {
    float ground = start > 0.0 ? to_ball(height, rise, 0.0, true) : -1.0;
    return ground > 0.0 ? min(far, ground) : far;
}

void main() {
    vec2 pixel = gl_FragCoord.xy;
    float height = planet.z, farthest = planet.w, sun_rise = ozone.w;
    float horizon = engine_air_horizon(height, planet.x);
    painted = vec4(0.0, 0.0, 0.0, 1.0);
    if (lies_in(pixel, ENGINE_AIR_SUN)) {
        vec2 at = (pixel - ENGINE_AIR_SUN.xy - 0.5) / 63.0;
        float wide = max(farthest / planet.x, 0.02);
        painted.rgb = sun_at(at.x * at.x * ENGINE_AIR_HIGH, clamp(sun_rise + (at.y * 2.0 - 1.0) * wide, -1.0, 1.0));
        return;
    }
    // Above the air the eye goes to where it begins.
    if (lies_in(pixel, ENGINE_AIR_SKY)) {
        vec2 at = pixel - ENGINE_AIR_SKY.xy;
        float angle = engine_air_angle(at.y, horizon, ENGINE_AIR_SKY.w, true);
        float rise = sin(angle), side = (at.x - 0.5) / (ENGINE_AIR_SKY.z - 1.0);
        float ahead = beside_sun(side, rise, sun_rise);
        float from = planet.x + height, start = 0.0;
        if (from > planet.y) {
            start = to_ball(height, rise, planet.y - planet.x, true);
            if (start < 0.0) return;
        }
        float eye = engine_air_height(height, planet.x, rise, start), there = planet.x + eye;
        float own_rise = (from * rise + start) / there, own_sun = (from * sun_rise + start * ahead) / there;
        bool falls = at.y < ENGINE_AIR_SKY.w * 0.5;
        float ground = falls ? to_ball(eye, own_rise, 0.0, true) : -1.0;
        if (falls && ground < 0.0) ground = max(-there * own_rise, 0.0);
        float far = falls ? ground : to_ball(eye, own_rise, planet.y - planet.x, false);
        Seen seen = look(eye, own_rise, max(far, 0.0), own_sun, ahead, 48);
        if (falls) seen.light += seen.through * land_light(eye, own_rise, far, own_sun, ahead);
        painted = vec4(seen.light * sun_light.rgb, falls ? 0.0 : dot(seen.through, vec3(0.333333)));
        return;
    }
    if (lies_in(pixel, ENGINE_AIR_DEPTH)) {
        vec2 at = pixel - ENGINE_AIR_DEPTH.xy;
        float share = (at.x - 0.5) / (ENGINE_AIR_DEPTH.z - 1.0);
        float rise = sin(engine_air_angle(at.y, horizon, ENGINE_AIR_DEPTH.w, false));
        float start = engine_air_enter(height, planet.x, rise), eye = engine_air_height(height, planet.x, rise, start);
        float own_rise = ((planet.x + height) * rise + start) / (planet.x + eye), far = max(share * share * engine_air_long(farthest, height, planet.x), 0.00001);
        painted.rgb = depth_along(eye, own_rise, before_ground(far, eye, own_rise, start), 32) / far;
        return;
    }
    vec2 at = pixel - ENGINE_AIR_BEFORE.xy;
    if (at.y < 0.0) return;
    vec2 tile = floor(at / ENGINE_AIR_BEFORE.zw);
    at -= tile * ENGINE_AIR_BEFORE.zw;
    float share = (tile.x + tile.y * 8.0 + 1.0) / ENGINE_AIR_SLICES;
    float rise = sin(engine_air_angle(at.y, horizon, ENGINE_AIR_BEFORE.w, false));
    float ahead = beside_sun((at.x - 0.5) / (ENGINE_AIR_BEFORE.z - 1.0), rise, sun_rise);
    float far = share * share * engine_air_long(farthest, height, planet.x);
    float start = engine_air_enter(height, planet.x, rise), eye = engine_air_height(height, planet.x, rise, start), there = planet.x + eye;
    float own_rise = ((planet.x + height) * rise + start) / there;
    Seen seen = look(eye, own_rise, before_ground(far, eye, own_rise, start), ((planet.x + height) * sun_rise + start * ahead) / there, ahead, 32);
    painted = vec4(seen.light * sun_light.rgb, 1.0);
}
#endif
#endif
