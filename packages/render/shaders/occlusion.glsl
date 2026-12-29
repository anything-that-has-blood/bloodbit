#ifdef IN_FRAGMENT
// How much of the sky a place sees between the things around it, at half the size. The method is GTAO
// (Jimenez, Wu, Pesce, Jarabo: Practical Realtime Strategies for Accurate Indirect Occlusion, 2016).
layout(set = 0, binding = 0) uniform texture2D depths;
layout(set = 0, binding = 1) uniform texture2D normals;
layout(location = 0) out vec4 painted;

const float HALF_TURN = 3.14159265;
const int SLICES = 3;

vec3 place_at(ivec2 pixel) { return screen_place((vec2(pixel) + 0.5) / screen_size.xy, texelFetch(depths, pixel, 0).r); }

float hemisphere(vec3 place, vec3 normal, float turn) {
    vec3 side = normalize(cross(abs(normal.y) > 0.9 ? vec3(1,0,0) : vec3(0,1,0), normal));
    vec3 up = cross(normal, side);
    float dark = 0.0;
    for (int i = 0; i < min(int(screen_kernel.x), 64); i++) {
        float r = (float(i) + 0.5) / screen_kernel.x;
        float angle = float(i) * 2.39996323 + turn * 6.2831853;
        vec3 way = sqrt(r) * (cos(angle) * side + sin(angle) * up) + sqrt(1.0 - r) * normal;
        float radius = 0.08 + 0.92 * fract(float(i) * 0.75487766 + turn);
        vec3 sample_at = place + way * (screen_occlusion.x * radius);
        vec4 clip = screen_projection * vec4(sample_at, 1.0);
        if (clip.w <= 0.0) continue;
        vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
        if (any(lessThan(uv, vec2(0))) || any(greaterThanEqual(uv, vec2(1)))) continue;
        vec3 hit = place_at(ivec2(uv * screen_size.xy));
        if (hit.z > sample_at.z + 0.005 && dot(hit - place, normal) > 0.005)
            dark += 1.0 - smoothstep(screen_occlusion.x * 0.5, screen_occlusion.x, length(hit - place));
    }
    return 1.0 - dark / screen_kernel.x;
}
// How steeply the things around a place stand over it, as in ASSAO (Filip Strugar, Intel, 2016): only the near ones count, so places that touch stay milder than with GTAO.
float drawn(ivec2 pixel, vec3 place, vec3 normal, float reach, float turn, float push_) {
    float fade = screen_drawn.z > screen_drawn.y ? clamp((screen_drawn.z + place.z) / (screen_drawn.z - screen_drawn.y), 0.0, 1.0) : 1.0;
    if (fade <= 0.0) return 1.0;
    int count = clamp(int(screen_kernel.x), 4, 64) / 2;
    float dark = 0.0, weights = 0.0;
    for (int i = 0; i < count; i++) {
        float angle = float(i) * 2.39996323 + turn * 6.2831853;
        vec2 off = vec2(cos(angle), sin(angle)) * (float(i) + push_ + 0.25) / float(count) * reach * 0.85;
        for (int side = 0; side < 2; side++) {
            ivec2 there = pixel + ivec2(round(side == 0 ? off : -off));
            if (there == pixel || any(lessThan(there, ivec2(0))) || any(greaterThanEqual(there, ivec2(screen_size.xy)))) continue;
            vec3 to = place_at(there) - place;
            float away = length(to) / screen_occlusion.x;
            // What stands far before the place hides little of it: no dark rims around near things.
            float weight = 0.4 + 0.6 * clamp(2.0 - max(to.z, 0.0) / screen_occlusion.x, 0.0, 1.0);
            dark += weight * max(dot(normal, normalize(to)) - 0.06, 0.0) * max(1.0 - away * away, 0.0);
            weights += weight;
        }
    }
    if (weights <= 0.0) return 1.0;
    return pow(1.0 - min(screen_occlusion.y * dark / weights, 0.98) * fade, screen_drawn.x);
}

