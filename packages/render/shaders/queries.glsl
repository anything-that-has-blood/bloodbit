#ifdef IN_FRAGMENT
#ifdef LAMPS_MANY
#define LAMPS 1
#define MANY 1
#endif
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

#ifdef LAMPS
layout(set = 0, binding = 15) uniform texture2D old_shade;
// The lamps of `crowd.blood` with their cells; `frame.glsl` says what its rows are.
layout(std430, set = 0, binding = 16) readonly buffer Crowd { uvec4 crowd[]; };
layout(set = 0, binding = 17) uniform picture2D albedo;
// Which part of the light of the lamps does not arrive, for red, green and blue, and from how many pictures that is known.
layout(location = 2) out vec4 shade;

const int LAMP_RAYS = 2;
struct Chosen { uint number; vec3 light; };

// The way along the width of a panel, from its way and its turn.
vec3 lamp_side(vec3 way, float turn) {
    float s = way.z >= 0.0 ? 1.0 : -1.0;
    float x = -1.0 / (s + way.z), y = way.x * way.y * x;
    return cos(turn) * vec3(1.0 + s * way.x * way.x * x, s * y, -s * way.x) + sin(turn) * vec3(y, s + way.y * way.y * x, -way.y);
}

// The light of a lamp that goes from a surface to the eye when nothing stands between, as the camera sees both. A lamp with a surface counts as its middle, because only the share of each lamp is asked.
vec3 lamp_light(uint number, vec3 place, vec3 n, vec3 eye, Coat coat) {
    uint row = 258u + number * 4u;
    vec4 at = uintBitsToFloat(crowd[row]), way = uintBitsToFloat(crowd[row + 1u]), colour = uintBitsToFloat(crowd[row + 2u]), more = uintBitsToFloat(crowd[row + 3u]);
    if (more.y == -1.0) return vec3(0.0);
    if (at.w < 0.5) return colour.rgb * thrown(coat, n, eye, way.xyz);
    vec3 to = at.xyz - place;
    float away = length(to);
    if (away >= colour.w) return vec3(0.0);
    to /= max(away, 0.0001);
    float rim = 1.0 - pow(away / colour.w, 4.0);
    float fall = rim * rim;
    if (at.w > 2.5) {
        float area = 4.0 * way.w * more.x;
        float facing = at.w > 3.5 ? sqrt(max(1.0 - dot(to, way.xyz) * dot(to, way.xyz), 0.0)) : max(dot(to, way.xyz), 0.0);
        // Near a wide lamp the middle can lie below the surface that it still lights.
        float light = max(dot(n, to), 0.0) + min(max(way.w, more.x) / max(away, 0.0001), 1.0) * 0.25;
        float covered = area * facing / max(away * away, area * 0.25);
        // The mirrored eye may meet the lamp beside its middle.
        vec3 mirror = reflect(-eye, n), x = way.xyz, y = vec3(0.0);
        if (at.w < 3.5) { x = lamp_side(way.xyz, more.w); y = cross(way.xyz, x); }
        vec3 beside = mirror * away - to * away;
        beside -= x * clamp(dot(beside, x), -way.w, way.w) + y * clamp(dot(beside, y), -more.x, more.x);
        float miss = length(beside) / (away * 2.0 * coat.rough), seen = 1.0 / (1.0 + miss * miss);
        vec3 shine = shine_from(coat.base, max(dot(n, eye), 0.0)) * (seen * seen * min(covered / (12.5663706 * coat.rough * coat.rough), 1.0));
        return colour.rgb * fall * (coat.matt * (0.318309886 * covered * light) + shine);
    }
    fall /= max(more.w == 2.0 ? away * away : pow(max(away, 0.0001), more.w), 0.0001);
    if (at.w > 1.5) { float cone = clamp((dot(way.xyz, to) - way.w) * more.x, 0.0, 1.0); fall *= cone * cone; }
    return fall <= 0.0 ? vec3(0.0) : colour.rgb * fall * thrown(coat, n, eye, to);
}

