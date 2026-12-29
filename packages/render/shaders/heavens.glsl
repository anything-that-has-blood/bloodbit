// The stars and the moon for rays, from the rows behind the meshes: see `stars.blood`. `pixel`: how wide the ray is, as an angle.
vec3 heavenly(vec3 way, float pixel) {
    vec4 disc = rows[AIR_ROWS + 10], sun = rows[AIR_ROWS + 11];
    vec3 light = vec3(0.0);
    vec3 off = (way - disc.xyz) / max(disc.w, 0.000001);
    vec3 right = normalize(cross(disc.xyz, vec3(0.0, 1.0, 0.0)) + vec3(0.0000001, 0.0, 0.0));
    if (disc.w > 0.0 && dot(off, off) < 1.0) return engine_moon(vec2(dot(off, right), dot(off, cross(right, disc.xyz))), -disc.xyz, sun.xyz, sun.w) * engine_air_clear(way);
    int first = int(rows[AIR_ROWS + 7].w);
    float bright = rows[AIR_ROWS + 8].w;
    if (first == 0 || bright <= 0.0) return light;
    vec3 there = vec3(dot(rows[AIR_ROWS + 7].xyz, way), dot(rows[AIR_ROWS + 8].xyz, way), dot(rows[AIR_ROWS + 9].xyz, way));
    ivec2 cell = min(ivec2(engine_pixel_of(there, 34.0)) - 1, ivec2(31));
    int at = max(cell.y, 0) * 32 + max(cell.x, 0);
    int list = int(rows[first + at / 4][at % 4]);
    for (int i = 0; i < (list & 15); ++i) {
        int one = first + (list >> 4) + 2 * i;
        vec3 aside = there - rows[one].xyz;
        float off = dot(aside, aside) / (rows[one].w * rows[one].w * pixel * pixel);
        if (off < 1.0) light += rows[one + 1].rgb * exp(-off * 5.0);
    }
    light *= bright * engine_air_clear(way) * exp(-150.0 * dot(engine_air_sky(way), vec3(0.3, 0.6, 0.1)));
    return light.r + light.g + light.b < 0.0002 ? vec3(0.0) : light;
}
