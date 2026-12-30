#ifdef IN_FRAGMENT
float engine_grain(ivec2 cell, int cells) {
    uvec2 at = uvec2((cell % cells + cells) % cells);
    uint n = at.x * 1597334677u ^ at.y * 3812015801u;
    n = (n ^ (n >> 15)) * 2246822519u;
    return float((n ^ (n >> 13)) >> 8) / 16777216.0;
}

// Soft hills that repeat after so many cells.
float engine_hills(vec2 at, int cells) {
    ivec2 cell = ivec2(floor(at));
    vec2 f = fract(at);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(engine_grain(cell, cells), engine_grain(cell + ivec2(1, 0), cells), f.x), mix(engine_grain(cell + ivec2(0, 1), cells), engine_grain(cell + ivec2(1, 1), cells), f.x), f.y);
}

// How the rings of falling drops lean the water of a puddle.
vec2 engine_drops(vec2 at, float much, float seconds) {
    vec2 lean = vec2(0.0);
    for (int layer = 0; layer < 2; layer++) {
        vec2 grid = at * 4.0 + vec2(0.5) * float(layer);
        ivec2 cell = ivec2(floor(grid));
        float chance = engine_grain(cell + ivec2(layer * 57), 1024);
        float time = seconds * 1.3 + chance * 7.0;
        float turn = floor(time);
        if (engine_grain(cell + ivec2(int(turn) % 97, layer), 1024) > much) continue;
        vec2 to = fract(grid) - 0.5 - (vec2(engine_grain(cell + ivec2(int(turn) % 89, 311), 1024), engine_grain(cell + ivec2(433, int(turn) % 83), 1024)) - 0.5) * 0.4;
        float way = length(to), age = time - turn, ring = way - age * 0.3;
        lean += to / max(way, 0.001) * sin(ring * 60.0) * exp(-ring * ring * 900.0) * (1.0 - age) * 0.35;
    }
    return lean;
}

// Water makes what has pores darker and all things smoother, and lies in puddles where the ground is level.
// `level` is how much a surface looks up, `at` its place in the world, `far` its way from the eye. Gives how deep the water stands and how its rings lean it.
vec3 engine_water(float wet, float level, vec2 at, float drops, float seconds, float far, inout vec3 paint, inout float rough, inout float metal, inout float gloss) {
    wet *= clamp(level * 0.5 + 0.7, 0.0, 1.0);
    paint *= mix(1.0, 0.45, wet * clamp(rough * 1.6 - 0.5, 0.0, 1.0) * (1.0 - metal));
    rough = mix(rough, min(rough, 0.12 + 0.35 * rough), wet);
    if (level < 0.96 || wet < 0.4) return vec3(0.0);
    float hills = 0.65 * engine_hills(at * 0.5, 128) + 0.35 * engine_hills(at * 2.0, 512);
    float line = mix(0.25, 0.55, (wet - 0.4) / 0.6);
    float deep = smoothstep(line, line - 0.09, hills) * smoothstep(0.96, 0.99, level);
    if (deep <= 0.0) return vec3(0.0);
    paint *= mix(1.0, 0.8, deep);
    rough = mix(rough, 0.04, deep);
    metal *= 1.0 - deep;
    gloss = mix(gloss, 0.35, deep);
    if (drops <= 0.0) return vec3(deep, 0.0, 0.0);
    // Far rings are smaller than a pixel.
    return vec3(deep, engine_drops(at, drops, seconds) * (deep * clamp(1.5 - far / 12.0, 0.0, 1.0)));
}
#endif
