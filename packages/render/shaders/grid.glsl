// A half-metre cell, split by the dominant side of the surface.
vec3 probe_normal(vec4 probe) {
    uint bits = uint(probe.w);
    return normalize(vec3(uvec3(bits, bits >> 8, bits >> 16) & 255u) - 127.0);
}

ivec4 cell(vec3 p, vec3 n) {
    vec3 a = abs(n);
    int axis = a.x >= max(a.y, a.z) ? 0 : (a.y >= a.z ? 1 : 2);
    return ivec4(floor((p + 0.025 * n) * 2.0), axis * 2 + int(n[axis] < 0.0));
}

ivec2 slot_of(ivec4 key, int side) {
    uvec4 h = uvec4(key) * uvec4(73856093u, 19349663u, 83492791u, 2654435761u);
    uint index = h.x ^ h.y ^ h.z ^ h.w;
    index = (index ^ (index >> 16)) * 0x7feb352du;
    index = (index ^ (index >> 15)) % uint(side * side);
    return ivec2(int(index) % side, int(index) / side);
}

#ifdef IN_FRAGMENT
vec4 probe_at(vec3 p, vec3 n) {
    uvec3 bits = uvec3(round(n * 127.0 + 127.0));
    return vec4(p, float(bits.x | (bits.y << 8) | (bits.z << 16)));
}

bool matches_probe(vec4 probe, vec3 p, vec3 n) {
    vec3 other = probe_normal(probe);
    return probe.w > 0.0 && cell(probe.xyz, other) == cell(p, n) && dot(n, other) > 0.93 && abs(dot(p - probe.xyz, n)) < 0.035;
}

vec3 cached_light(texture2D places, texture2D values, vec3 p, vec3 n) {
    ivec2 at = slot_of(cell(p, n), textureSize(places, 0).x);
    vec4 probe = texelFetch(places, at, 0);
    if (!matches_probe(probe, p, n)) return vec3(0.0);
    vec3 delta = probe.xyz + 0.003 * probe_normal(probe) - (p + 0.003 * n);
    float gap = length(delta);
    if (gap > 0.005 && cast_ray(p + 0.003 * n, delta / gap, gap, SEEN).copy >= 0) return vec3(0.0);
    return texelFetch(values, at, 0).rgb;
}
#endif
