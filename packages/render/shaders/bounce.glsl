#ifdef IN_FRAGMENT
layout(set = 0, binding = 0) uniform texture2D depths;
layout(set = 0, binding = 1) uniform texture2D normals;
layout(set = 0, binding = 2) uniform texture2D lights;
layout(set = 0, binding = 3) uniform texture2D motions;
layout(set = 0, binding = 4) uniform texture2D old_light;
layout(set = 0, binding = 5) uniform texture2D old_guide;
layout(location = 0) out vec4 bounce;
layout(location = 1) out vec4 guide;

vec3 incoming(vec3 start, vec3 way, float offset) {
    float reach = screen_bounce.x;
    for (int i = 0; i < 10; ++i) {
        float t = (float(i) + offset) * 0.1;
        vec3 point = start + way * (reach * t * t);
        vec4 clip = screen_projection * vec4(point, 1.0);
        if (clip.w <= 0.0 || clip.z > clip.w) break;
        vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
        if (any(lessThan(uv, vec2(0.0))) || any(greaterThanEqual(uv, vec2(1.0)))) break;
        ivec2 at = ivec2(uv * screen_size.xy);
        float depth = texelFetch(depths, at, 0).r;
        if (depth <= clip.z / clip.w) continue;
        float gap = screen_place(uv, depth).z - point.z;
        if (gap > reach * (0.025 + 0.25 * t)) break;
        vec3 facing = texelFetch(normals, at, 0).xyz * 2.0 - 1.0;
        if (dot(facing, way) >= 0.0) break;
        return min(texelFetch(lights, at, 0).rgb, vec3(8.0)) * (1.0 - t * t);
    }
    return vec3(0.0);
}

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy) * 2;
    float depth = texelFetch(depths, pixel, 0).r;
    bounce = vec4(0.0);
    guide = vec4(0.0);
    if (depth <= 0.0) return;
    vec2 uv = (vec2(pixel) + 0.5) / screen_size.xy;
    vec3 point = screen_place(uv, depth);
    vec3 normal = normalize(texelFetch(normals, pixel, 0).xyz * 2.0 - 1.0);
    guide = vec4(mat3(screen_world) * normal, depth);
    vec3 axis = abs(normal.z) < 0.95 ? vec3(0,0,1) : vec3(0,1,0);
    vec3 right = normalize(cross(normal, axis));
    vec3 up = cross(normal, right);
    float width = (screen_occlusion.z > 0.5 ? 1.0 : -point.z) * 2.0 / (screen_projection[0][0] * screen_size.x);
    vec3 start = point + normal * max(width, 0.001);
    float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    float turn = fract(noise + screen_bounce.y * 0.618034);
#ifdef FROM_LATTICE
    vec3 centre = (screen_world * vec4(point, 1.0)).xyz;
    vec3 eye = normalize(screen_world[3].xyz - centre);
    bounce.rgb = lattice_light(centre, guide.xyz, eye);
#else
    // Cosine-weighted directions, one per ring of the projected hemisphere.
    for (int i = 0; i < 8; ++i) {
        float angle = 6.2831853 * turn + float(i) * 2.399963;
        float r = (float(i) + fract(turn * 7.0)) * 0.125;
        vec3 way = sqrt(1.0 - r) * normal + sqrt(r) * (cos(angle) * right + sin(angle) * up);
        bounce.rgb += incoming(start, way, fract(noise + float(i) * 0.37)) * 0.125;
    }
#endif
    bounce = vec4(only_finite(bounce.rgb), 1.0);
    vec2 previous = uv - texelFetch(motions, pixel, 0).xy;
    if (screen_bounce.z == 0.0 || any(lessThan(previous, vec2(0.0))) || any(greaterThanEqual(previous, vec2(1.0)))) return;
    ivec2 at = ivec2(previous * screen_size.xy * 0.5);
    vec4 old = texelFetch(old_guide, at, 0);
    vec4 before = screen_before * (screen_world * vec4(point, 1.0));
    if (before.w <= 0.0 || abs(old.w - before.z / before.w) > old.w * 0.015 || dot(old.xyz, guide.xyz) < 0.96) return;
    vec4 kept = texelFetch(old_light, at, 0);
#ifdef FROM_LATTICE
    // The probes keep their light themselves.
    bounce.a = min(kept.a + 1.0, 3.0);
#else
    bounce.a = min(kept.a + 1.0, 10.0);
#endif
    bounce.rgb = mix(only_finite(kept.rgb), bounce.rgb, 1.0 / bounce.a);
}
#endif
