#ifdef IN_FRAGMENT
layout(location = 0) out vec4 probe;
#ifdef FIND
layout(set = 0, binding = 7) uniform texture2D depths;
layout(set = 0, binding = 8) uniform texture2D normals;
layout(set = 0, binding = 9) uniform texture2D further;
#else
layout(set = 0, binding = 7) uniform texture2D requests;
layout(set = 0, binding = 8) uniform texture2D places;
layout(set = 0, binding = 9) uniform texture2D values;
layout(location = 1) out vec4 light;
layout(location = 2) out vec4 next_probe;
#endif

void main() {
    ivec2 at = ivec2(gl_FragCoord.xy);
    seed = (uint(at.x)+1u)*19349663u ^ (uint(at.y)+1u)*83492791u ^ (uint(screen_bounce.y)+1u)*73856093u;
    bool keep = rows[2].w > 0.0 && rows[7].w >= 0.0;
#ifdef FIND
    probe = vec4(0.0);
    if (keep && random_value() < 0.25) {
        probe = texelFetch(further, at, 0);
        if (probe.w > 0.0) return;
    }
    ivec2 pixel = ivec2(vec2(random_value(), random_value()) * screen_size.xy);
    float depth = texelFetch(depths, pixel, 0).r;
    if (depth <= 0.0) return;
    vec3 n = normalize(mat3(screen_world) * (texelFetch(normals, pixel, 0).xyz * 2.0 - 1.0));
    vec3 view = screen_place((vec2(pixel) + 0.5) / screen_size.xy, depth);
    vec3 p = (screen_world * vec4(view, 1.0)).xyz;
    float width = (screen_occlusion.z > 0.5 ? 1.0 : -view.z) * 1.5 / (screen_projection[0][0] * screen_size.x);
    vec3 start = p + n * max(width, 0.0003);
    vec3 way = hemisphere(n);
    Hit hit = cast_ray(start, way, screen_bounce.x, SEEN);
    if (hit.copy < 0) return;
    vec3 face;
    bool inside;
    Surface here = hit_surface(hit, way, 0.01 * hit.distance, face, inside);
    int kind = int(rows[COPIES + COPY * hit.copy + 9].w);
    if (here.alpha < 0.5 || (kind & UNLIT) != 0 || (inside && (kind & BOTH) == 0)) return;
    probe = probe_at(start + hit.distance * way, here.normal);
#else
    probe = texelFetch(requests, at, 0);
    vec4 old = keep ? texelFetch(places, at, 0) : vec4(0.0);
    if (probe.w == 0.0) probe = old;
    light = next_probe = vec4(0.0);
    if (probe.w == 0.0) return;
    vec3 n = probe_normal(probe);
    vec3 start = probe.xyz + n * max(0.001, 0.000002 * length(probe.xyz));
    for (int i = 0; i < 4; ++i) {
        vec3 way = hemisphere(n);
        Hit hit = cast_ray(start, way, screen_bounce.x, SEEN);
        if (hit.copy < 0) continue;
        vec3 face;
        bool inside;
        Surface here = hit_surface(hit, way, 0.02 * hit.distance, face, inside);
        int kind = int(rows[COPIES + COPY * hit.copy + 9].w);
        if (here.alpha < 0.01 || (inside && (kind & BOTH) == 0)) continue;
        vec3 p = start + hit.distance * way;
        wetted(COPIES + COPY * hit.copy, p, distance(p, screen_world[3].xyz), here);
        vec3 value = (kind & LAMP) != 0 ? vec3(0.0) : here.glow;
        if ((kind & UNLIT) != 0) value += (kind & LAMP) != 0 ? vec3(0.0) : here.paint;
        else {
            if (next_probe.w == 0.0) next_probe = probe_at(p, here.normal);
            Coat coat = coat_of(COPIES + COPY * hit.copy, here.paint * (1.0 - here.metal), vec3(0.0), 1.0, face, 0.001);
            value += direct_light(p + face * 0.001, here.normal, -way, coat);
            vec3 incoming = rows[3].rgb;
            if (keep) incoming += cached_light(places, values, p, here.normal);
            value += incoming * coat.matt * here.open;
        }
        light.rgb += 0.25 * min(value * here.alpha, vec3(12.0));
    }
    light.a = 1.0;
    if (matches_probe(old, probe.xyz, n)) {
        vec4 last = texelFetch(values, at, 0);
        light.a = min(last.a + 1.0, 16.0);
        light.rgb = mix(only_finite(last.rgb), only_finite(light.rgb), 1.0 / light.a);
    }
#endif
}
#endif
