#ifdef IN_FRAGMENT
#if defined(SHINE_MANY) || defined(RAYS_SHINE_MANY)
#define MANY 1
#endif
#if defined(MANY) || defined(RAYS_SHINE)
#define SHINE 1
#endif
#if defined(RAYS_SHINE) || defined(RAYS_SHINE_MANY)
#define RAYS 1
#endif
// With RAYS the text of `trace.glsl` stands before this, and what it reads comes first.
#ifdef RAYS
#define AT 7
// With several samples the depth may come from half a pixel beside the middle.
#define ASIDE (0.018 + fract(rows[3].w) * length(point) + (screen_occlusion.z > 0.5 ? 1.0 : -point.z) * 1.5 / (screen_projection[0][0] * screen_size.x))
#else
#define AT 0
#define ASIDE 0.018
#endif
layout(set = 0, binding = AT) uniform texture2D depths;
layout(set = 0, binding = AT + 1) uniform texture2D normals;
layout(set = 0, binding = AT + 2) uniform texture2D motions;
layout(set = 0, binding = AT + 3) uniform texture2D old_choices;
layout(set = 0, binding = AT + 4) uniform texture2D old_light;
layout(set = 0, binding = AT + 5) uniform texture2D old_normals;
layout(std140, set = 0, binding = AT + 6) uniform Lamps {
    vec4 settings;
    vec4 lamps[512];
};
layout(location = 0) out vec4 choice;
layout(location = 1) out vec4 light;
layout(location = 2) out vec4 guide;
#ifdef SHINE
#ifdef MANY
layout(set = 0, binding = AT + 7) uniform texture2DMS albedo;
#else
layout(set = 0, binding = AT + 7) uniform texture2D albedo;
#endif
layout(set = 0, binding = AT + 8) uniform texture2D old_shines;
layout(location = 3) out vec4 shine;
#endif

#ifndef RAYS
uint seed;
float random_value() {
    seed ^= seed << 13;
    seed ^= seed >> 17;
    seed ^= seed << 5;
    return float(seed >> 8) * (1.0 / 16777216.0);
}
#endif

vec3 incident(int id, vec3 point, vec3 normal) {
    vec4 lamp = lamps[2 * id];
    vec3 way = lamp.xyz - point;
    float d = max(dot(way, way), 0.0001);
    float reach = lamp.w * lamp.w;
    if (d >= reach) return vec3(0.0);
    float fade = 1.0 - d * d / (reach * reach);
    return lamps[2 * id + 1].rgb * (max(dot(normal, way), 0.0) * inversesqrt(d) * fade * fade / d);
}

float brightness(vec3 value) { return dot(value, vec3(0.2126, 0.7152, 0.0722)); }

#ifdef SHINE
// How a surface throws light back: the brightness of its matt part, the colour of its shine from before and its roughness.
struct Skin { float matt; vec3 base; float rough; };

// The part of the light of a lamp that the surface mirrors to the eye, as a part of the colour of its shine.
vec3 mirrored_light(int id, vec3 point, vec3 normal, vec3 eye, Skin skin, vec3 value) {
    vec3 way = normalize(lamps[2 * id].xyz - point);
    vec3 half_way = normalize(way + eye);
    float to_light = max(dot(normal, way), 0.0001), to_eye = max(dot(normal, eye), 0.0001), to_half = max(dot(normal, half_way), 0.0);
    float square = skin.rough * skin.rough;
    square *= square;
    float under = to_half * to_half * (square - 1.0) + 1.0;
    float spread = square / (under * under) * 0.5 / max(to_light * sqrt(square + (1.0 - square) * to_eye * to_eye) + to_eye * sqrt(square + (1.0 - square) * to_light * to_light), 0.000001);
    return value * spread * (skin.base + (1.0 - skin.base) * pow(clamp(1.0 - dot(eye, half_way), 0.0, 1.0), 5.0)) / skin.base;
}