// 1 when a thing stands before a point of the lamp that chance picks.
float lamp_hidden(uint number, vec3 place, vec3 start) {
    uint row = 258u + number * 4u;
    vec4 at = uintBitsToFloat(crowd[row]), way = uintBitsToFloat(crowd[row + 1u]), more = uintBitsToFloat(crowd[row + 3u]);
    float wide = uintBitsToFloat(crowd[crowd[1].z + number / 4u][number % 4u]);
    float a = random_value(), b = random_value() * 6.2831853;
    vec3 to = at.w < 0.5 ? way.xyz : at.xyz - place;
    float near = 0.05;
    if (at.w > 2.5 && at.w < 3.5) {
        vec3 side = lamp_side(way.xyz, more.w);
        to += side * (way.w * (2.0 * a - 1.0)) + cross(way.xyz, side) * (more.x * (2.0 * random_value() - 1.0));
        near = max(near, 0.3 * min(way.w, more.x));
    } else if (at.w > 3.5) {
        to += way.xyz * (way.w * (2.0 * a - 1.0));
        near += 1.2 * more.x;
    } else {
        // A lamp without a surface is a small disc that looks at the place.
        vec3 axis = normalize(to);
        vec3 side = normalize(cross(axis, abs(axis.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
        to += (cos(b) * side + sin(b) * cross(axis, side)) * (sqrt(a) * wide);
    }
    vec3 ray = mat3(screen_world) * to;
    float away = length(ray);
    return away <= near ? 0.0 : 1.0 - visibility(start, ray / away, at.w < 0.5 ? 1e20 : away - near);
}

void pick(uint number, vec3 place, vec3 n, vec3 eye, Coat coat, inout vec3 sum, inout float total, inout Chosen chosen[LAMP_RAYS]) {
    vec3 light = lamp_light(number, place, n, eye, coat);
    float weight = dot(light, vec3(0.2126, 0.7152, 0.0722));
    if (weight <= 0.0) return;
    sum += light;
    total += weight;
    for (int i = 0; i < LAMP_RAYS; ++i) if (random_value() * total < weight) chosen[i] = Chosen(number, light);
}

// All lamps of the cell are weighed and few get a ray, so that the noise stays the same with one lamp and with a hundred.
vec3 lamp_shade(vec3 place, vec3 n, vec3 eye, Coat coat, vec3 start) {
    vec3 sum = vec3(0.0);
    float total = 0.0;
    Chosen chosen[LAMP_RAYS];
    uvec4 head = crowd[0];
    vec2 depth = uintBitsToFloat(crowd[1].xy);
    for (uint i = 0u; i < head.x; ++i) pick(i, place, n, eye, coat, sum, total, chosen);
    int layer = -place.z <= depth.x ? 0 : min(int(1.0 + log(-place.z / depth.x) * depth.y), 23);
    ivec2 at = clamp(ivec2(gl_FragCoord.xy / screen_size.xy * vec2(20.0, 12.0)), ivec2(0), ivec2(19, 11));
    uint cell = uint((layer * 12 + at.y) * 20 + at.x);
    uint part = crowd[head.y + cell / 4u][cell % 4u];
    uint first = part >> 12u, end = first + (part & 4095u);
    for (uint i = first; i < end; ++i) {
        uint two = crowd[head.z + i / 8u][(i / 2u) % 4u];
        pick(i % 2u == 0u ? two & 65535u : two >> 16u, place, n, eye, coat, sum, total, chosen);
    }
    vec3 dark = vec3(0.0);
    if (total <= 0.0) return dark;
    for (int i = 0; i < LAMP_RAYS; ++i) {
        float weight = dot(chosen[i].light, vec3(0.2126, 0.7152, 0.0722));
        dark += lamp_hidden(chosen[i].number, place, start) * chosen[i].light * (total / weight);
    }
    return min(dark / (max(sum, vec3(0.0000001)) * float(LAMP_RAYS)), vec3(4.0));
}
#endif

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
        wetted(COPIES + COPY * hit.copy, point, distance(point, screen_world[3].xyz), here);
        if (here.alpha < 0.01 || (inside && (kind & BOTH) == 0)) { origin = point - face * bias; continue; }
        // The camera's renderer mirrors a panel or a tube already.
        vec3 result = (kind & LAMP) != 0 ? vec3(0.0) : here.glow;
        if ((kind & UNLIT) != 0) result += (kind & LAMP) != 0 ? vec3(0.0) : here.paint;
        else {
            Coat coat = coat_of(COPIES + COPY * hit.copy, here.paint * (1.0 - here.metal), base_of(here), max(0.02 + rough, here.rough * here.rough), face, bias);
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
#ifdef LAMPS
    shade = vec4(0.0, 0.0, 0.0, 1.0);
#endif
    if (depth <= 0.0) return;
    vec2 uv = gl_FragCoord.xy / screen_size.xy;
    vec3 place = screen_place(uv, depth);
    vec3 point = (screen_world * vec4(place, 1.0)).xyz;
    vec3 eye = mat3(screen_world) * (screen_occlusion.z > 0.5 ? vec3(0,0,1) : -normalize(place));
    vec4 axis = texelFetch(normals, at, 0);
    vec3 n = normalize(mat3(screen_world) * (axis.xyz * 2.0 - 1.0));
    // The fraction is how far a simpler shape may lie from the true one, as a part of the distance.
    float bias = max(0.0003, 0.000002 * length(point)) + fract(rows[3].w) * length(place);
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
#ifdef LAMPS
    if (texelFetch(sunlight, at, 0).a > UNSEEN) {
        vec4 kept = texelFetch(albedo, at, 0);
        Coat coat = a_coat(kept.a > 0.0 ? kept.rgb : vec3(0.0), max(weight, vec3(0.04)), max(0.02, axis.w * axis.w));
        shade.rgb = only_finite(lamp_shade(place, normalize(axis.xyz * 2.0 - 1.0), transpose(mat3(screen_world)) * eye, coat, start));
    }
#endif
    guide = vec4(folded(n), axis.w, depth);
    vec2 previous = uv - texelFetch(motions, at, 0).xy;
    if (rows[7].z == 0.0 || rows[7].w < 0.0 || any(lessThan(previous, vec2(0.0))) || any(greaterThanEqual(previous, vec2(1.0)))) return;
    ivec2 pixel = ivec2(previous * screen_size.xy);
    vec4 old = texelFetch(old_guide, pixel, 0);
    vec4 before = screen_before * vec4(point, 1.0);
    if (before.w <= 0.0 || abs(old.w - before.z / before.w) > old.w * 0.01 || dot(unfolded(old.xy), n) < 0.98 || abs(old.z - axis.w) > 0.03) return;
    float history = rows[2].w > 0.0 && rows[7].w > 0.0 ? 0.92 : 0.25;
    // What a rough surface mirrors has no sharp rim, so it may come a little later than a shadow.
    float rough_history = max(history, 0.5 * smoothstep(0.15, 0.35, axis.w));
    light = mix(light, texelFetch(old_light, pixel, 0), min(vec4(vec3(rough_history), history), rows[0].w / (rows[0].w + 1.0)));
#ifdef LAMPS
    vec4 known = texelFetch(old_shade, pixel, 0);
    // So many pictures are in it. When anything moves, only the last ones count.
    shade.a = min(known.a, rows[2].w > 0.0 ? 11.0 : 2.0) + 1.0;
    shade.rgb = mix(known.rgb, shade.rgb, 1.0 / shade.a);
#endif
}
#endif