void main() {
    ivec2 last = ivec2(screen_size.xy) - 1;
    ivec2 pixel = min(ivec2(gl_FragCoord.xy) * 2, last);
    float depth = texelFetch(depths, pixel, 0).r;
    if (depth <= 0.0) { painted = vec4(1.0); return; }
    vec3 place = place_at(pixel);
    vec3 normal = normalize(texelFetch(normals, pixel, 0).xyz * 2.0 - 1.0);
    vec3 eye = screen_occlusion.z > 0.5 ? vec3(0.0, 0.0, 1.0) : -normalize(place);
    // A mesh turned inside out has normals that look away from the eye, and round things have some at their rim.
    float faces = dot(normal, eye);
    if (faces < -0.2) normal = -normal; else normal -= eye * min(2.0 * faces, 0.0);
    // How many pixels the radius is here.
    float reach = screen_occlusion.x * screen_projection[0][0] * 0.5 * screen_size.x / (screen_occlusion.z > 0.5 ? 1.0 : max(-place.z, 0.01));
    if (reach < 1.0) { painted = vec4(1.0); return; }
    reach = min(reach, screen_size.y * 0.25);
    // A pattern of 4 x 4 pixels, which the next pass smooths away.
    ivec2 cell = ivec2(gl_FragCoord.xy) & 3;
    float turn = float((((cell.x + cell.y) & 3) << 2) + (cell.x & 3)) / 16.0;
    float push_ = float((cell.y - cell.x) & 3) / 4.0;
    if (screen_kernel.y > 1.5) { painted = vec4(drawn(pixel, place, normal, reach, turn, push_)); return; }
    if (screen_kernel.y > 0.5) { painted = vec4(hemisphere(place, normal, turn)); return; }
    int steps = clamp(int(screen_kernel.x + 3.0) / 6, 1, 64);
    float light = 0.0;
    for (int slice = 0; slice < SLICES; slice++) {
        float angle = (float(slice) + turn) * HALF_TURN / float(SLICES);
        vec2 way = vec2(cos(angle), sin(angle));
        // The picture goes down where the camera goes up.
        vec3 flat_way = vec3(way.x, -way.y, 0.0);
        vec3 along = flat_way - eye * dot(flat_way, eye);
        vec3 axis = normalize(cross(flat_way, eye));
        vec3 bent = normal - axis * dot(normal, axis);
        float bent_length = max(length(bent), 0.0001);
        float tilt = sign(dot(along, bent)) * acos(clamp(dot(bent, eye) / bent_length, -1.0, 1.0));
        vec2 horizon = vec2(-1.0);
        for (int side = 0; side < 2; side++) {
            float highest = cos(tilt + (side == 0 ? -0.5 : 0.5) * HALF_TURN);
            float lowest = highest;
            for (int i = 0; i < steps; i++) {
                float part = (float(i) + push_) / float(steps);
                ivec2 there = pixel + ivec2(round(way * (side == 0 ? -1.0 : 1.0) * (part * part * reach + 1.5)));
                // Nobody knows what stands beside the picture.
                if (any(lessThan(there, ivec2(0))) || any(greaterThan(there, last))) break;
                vec3 to = place_at(there) - place;
                float away = length(to);
                float fades = clamp(2.0 - 2.0 * away / screen_occlusion.x, 0.0, 1.0);
                highest = max(highest, mix(lowest, dot(to / max(away, 0.0001), eye), fades));
            }
            horizon[side] = highest;
        }
        float a = tilt + max(-acos(horizon.x) - tilt, -0.5 * HALF_TURN);
        float b = tilt + min(acos(horizon.y) - tilt, 0.5 * HALF_TURN);
        light += bent_length * 0.25 * (cos(tilt) * 2.0 + 2.0 * a * sin(tilt) - cos(2.0 * a - tilt) + 2.0 * b * sin(tilt) - cos(2.0 * b - tilt));
    }
    painted = vec4(clamp(light / float(SLICES), 0.0, 1.0));
}
#endif