// A lamp counts as much as the eye sees of its light.
#define WORTH(id, value) (brightness(value) * skin.matt + brightness(mirrored_light(id, point, normal, eye, skin, value) * skin.base))
#else
#define WORTH(id, value) brightness(value)
#endif

#ifdef RAYS
// Rays also meet what the camera does not see. The lamp is a small ball.
float visible(vec3 start, vec4 lamp) {
    if (lamp.w <= 0.0) return 1.0;
    vec3 to = lamp.xyz - start;
    float turn = random_value() * 6.2831853, height = random_value() * 2.0 - 1.0;
    to += vec3(vec2(cos(turn), sin(turn)) * sqrt(1.0 - height * height), height) * 0.05;
    float away = length(to);
    return away <= 0.1 ? 1.0 : visibility((screen_world * vec4(start, 1.0)).xyz, mat3(screen_world) * (to / away), away - 0.1);
}
#else
// Only the front surface is known. Stop when the ray leaves the picture.
float visible(vec3 start, vec4 lamp) {
    if (lamp.w <= 0.0) return 1.0;
    float offset = random_value();
    for (int i = 0; i < 16; ++i) {
        vec3 p = mix(start, lamp.xyz, (float(i) + offset) / 16.0);
        vec4 clip = screen_projection * vec4(p, 1.0);
        if (clip.w <= 0.0 || any(greaterThanEqual(abs(clip.xy), vec2(clip.w)))) break;
        vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
        float z = texelFetch(depths, ivec2(uv * screen_size.xy), 0).r;
        float gap = screen_place(uv, z).z - p.z;
        if (z > 0.0 && gap > 0.015 && gap < 0.32) return 0.0;
    }
    return 1.0;
}
#endif

#ifdef RAYS
// How many neighbours a pixel asks for the lamp that they chose on the last picture, and from how far away.
const int NEIGHBOURS = 3;
const float NEIGHBOURHOOD = 0.015;
#endif

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    float depth = texelFetch(depths, pixel, 0).r;
    choice = vec4(0.0);
    light = vec4(0.0);
    guide = vec4(0.0);
#ifdef SHINE
    shine = vec4(0.0);
#endif
    if (depth <= 0.0) return;
    vec2 uv = gl_FragCoord.xy / screen_size.xy;
    vec3 point = screen_place(uv, depth);
    vec3 normal = normalize(texelFetch(normals, pixel, 0).xyz * 2.0 - 1.0);
    vec3 world_normal = mat3(screen_world) * normal;
    guide = vec4(world_normal * 0.5 + 0.5, 1.0);
#ifdef SHINE
    vec4 kept = texelFetch(albedo, pixel, 0);
    guide.a = texelFetch(normals, pixel, 0).a;
    Skin skin = Skin(kept.a > 0.0 ? max(brightness(kept.rgb), 0.05) : 0.05, kept.a > 0.0 ? vec3(0.04) : max(kept.rgb, vec3(0.04)), max(guide.a, 0.14));
    vec3 eye = screen_occlusion.z > 0.5 ? vec3(0.0, 0.0, 1.0) : -normalize(point);
    vec4 old_shine = vec4(0.0);
#endif
    seed = (uint(pixel.x) * 73856093u ^ uint(pixel.y) * 19349663u ^ uint(settings.y) * 83492791u) | 1u;
    vec2 previous = uv - texelFetch(motions, pixel, 0).xy;
    vec4 history = vec4(0.0);
    vec4 old = vec4(0.0);
#ifdef RAYS
    vec4 beside[NEIGHBOURS] = vec4[NEIGHBOURS](vec4(0.0), vec4(0.0), vec4(0.0));
