#ifdef IN_FRAGMENT
layout(location = 0) out vec4 painted;

#ifdef SHADE
// How the clouds lie before the sun: how far along its way they begin and end, and how much of the light they take.
void main() {
    vec2 pixel = gl_FragCoord.xy - ENGINE_SHADE.xy;
    float wide = ENGINE_SHADE_NEAR;
    if (pixel.x >= ENGINE_SHADE.z) { pixel.x -= ENGINE_SHADE.z; wide = ENGINE_SHADE_FAR; }
    vec2 at = ((pixel - 0.5) / (ENGINE_SHADE.z - 1.0) - 0.5) * wide - vec2(engine_shade_right.w, engine_shade_ahead.w);
    vec3 from = engine_shade_right.xyz * at.x + engine_shade_ahead.xyz * at.y;
    float height = cloud_height(from), half_way = (cloud_eye.x + cloud_eye.y) * dot(engine_air_up.xyz, engine_air_sun.xyz);
    float start = cloud_meets(height, half_way, cloud_room.y).y, end = cloud_meets(height, half_way, cloud_room.x).y;
    float first = start, last = end, sum = 0.0, other;
    // A low sun shines a long way through the clouds. Each pixel begins at another place, or all looks lie in layers.
    float steps = clamp(ceil((start - end) / 250.0), 16.0, 96.0), metres = (start - end) / steps;
    float shift = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    if (metres > 0.0) for (float i = 0.0; i < steps; i += 1.0) {
        float at = start - (i + shift) * metres;
        vec3 there = from + engine_air_sun.xyz * at;
        float lost = cloud_thick(there, cloud_height(there), 0.5, other) * cloud_room.z * metres;
        if (lost <= 0.0) continue;
        if (sum == 0.0) first = at + metres * 0.5;
        last = at - metres * 0.5;
        sum += lost;
    }
    float eye = dot(cloud_place.xyz, engine_air_sun.xyz);
    painted = vec4((first + eye) * 0.001, (last + eye) * 0.001, min(sum, 4.0), 1.0);
}
#endif

#ifdef PROBE
#ifdef MANY
#define picture2D texture2DMS
#else
#define picture2D texture2D
#endif
// What stands before the clouds in the six pictures that a probe took, in the order of `WAYS`.
layout(set = 0, binding = 6) uniform picture2D right;
layout(set = 0, binding = 7) uniform picture2D left;
layout(set = 0, binding = 8) uniform picture2D above;
layout(set = 0, binding = 9) uniform picture2D below;
layout(set = 0, binding = 10) uniform picture2D back;
layout(set = 0, binding = 11) uniform picture2D ahead;
layout(std140, set = 0, binding = 12) uniform Faces { mat4 views[6]; };

float probe_far(vec3 way) {
    vec3 far = abs(way);
    int face = far.x >= far.y && far.x >= far.z ? (way.x > 0.0 ? 0 : 1) : far.y >= far.z ? (way.y > 0.0 ? 2 : 3) : (way.z > 0.0 ? 4 : 5);
    vec4 clip = views[face] * vec4(way, 1.0);
    ivec2 at = clamp(ivec2((vec2(clip.x, -clip.y) / clip.w * 0.5 + 0.5) * 256.0), ivec2(0), ivec2(255));
    float depth = face == 0 ? texelFetch(right, at, 0).r : face == 1 ? texelFetch(left, at, 0).r : face == 2 ? texelFetch(above, at, 0).r : face == 3 ? texelFetch(below, at, 0).r : face == 4 ? texelFetch(back, at, 0).r : texelFetch(ahead, at, 0).r;
    return depth <= 0.0 ? 1e9 : views[face][3][2] / max(depth * clip.w + views[face][3][2] - clip.z, 1e-9);
}
#endif

#if defined(ROUND) || defined(PROBE)
// The clouds of the picture of the surroundings, over its sky.
void main() {
    float middle;
    vec3 way = engine_way_at(gl_FragCoord.xy, 512.0);
#ifdef PROBE
    float far = probe_far(way);
#else
    float far = 1e9;
#endif
    vec4 seen = cloud_look(way, far, 24.0, 0.5, middle);
    painted = vec4(min(seen.rgb, vec3(100.0)), 1.0 - seen.a);
}
#endif

#ifdef LOOK
layout(set = 0, binding = 7) uniform texture2D depths;
layout(set = 0, binding = 8) uniform texture2D old_light;
layout(set = 0, binding = 9) uniform texture2D old_facts;
// How far away the clouds are and what stands behind them, in kilometres, and how many pictures are in the light.
layout(location = 1) out vec4 facts;

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy) * 2;
    float depth = texelFetch(depths, min(pixel, ivec2(screen_size.xy) - 1), 0).r;
    vec2 uv = (vec2(pixel) + 0.5) / screen_size.xy;
    vec3 seen = screen_place(uv, max(depth, 0.00000001));
    float far = depth <= 0.0 ? 1e9 : length(seen);
    vec3 way = normalize(mat3(screen_world) * seen);
    float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))) + cloud_eye.w * 0.618034);
    float middle;
    painted = cloud_look(way, far, cloud_eye.z, noise, middle);
    painted.rgb = only_finite(painted.rgb);
    float behind = min(far * 0.001, 60000.0);
    facts = vec4(middle * 0.001, behind, 1.0, 1.0);
    if (cloud_above.w < 0.5) return;
    // Without clouds the place where they would be counts.
    float there = middle > 0.0 ? middle : min(far, 20000.0);
    vec4 before = screen_before * vec4(cloud_place.xyz + way * there - cloud_drift.xyz, 1.0);
    vec2 old = before.xy / before.w * 0.5 + 0.5;
    if (before.w <= 0.0 || any(lessThan(old, vec2(0.0))) || any(greaterThan(old, vec2(1.0)))) return;
    vec4 kept_facts = texelFetch(old_facts, clamp(ivec2(floor(old * screen_size.xy * 0.5 + 0.25)), ivec2(0), textureSize(old_facts, 0) - 1), 0);
    float least = min(kept_facts.y, behind);
    if (least < 150.0 && abs(kept_facts.y - behind) > 0.1 * least + 0.002) return;
    vec4 kept = textureLod(sampler2D(old_light, engine_tint_sampler), ((old * screen_size.xy - 0.5) * 0.5 + 0.5) / vec2(textureSize(old_light, 0)), 0.0);
    facts.z = min(kept_facts.z + 1.0, middle > 0.0 && middle < 300.0 ? 6.0 : 16.0);
    painted = mix(kept, painted, 1.0 / facts.z);
}
#endif
#endif
