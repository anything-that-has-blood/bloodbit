// The lattice of `lattice.blood`: probes in the world that know the light which comes to them, and how far they see.
// Two rows for each level: its low corner with the metres between two probes, and where that corner is on the pictures. Then the probes of this picture, two rows each, and whether each probe knows something: 0.5 when it learns its first light in this picture.
layout(std430, set = 0, binding = LATTICE) readonly buffer Lattice { vec4 lattice[]; };

const ivec3 LATTICE_SIDES = ivec3(16, 8, 16);
const int LATTICE_LEVELS = 3;
const int LATTICE_FRESH = 8;
const int LATTICE_KNOWN = LATTICE_FRESH + 2 * 128;
const int LATTICE_WAYS = 64;
const float LATTICE_LIGHT_SIDE = 8.0;
const float LATTICE_DEPTH_SIDE = 12.0;

// The tile of a probe.
ivec2 lattice_tile(int probe) { return ivec2(probe & 127, probe >> 7); }

vec3 lattice_unfolded(vec2 f) {
    vec3 n = vec3(f, 1.0 - abs(f.x) - abs(f.y));
    float back = max(-n.z, 0.0);
    n.xy += vec2(n.x >= 0.0 ? -back : back, n.y >= 0.0 ? -back : back);
    return normalize(n);
}

// Ways that are even over the ball, turned in another way for each `turn`.
vec3 lattice_way(int i, float turn) {
    float z = 1.0 - (2.0 * float(i) + 1.0) / float(LATTICE_WAYS);
    float angle = 2.399963 * float(i);
    vec3 way = vec3(vec2(cos(angle), sin(angle)) * sqrt(1.0 - z * z), z);
    vec3 chance = fract(turn * vec3(0.8191725, 0.6710436, 0.5497005));
    vec3 axis = vec3(vec2(cos(6.2831853 * chance.x), sin(6.2831853 * chance.x)) * sqrt(max(0.0, 1.0 - (2.0 * chance.y - 1.0) * (2.0 * chance.y - 1.0))), 2.0 * chance.y - 1.0);
    float c = cos(6.2831853 * chance.z), s = sin(6.2831853 * chance.z);
    return way * c + cross(axis, way) * s + axis * dot(axis, way) * (1.0 - c);
}

#ifdef LATTICE_LIGHT
layout(set = 0, binding = LATTICE_LIGHT) uniform texture2D lattice_lights;
layout(set = 0, binding = LATTICE_DEPTH) uniform texture2D lattice_depths;
#ifdef LATTICE_SMOOTH
layout(set = 0, binding = LATTICE_SMOOTH) uniform sampler lattice_smooth;
#else
#define lattice_smooth tiled
#endif
// The rays of a picture come before the first light of its new probes.
#ifdef HYBRID
#define LATTICE_KNOWS 1.0
#else
#define LATTICE_KNOWS 0.5
#endif

vec2 lattice_folded(vec3 n) {
    n /= abs(n.x) + abs(n.y) + abs(n.z);
    vec2 side = vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0);
    return n.z >= 0.0 ? n.xy : (1.0 - abs(n.yx)) * side;
}

vec2 lattice_uv(int probe, vec3 way, float side) {
    return (vec2(lattice_tile(probe)) + 0.5 + lattice_folded(way) * (0.5 - 1.0 / side)) / vec2(128.0, float(LATTICE_SIDES.z * LATTICE_LEVELS));
}

// The mean light that comes to a place from the side of `n`. `eye` is the way to who looks at it.
vec3 lattice_light(vec3 place, vec3 n, vec3 eye) {
    vec3 found = vec3(0.0);
    float left = 1.0;
    for (int level = 0; level < LATTICE_LEVELS && left > 0.01; ++level) {
        vec4 low = lattice[2 * level];
        vec3 at = (place - low.xyz) / low.w;
        vec3 rim = min(at, vec3(LATTICE_SIDES - 1) - at);
        float inside = clamp(min(rim.x, min(rim.y, rim.z)), 0.0, 1.0);
        if (inside <= 0.0) continue;
        vec3 moved = place + (0.25 * n + 0.15 * eye) * low.w;
        at = clamp((moved - low.xyz) / low.w, vec3(0.0), vec3(LATTICE_SIDES) - 1.001);
        ivec3 cell = ivec3(at), wrap = ivec3(lattice[2 * level + 1].xyz);
        vec3 part = at - vec3(cell), sum = vec3(0.0);
        float total = 0.0, known = 0.0;
        for (int i = 0; i < 8; ++i) {
            ivec3 step = ivec3(i & 1, (i >> 1) & 1, i >> 2);
            ivec3 slot = (cell + step + wrap) & (LATTICE_SIDES - 1);
            int probe = slot.x + 16 * slot.y + 128 * (slot.z + LATTICE_SIDES.z * level);
            vec3 near = mix(1.0 - part, part, vec3(step));
            float share = near.x * near.y * near.z;
            if (lattice[LATTICE_KNOWN + (probe >> 2)][probe & 3] < LATTICE_KNOWS) continue;
            known += share;
            vec3 stands = low.xyz + vec3(cell + step) * low.w;
            float facing = dot(normalize(stands - place), n) * 0.5 + 0.5;
            vec3 delta = moved - stands;
            float far = length(delta);
            vec2 depth = textureLod(sampler2D(lattice_depths, lattice_smooth), lattice_uv(probe, delta / max(far, 0.0001), LATTICE_DEPTH_SIDE), 0.0).rg;
            float weight = share * (facing * facing + 0.1);
            if (far > depth.x) {
                float spread = max(depth.y - depth.x * depth.x, 0.0004 * low.w * low.w);
                float chance = spread / (spread + (far - depth.x) * (far - depth.x));
                weight *= chance * chance * chance;
            }
            sum += weight * textureLod(sampler2D(lattice_lights, lattice_smooth), lattice_uv(probe, n, LATTICE_LIGHT_SIDE), 0.0).rgb;
            total += weight;
        }
        float counts = left * inside * known;
        found += counts * sum / max(total, 0.0001);
        left -= counts;
    }
    return left < 0.99 ? found / (1.0 - left) : vec3(0.0);
}
#endif