#endif
    if (settings.z > 0.0 && all(greaterThanEqual(previous, vec2(0.0))) && all(lessThan(previous, vec2(1.0)))) {
        ivec2 at = ivec2(previous * screen_size.xy);
        vec4 prior = texelFetch(old_choices, at, 0);
        vec3 axis = texelFetch(old_normals, at, 0).xyz * 2.0 - 1.0;
        vec4 before = screen_before * (screen_world * vec4(point, 1.0));
        if (before.w > 0.0 && abs(prior.w - before.z / before.w) < prior.w * 0.025 && dot(axis, world_normal) > 0.94) {
            history = texelFetch(old_light, at, 0);
#ifdef SHINE
            old_shine = texelFetch(old_shines, at, 0);
#endif
            old = prior;
        }
#ifdef RAYS
        for (int i = 0; i < NEIGHBOURS && before.w > 0.0; ++i) {
            float turn = 6.2831853 * random_value();
            vec2 there = previous * screen_size.xy + vec2(cos(turn), sin(turn)) * (sqrt(random_value()) * NEIGHBOURHOOD * screen_size.y + 1.0);
            if (any(lessThan(there, vec2(0.0))) || any(greaterThanEqual(there, screen_size.xy))) continue;
            prior = texelFetch(old_choices, ivec2(there), 0);
            axis = texelFetch(old_normals, ivec2(there), 0).xyz * 2.0 - 1.0;
            if (abs(prior.w - before.z / before.w) < prior.w * 0.05 && dot(axis, world_normal) > 0.9) beside[i] = prior;
        }
#endif
    }

    // Store the lamp index, normalised weight, number represented and depth.
    float total = 0.0;
    float count = 8.0;
    int winner = 0;
    vec3 selected = vec3(0.0);
    for (int i = 0; i < 8; ++i) {
        int id = int(random_value() * settings.x);
        vec3 value = incident(id, point, normal);
        float weight = WORTH(id, value) * settings.x;
        total += weight;
        if (random_value() * total < weight) { winner = id; selected = value; }
    }
    if (old.y > 0.0 && old.x < settings.x) {
        vec3 value = incident(int(old.x), point, normal);
        float represented = min(old.z, 32.0);
        float weight = WORTH(int(old.x), value) * old.y * represented;
        if (weight > 0.0) {
            total += weight;
            count += represented;
            if (random_value() * total < weight) { winner = int(old.x); selected = value; }
        }
    }
#ifdef RAYS
    // What a neighbour found counts here too: its lamp, weighed anew for this place.
    for (int i = 0; i < NEIGHBOURS; ++i) {
        if (beside[i].y <= 0.0 || beside[i].x >= settings.x) continue;
        int id = int(beside[i].x);
        if (brightness(lamps[2 * id + 1].rgb) <= 0.0) continue;
        vec3 value = incident(id, point, normal);
        float represented = min(beside[i].z, 16.0);
        float weight = WORTH(id, value) * beside[i].y * represented;
        total += weight;
        count += represented;
        if (weight > 0.0 && random_value() * total < weight) { winner = id; selected = value; }
    }
#endif
    float scale = total / max(count * WORTH(winner, selected), 1e-10);
    choice = vec4(float(winner), min(scale, 65000.0), count, depth);
    vec3 fresh = selected * scale;
    float open = total > 0.0 ? visible(point + normal * ASIDE, lamps[2 * winner]) : 1.0;
    fresh *= open;
    float frames = min(history.a + 1.0, 12.0);
    light = vec4(mix(only_finite(history.rgb), min(only_finite(fresh), vec3(65000.0)), 1.0 / frames), frames);
#ifdef SHINE
    // The shine of a smooth surface goes with the eye, so it keeps fewer pictures.
    fresh = total > 0.0 ? mirrored_light(winner, point, normal, eye, skin, selected) * scale * open : vec3(0.0);
    frames = min(old_shine.a + 1.0, mix(4.0, 12.0, clamp(guide.a * 2.0, 0.0, 1.0)));
    shine = vec4(mix(only_finite(old_shine.rgb), min(only_finite(fresh), vec3(65000.0)), 1.0 / frames), frames);
#endif
}
#endif
