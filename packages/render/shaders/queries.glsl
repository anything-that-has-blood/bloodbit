#ifdef IN_FRAGMENT
#ifdef MANY
#define picture2D texture2DMS
#else
#define picture2D texture2D
#endif
layout(set = 0, binding = 7) uniform picture2D depths;
layout(set = 0, binding = 8) uniform picture2D normals;
layout(set = 0, binding = 9) uniform picture2D motions;
layout(set = 0, binding = 10) uniform picture2D sunlight;
layout(set = 0, binding = 11) uniform picture2D glints;
layout(set = 0, binding = 12) uniform picture2D environment;
layout(set = 0, binding = 13) uniform texture2D old_light;
layout(set = 0, binding = 14) uniform texture2D old_guide;
layout(location = 0) out vec4 light;
layout(location = 1) out vec4 guide;

// The change from what the material already sees in the sky. A miss keeps that sky.
vec3 reflected(vec3 start, vec3 way, float rough, vec3 weight, vec3 sky_light) {
    vec3 origin = start;
    for (int i = 0; i < 8; ++i) {
        Hit hit = cast_ray(origin, way, 1e20, SEEN);
        if (hit.copy < 0) break;
        vec3 face;
        bool inside;
        Surface here = hit_surface(hit, way, max(0.001, rough * hit.distance), face, inside);
        int kind = int(rows[COPIES + COPY * hit.copy + 9].w);
        vec3 point = origin + hit.distance * way;
        float bias = max(0.0003, 0.000002 * length(point));
        if (here.alpha < 0.01 || (inside && (kind & BOTH) == 0)) { origin = point - face * bias; continue; }
        vec3 result = here.glow;
        if ((kind & UNLIT) != 0) result += here.paint;
        else {
            Coat coat = Coat(here.paint * (1.0 - here.metal), mix(vec3(0.04), here.paint, here.metal), max(0.02 + rough, here.rough * here.rough));
            result += direct_light(point + face * bias, here.normal, -way, coat);
            result += ((rows[4].w > 2.5 ? vec3(0.0) : rows[3].rgb) + (rows[4].w > 0.0 ? sky(here.normal, false, false) : vec3(0.0))) * coat.matt * here.open;
        }
#ifdef AIR
        vec3 air_light, air_through;
        engine_air_before(way, length(point - start), air_light, air_through);
        result = result * air_through + air_light;
#endif
        return (weight * min(result, vec3(32.0)) - sky_light) * here.alpha;
    }
    return vec3(0.0);
}

void main() {
    ivec2 at = ivec2(gl_FragCoord.xy);
    float depth = texelFetch(depths, at, 0).r;
    light = vec4(0.0);
    guide = vec4(0.0);
    if (depth <= 0.0) return;
    vec2 uv = gl_FragCoord.xy / screen_size.xy;
    vec3 place = screen_place(uv, depth);
    vec3 point = (screen_world * vec4(place, 1.0)).xyz;
    vec3 eye = mat3(screen_world) * (screen_occlusion.z > 0.5 ? vec3(0,0,1) : -normalize(place));
    vec4 axis = texelFetch(normals, at, 0);
    vec3 n = normalize(mat3(screen_world) * (axis.xyz * 2.0 - 1.0));
    float bias = max(0.0003, 0.000002 * length(point));
#ifdef MANY
    // Sample zero may lie up to half a pixel from the centre on either axis.
    bias += (screen_occlusion.z > 0.5 ? 1.0 : -place.z) * 1.5 / (screen_projection[0][0] * screen_size.x);
#endif
    vec3 start = point + n * bias;
    seed = (uint(at.x)+1u)*73856093u ^ (uint(at.y)+1u)*19349663u ^ (uint(rows[0].w)+1u)*83492791u;
    if (rows[1].w > 0.0 && any(greaterThan(texelFetch(sunlight, at, 0).rgb, vec3(0.0)))) {
        vec3 sun = rows[1].xyz;
        vec3 right = normalize(cross(sun, abs(sun.y) < 0.9 ? vec3(0,1,0) : vec3(1,0,0)));
        float angle = 6.2831853 * random_value();
        vec3 offset = (cos(angle) * right + sin(angle) * cross(sun, right)) * 0.015;
        for (int i = 0; i < 4; ++i) {
            vec3 way = normalize(sun + offset * sqrt((float(i) + random_value()) * 0.25));
            light.a += 0.25 * (1.0 - visibility(start, way, 1e20));
            offset = cross(sun, offset);
        }
    }
    vec3 weight = texelFetch(glints, at, 0).rgb;
    if (any(greaterThan(weight, vec3(0.0)))) {
        float rough = max(0.001, axis.w * axis.w);
        vec3 sky_light = texelFetch(environment, at, 0).rgb;
        int count = axis.w > 0.10 && (rows[2].w == 0.0 || rows[7].w <= 0.0) ? 4 : 1;
        for (int i = 0; i < count; ++i) {
            vec3 way = mirrored(n, eye, rough);
            if (dot(way, n) > 0.0) light.rgb += reflected(start, way, rough, weight, sky_light);
        }
        light.rgb /= float(count);
    }
    light.rgb = only_finite(light.rgb);
    guide = vec4(folded(n), axis.w, depth);
    vec2 previous = uv - texelFetch(motions, at, 0).xy;
    if (rows[7].z == 0.0 || rows[7].w < 0.0 || any(lessThan(previous, vec2(0.0))) || any(greaterThanEqual(previous, vec2(1.0)))) return;
    ivec2 pixel = ivec2(previous * screen_size.xy);
    vec4 old = texelFetch(old_guide, pixel, 0);
    vec4 before = screen_before * vec4(point, 1.0);
    if (before.w <= 0.0 || abs(old.w - before.z / before.w) > old.w * 0.01 || dot(unfolded(old.xy), n) < 0.98 || abs(old.z - axis.w) > 0.03) return;
    float history = rows[2].w > 0.0 && rows[7].w > 0.0 ? 0.92 : 0.25;
    light = mix(light, texelFetch(old_light, pixel, 0), min(history, rows[0].w / (rows[0].w + 1.0)));
}
#endif
