
#ifdef IN_VERTEX
#define ENGINE_UNSEEN 64.0
layout(location = 0) in vec3 given_place;
layout(location = 1) in vec3 given_normal;
layout(location = 2) in vec4 given_colour;
layout(location = 3) in vec2 given_uv;
layout(location = 4) in vec2 given_uv2;
layout(location = 5) in vec4 given_custom;
layout(location = 6) in uint given_row;
#ifdef RICH
layout(location = 7) in vec4 given_tangent;
layout(location = 8) in vec4 given_custom1;
layout(location = 9) in vec4 given_custom2;
layout(location = 10) in vec4 given_custom3;
#endif
layout(std430, set = 0, binding = 8) readonly buffer EngineRows { vec4 engine_rows[]; };

layout(location = 0) out vec3 seen_normal;
layout(location = 1) out vec4 seen_colour;
layout(location = 2) out vec4 seen_uvs;
layout(location = 3) out vec3 seen_place;
layout(location = 4) flat out vec4 seen_custom;
#ifdef MOTION
layout(location = 5) out vec4 seen_now;
layout(location = 6) out vec4 seen_before;
#endif

#ifdef KNOWS_PLACE
// The three rows of the place of the copy.
layout(location = PLACE_AT) flat out vec4 seen_row_x;
layout(location = PLACE_AT + 1) flat out vec4 seen_row_y;
layout(location = PLACE_AT + 2) flat out vec4 seen_row_z;
#endif

mat4 model_at(uint row) { return transpose(mat4(engine_rows[row * 5u], engine_rows[row * 5u + 1u], engine_rows[row * 5u + 2u], vec4(0.0, 0.0, 0.0, 1.0))); }

void main() {
    uint row = given_row & 0x7fffffffu;
    VERTEX = given_place;
    NORMAL = given_normal;
    COLOR = given_colour * engine_rows[row * 5u + 3u];
    UV = given_uv;
    UV2 = given_uv2;
    CUSTOM0 = given_custom;
#ifdef RICH
    TANGENT = given_tangent.xyz;
    BINORMAL = cross(NORMAL, TANGENT) * given_tangent.w;
    CUSTOM1 = given_custom1;
    CUSTOM2 = given_custom2;
    CUSTOM3 = given_custom3;
#endif
    INSTANCE_CUSTOM = engine_rows[row * 5u + 4u];
    INSTANCE_ID = gl_InstanceIndex;
    VERTEX_ID = gl_VertexIndex;
    MODEL_MATRIX = model_at(row);
#ifdef KNOWS_PLACE
    seen_row_x = engine_rows[row * 5u];
    seen_row_y = engine_rows[row * 5u + 1u];
    seen_row_z = engine_rows[row * 5u + 2u];
#endif
    MODELVIEW_MATRIX = VIEW_MATRIX * MODEL_MATRIX;
    NODE_POSITION_WORLD = MODEL_MATRIX[3].xyz;
    vec3 engine_stretch = max(vec3(dot(MODEL_MATRIX[0], MODEL_MATRIX[0]), dot(MODEL_MATRIX[1], MODEL_MATRIX[1]), dot(MODEL_MATRIX[2], MODEL_MATRIX[2])), vec3(1e-12));
    MODEL_NORMAL_MATRIX = mat3(MODEL_MATRIX[0].xyz / engine_stretch.x, MODEL_MATRIX[1].xyz / engine_stretch.y, MODEL_MATRIX[2].xyz / engine_stretch.z);
#ifdef WORLD_COORDS
    VERTEX = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    NORMAL = mat3(MODEL_MATRIX) * (NORMAL / engine_stretch);
#ifdef RICH
    TANGENT = normalize(mat3(MODEL_MATRIX) * TANGENT + vec3(0.0, 1e-9, 0.0));
    BINORMAL = normalize(mat3(MODEL_MATRIX) * BINORMAL + vec3(0.0, 1e-9, 0.0));
#endif
#endif
    POSITION = vec4(0.0);
#ifdef TELLS_OLD
    OLD_VERTEX = VERTEX;
#endif
#ifdef HAS_VERTEX
    look_vertex();
#endif
#ifdef MOTION
#ifdef STANDS_STILL
    mat4 old_model = MODEL_MATRIX;
#else
    mat4 old_model = given_row == row ? MODEL_MATRIX : model_at(row < engine_half.x ? row + engine_half.x : row - engine_half.x);
#endif
#ifdef TELLS_OLD
    vec3 old_vertex = OLD_VERTEX;
#else
    vec3 old_vertex = VERTEX;
#endif
    vec3 moved = ((old_model - MODEL_MATRIX) * vec4(given_place, 1.0)).xyz;
#ifdef WORLD_COORDS
    vec3 old_place = old_vertex + moved;
#elif defined(OWN_TRANSFORM)
    vec3 old_place = (INV_VIEW_MATRIX * vec4(old_vertex, 1.0)).xyz + moved;
#else
    vec3 old_place = (old_model * vec4(old_vertex, 1.0)).xyz;
#endif
    seen_before = engine_before * vec4(old_place, 1.0);
#endif
#ifdef WORLD_COORDS
    VERTEX = (VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    NORMAL = mat3(VIEW_MATRIX) * NORMAL;
#elif !defined(OWN_TRANSFORM)
    VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    NORMAL = mat3(MODELVIEW_MATRIX) * (NORMAL / engine_stretch);
#endif
    seen_normal = normalize(NORMAL + vec3(0.0, 1e-9, 0.0));
    seen_colour = COLOR;
    seen_uvs = vec4(UV, UV2);
    seen_place = VERTEX;
    seen_custom = INSTANCE_CUSTOM;
    gl_Position = POSITION.w != 0.0 ? POSITION : PROJECTION_MATRIX * vec4(VERTEX, 1.0);
#ifdef MOTION
    seen_now = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
    if (POSITION.w != 0.0) seen_before = seen_now = vec4(0.0, 0.0, 0.0, 1.0);
    else if (old_model[0] == vec4(0.0) && old_model[1] == vec4(0.0) && old_model[2] == vec4(0.0)) seen_before = vec4(seen_now.xy - 2.0 * ENGINE_UNSEEN * seen_now.w, seen_now.zw);
#endif
    gl_Position.y = -gl_Position.y;
}
#endif

#ifdef IN_FRAGMENT
layout(location = 0) in vec3 seen_normal;
layout(location = 1) in vec4 seen_colour;
layout(location = 2) in vec4 seen_uvs;
layout(location = 3) in vec3 seen_place;
layout(location = 4) flat in vec4 seen_custom;
#ifdef KNOWS_PLACE
layout(location = PLACE_AT) flat in vec4 seen_row_x;
layout(location = PLACE_AT + 1) flat in vec4 seen_row_y;
layout(location = PLACE_AT + 2) flat in vec4 seen_row_z;
#endif
#ifdef MOTION
layout(location = 5) in vec4 seen_now;
layout(location = 6) in vec4 seen_before;
#endif

#ifndef DEPTH_ONLY
layout(location = 0) out vec4 painted_light;
#ifdef SOLID
// The normal as the camera sees it, and the roughness.
layout(location = 1) out vec4 painted_normal;
#ifdef MOTION
// The way since the last picture, as a part of the picture.
layout(location = 2) out vec2 painted_motion;
#ifdef SAMPLED_LIGHTS
layout(location = 3) out vec4 painted_albedo;
#ifdef HYBRID
layout(location = 4) out vec4 painted_sun;
layout(location = 5) out vec4 painted_glint;
layout(location = 6) out vec4 painted_environment;
#endif
#endif
#endif
#endif
#endif

float engine_shadow_at(vec2 at, float depth) { return engine_compared(engine_shadow_map, ENGINE_STEPS_AT(at), depth); }

float engine_sun_step(int step, vec2 at, float depth) {
    if (depth >= 1.0 || depth <= 0.0) return 1.0;
    vec2 low = vec2(0.0);
    vec2 high = vec2(1.0);
    if (engine_sun_colour.w > 1.5) {
        low = vec2(step % 2, step / 2) * 0.5;
        high = low + 0.5;
        at = low + at * 0.5;
        low += engine_shadow_pixel * 0.5;
        high -= engine_shadow_pixel * 0.5;
    }
    if (!engine_soft_shadow) return engine_shadow_at(clamp(at, low, high), depth);
    float reach = engine_shadow_pixel * 0.8;
    float light = engine_shadow_at(clamp(at, low, high), depth) * 2.0;
    light += engine_shadow_at(clamp(at + vec2(reach, 0.3 * reach), low, high), depth);
    light += engine_shadow_at(clamp(at + vec2(-0.3 * reach, reach), low, high), depth);
    light += engine_shadow_at(clamp(at + vec2(-reach, -0.3 * reach), low, high), depth);
    light += engine_shadow_at(clamp(at + vec2(0.3 * reach, -reach), low, high), depth);
    return light / 6.0;
}

const int WIDE_SEEKS = 12, WIDE_LOOKS = 16;
// So many metres before a place the search for what hides the sun ends.
const float WIDE_FAR = 60.0;

// The sun has a width: the farther a thing stands before a place, the softer is the rim of its shadow there.
// First the mean distance of what hides the sun, then the mean over the part of the picture that the sun covers from there.
float engine_wide_sun_step(int step, vec2 at, float depth, vec3 normal) {
    if (depth >= 1.0 || depth <= 0.0) return 1.0;
    vec2 low = vec2(0.0), high = vec2(1.0), alone = at;
    if (engine_sun_colour.w > 1.5) { low = vec2(step % 2, step / 2) * 0.5; high = low + 0.5; at = low + at * 0.5; }
    low += engine_shadow_pixel * 0.5;
    high -= engine_shadow_pixel * 0.5;
    float metre = engine_shadow_pixel / engine_sun_pixels[step];
    mat3 sun = transpose(mat3(engine_sun_views[step]));
    float deep = length(sun[2]);
    // The depth of the surface itself beside the place, so that it does not hide the sun from itself.
    vec3 upright = vec3(dot(sun[0], normal) / length(sun[0]), -dot(sun[1], normal) / length(sun[1]), dot(sun[2], normal) / deep);
    vec2 lean = clamp(-upright.xy / max(upright.z, 0.05), vec2(-8.0), vec2(8.0)) * deep;
    float turn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) * 6.2831853;
    ivec2 pixels = textureSize(engine_shadow_map, 0);
    float distances = 0.0, found = 0.0;
    for (int i = 0; i < WIDE_SEEKS; i++) {
        float angle = float(i) * 2.39996323 + turn;
        vec2 off = vec2(cos(angle), sin(angle)) * sqrt((float(i) + 0.5) / float(WIDE_SEEKS)) * engine_sun_wide * WIDE_FAR;
        float before = texelFetch(engine_shadow_map, ivec2(ENGINE_STEPS_AT(clamp(at + off * metre, low, high)) * vec2(pixels)), 0).r - depth - dot(off, lean);
        if (before > deep * (engine_sun_pixels[step] + length(off) * 0.1)) { distances += before; found += 1.0; }
    }
    if (found < 0.5) return engine_sun_step(step, alone, depth);
    float reach = max(engine_sun_wide * distances / (found * deep), engine_sun_pixels[step] * 0.8);
    float light = 0.0;
    for (int i = 0; i < WIDE_LOOKS; i++) {
        float angle = float(i) * 2.39996323 + turn;
        vec2 off = vec2(cos(angle), sin(angle)) * sqrt((float(i) + 0.5) / float(WIDE_LOOKS)) * reach;
        light += engine_shadow_at(clamp(at + off * metre, low, high), depth + dot(off, lean));
    }
    return light / float(WIDE_LOOKS);
}

// Where the light falls: the place of the pixel, or the one that a look chose with LIGHT_VERTEX.
vec3 lit_place;
vec3 lit_normal;

#ifdef LIT_FROM_BEHIND
// A thin sheet must not hide the light from itself, so its shadow is asked on the side of the light.
vec3 engine_lit_side() { return dot(lit_normal, LIGHT) < 0.0 ? -lit_normal : lit_normal; }
#else
#define engine_lit_side() lit_normal
#endif

#ifdef DEEP_LIGHT
// Light that went through the body. It has nothing to do with the shadow that rays find on the side of the eye.
vec3 engine_through = vec3(0.0);

// What is left after so many metres. Also right behind the edge the light went a part of the depth.
vec3 engine_left_after(float metres) { return pow(clamp(SSS_TRANSMITTANCE_COLOR.rgb, 0.0001, 0.9999), vec3(max(metres, 0.0) / SSS_TRANSMITTANCE_DEPTH + 0.4)) * SSS_TRANSMITTANCE_COLOR.a; }

// Light spreads in the body, so it does not end where the surface turns away.
float engine_far_side() { return clamp(0.3 - dot(NORMAL, LIGHT), 0.0, 1.0) * (1.0 - METALLIC); }

#ifdef PAGES
vec3 engine_paged_through() {
    vec3 at = engine_page_place((INV_VIEW_MATRIX * vec4(lit_place, 1.0)).xyz);
    float reach = SSS_TRANSMITTANCE_DEPTH * 0.5;
    int level = int(clamp(log2(reach / (3.0 * engine_page_floats(4).x)), engine_page_level(lit_place.z), float(engine_page_row(0).x) - 1.0));
    EnginePage page = engine_page(level, at.xy);
    if (page.level < 0 || at.z >= 1.0 || at.z <= 0.0) return vec3(0.0);
    vec2 size = vec2(textureSize(engine_shadow_map, 0));
    float deep = length(engine_page_floats(3).xyz);
    vec3 sum = vec3(0.0);
    for (int i = 0; i < 8; i++) {
        float angle = float(i) * 2.39996323;
        vec2 off = vec2(cos(angle), sin(angle)) * sqrt((float(i) + 0.5) / 8.0) * max(min(reach, page.metres * 3.0), page.metres);
        sum += engine_left_after((texelFetch(engine_shadow_map, ivec2(engine_page_at(page, at.xy + off) * size), 0).r - at.z) / deep);
    }
    return sum / 8.0;
}
#endif

// How many metres the light of the sun went through the body, by its shadow picture. Below 0 without one.
vec3 engine_sun_through() {
    if (SSS_TRANSMITTANCE_DEPTH <= 0.0 || engine_sun_way.w < 0.5) return vec3(0.0);
#ifdef PAGES
    // What moves has its picture in the steps, and what stands still has it in the pages: the longer way through one of them counts.
    if (engine_half.z > 0u && engine_sun_colour.w < 0.5) return engine_paged_through();
    vec3 paged = engine_half.z > 0u ? engine_paged_through() : vec3(1e9);
#define ENGINE_THROUGH(light) min(light, paged)
#else
#define ENGINE_THROUGH(light) (light)
#endif
    vec4 world = INV_VIEW_MATRIX * vec4(lit_place, 1.0);
    ivec2 size = textureSize(engine_shadow_map, 0);
    for (int step = 0; step < min(int(engine_sun_colour.w), 4); step++) {
        vec3 clip = (engine_sun_views[step] * world).xyz;
        if (max(abs(clip.x), abs(clip.y)) >= 0.98) continue;
        if (clip.z >= 1.0 || clip.z <= 0.0) return ENGINE_THROUGH(vec3(0.0));
        vec2 at = vec2(clip.x * 0.5 + 0.5, 0.5 - clip.y * 0.5), low = vec2(0.0), high = vec2(1.0);
        if (engine_sun_colour.w > 1.5) { low = vec2(step % 2, step / 2) * 0.5; high = low + 0.5; at = low + at * 0.5; }
        float deep = length(vec3(engine_sun_views[step][0].z, engine_sun_views[step][1].z, engine_sun_views[step][2].z));
        float reach = max(SSS_TRANSMITTANCE_DEPTH * 0.5 / engine_sun_pixels[step], 1.0);
        vec3 sum = vec3(0.0);
        for (int i = 0; i < 8; i++) {
            float angle = float(i) * 2.39996323;
            vec2 one = at + vec2(cos(angle), sin(angle)) * sqrt((float(i) + 0.5) / 8.0) * reach * engine_shadow_pixel;
            float first = texelFetch(engine_shadow_map, ivec2(ENGINE_STEPS_AT(clamp(one, low + engine_shadow_pixel, high - engine_shadow_pixel)) * vec2(size)), 0).r;
            sum += engine_left_after((first - clip.z) / deep);
        }
        return ENGINE_THROUGH(sum / 8.0);
    }
    return ENGINE_THROUGH(vec3(0.0));
}

// The same for a lamp with a shadow picture.
vec3 engine_lamp_through(int first, vec3 lamp, float away, bool all_ways) {
    if (SSS_TRANSMITTANCE_DEPTH <= 0.0) return vec3(0.0);
    vec3 world = (INV_VIEW_MATRIX * vec4(lit_place, 1.0)).xyz;
    if (all_ways) {
        vec3 way = world - (INV_VIEW_MATRIX * vec4(lamp, 1.0)).xyz;
        vec3 far = abs(way);
        if (far.x >= far.y && far.x >= far.z) first += way.x > 0.0 ? 0 : 1;
        else if (far.y >= far.z) first += way.y > 0.0 ? 2 : 3;
        else first += way.z > 0.0 ? 4 : 5;
    }
    mat4 view = engine_lamp_views[first];
    vec4 clip = view * vec4(world, 1.0);
    if (clip.w <= 0.0) return vec3(0.0);
    vec2 at = clip.xy / clip.w * vec2(0.5, -0.5) + 0.5;
    if (any(lessThan(at, vec2(0.0))) || any(greaterThan(at, vec2(1.0)))) return vec3(0.0);
    // The depth in the picture is `rest + bent / metres`.
    vec4 row = vec4(view[0].z, view[1].z, view[2].z, view[3].z), last = vec4(view[0].w, view[1].w, view[2].w, view[3].w);
    float rest = dot(row.xyz, last.xyz) / dot(last.xyz, last.xyz), bent = row.w - rest * last.w;
    float side = engine_counts.y, wide = length(vec3(view[0].x, view[1].x, view[2].x));
    vec2 low = vec2(first % int(side), first / int(side));
    float reach = max(SSS_TRANSMITTANCE_DEPTH * 0.25 * wide / clip.w, 1.0 / engine_counts.z);
    ivec2 size = textureSize(engine_lamp_map, 0);
    vec3 sum = vec3(0.0);
    for (int i = 0; i < 8; i++) {
        float angle = float(i) * 2.39996323;
        vec2 one = clamp(at + vec2(cos(angle), sin(angle)) * sqrt((float(i) + 0.5) / 8.0) * reach, 1.0 / engine_counts.z, 1.0 - 1.0 / engine_counts.z);
        float depth = texelFetch(engine_lamp_map, ivec2((low + one) / side * vec2(size)), 0).r;
        float found = abs(depth - rest) < 1e-9 ? clip.w : bent / (depth - rest);
        sum += engine_left_after((clip.w - found) * away / clip.w);
    }
    return sum / 8.0;
}
#endif

#ifdef PAGES
// One level of the pages, and which one it was. `edge`: how much of a coarser level belongs to it.
float engine_page_light(int level, vec3 world, vec3 facing, out float edge, out int used) {
    edge = 0.0;
    EnginePage page = engine_page(level, engine_page_place(world).xy);
    used = page.level;
    if (page.level < 0) return 1.0;
    edge = page.edge;
    vec3 at = engine_page_place(world + facing * max(page.metres * 2.0, 0.004));
    if (at.z >= 1.0 || at.z <= 0.0) return 1.0;
    vec2 pixel = engine_page_floats(5).xy, middle = engine_page_at(page, at.xy);
    if (!engine_soft_shadow) return engine_compared(engine_shadow_map, middle, at.z);
    vec2 reach = pixel * 0.8;
    float light = engine_compared(engine_shadow_map, middle, at.z) * 2.0;
    light += engine_compared(engine_shadow_map, middle + reach * vec2(1.0, 0.3), at.z);
    light += engine_compared(engine_shadow_map, middle + reach * vec2(-0.3, 1.0), at.z);
    light += engine_compared(engine_shadow_map, middle + reach * vec2(-1.0, -0.3), at.z);
    light += engine_compared(engine_shadow_map, middle + reach * vec2(0.3, -1.0), at.z);
    return light / 6.0;
}

// The same for a sun with a width, as `engine_wide_sun_step` does it. A wide rim takes coarser pages.
float engine_wide_pages(int level, vec3 world, vec3 facing) {
    vec4 ways = engine_page_floats(4);
    int coarsest = int(engine_page_row(0).x) - 1;
    float pixel = ways.x * exp2(float(level));
    vec3 at = engine_page_place(world + facing * max(pixel * 2.0, 0.004));
    if (at.z >= 1.0 || at.z <= 0.0) return 1.0;
    vec4 up = engine_page_floats(3);
    float deep = length(up.xyz);
    vec3 upright = vec3(dot(engine_page_floats(1).xyz, facing), dot(engine_page_floats(2).xyz, facing), dot(up.xyz, facing) / deep);
    vec2 lean = clamp(-upright.xy / max(upright.z, 0.05), vec2(-8.0), vec2(8.0)) * deep;
    float turn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) * 6.2831853;
    vec2 size = vec2(textureSize(engine_shadow_map, 0));
    int seek = max(level, int(engine_page_row(0).w));
    float distances = 0.0, found = 0.0;
    for (int i = 0; i < WIDE_SEEKS; i++) {
        float angle = float(i) * 2.39996323 + turn;
        vec2 off = vec2(cos(angle), sin(angle)) * sqrt((float(i) + 0.5) / float(WIDE_SEEKS)) * engine_sun_wide * WIDE_FAR;
        EnginePage page = engine_page(seek, at.xy + off);
        if (page.level < 0) continue;
        float before = texelFetch(engine_shadow_map, ivec2(engine_page_at(page, at.xy + off) * size), 0).r - at.z - dot(off, lean);
        if (before > deep * (page.metres * 2.0 + length(off) * 0.1)) { distances += before; found += 1.0; }
    }
    float edge;
    int used;
    if (found < 0.5) return engine_page_light(level, world, facing, edge, used);
    float reach = max(engine_sun_wide * distances / (found * deep), pixel * 0.8);
    int look = clamp(int(log2(reach / (6.0 * ways.x))), level, coarsest);
    at = engine_page_place(world + facing * max(ways.x * exp2(float(look)) * 2.0, 0.004));
    float light = 0.0;
    for (int i = 0; i < WIDE_LOOKS; i++) {
        float angle = float(i) * 2.39996323 + turn;
        vec2 off = vec2(cos(angle), sin(angle)) * sqrt((float(i) + 0.5) / float(WIDE_LOOKS)) * reach;
        EnginePage page = engine_page(look, at.xy + off);
        light += page.level < 0 ? 1.0 : engine_compared(engine_shadow_map, engine_page_at(page, at.xy + off), at.z + dot(off, lean));
    }
    return light / float(WIDE_LOOKS);
}

float engine_paged_sunlight(vec3 place, vec3 normal) {
    vec3 world = (INV_VIEW_MATRIX * vec4(place, 1.0)).xyz, facing = mat3(INV_VIEW_MATRIX) * normal;
    float end = clamp((engine_page_floats(4).z - length(place)) * 10.0 / engine_page_floats(4).z, 0.0, 1.0);
    if (end <= 0.0) return 1.0;
    float fine = engine_page_level(place.z), edge, last;
    int level = int(fine), used, other;
    // The end of a level goes over into the next one, so that no line is seen.
    float over = smoothstep(0.6, 1.0, fract(fine));
    float light = engine_page_light(level, world, facing, edge, used);
    if (used < 0) return 1.0;
    if (engine_sun_wide > 0.0) light = engine_wide_pages(used, world, facing);
    over = max(used > level ? 0.0 : over, edge);
    if (over > 0.0) {
        float coarse = engine_page_light(used + 1, world, facing, last, other);
        if (other >= 0) {
            if (engine_sun_wide > 0.0) coarse = engine_wide_pages(other, world, facing);
            light = mix(light, coarse, over);
        }
    }
    return mix(1.0, light, end);
}

float engine_stepped_sunlight(vec3 place, vec3 normal);

float engine_sunlight(vec3 place, vec3 normal) {
    if (engine_half.z == 0u || engine_sun_way.w < 0.5) return engine_stepped_sunlight(place, normal);
    float light = engine_paged_sunlight(place, normal);
    return engine_sun_colour.w > 0.5 && light > 0.0 ? min(light, engine_stepped_sunlight(place, normal)) : light;
}
#define engine_sunlight engine_stepped_sunlight
#endif

// 1 in the sun, 0 where something stands before it.
float engine_sunlight(vec3 place, vec3 normal) {
    if (engine_sun_way.w < 0.5) return 1.0;
    int steps = min(int(engine_sun_colour.w), 4);
    vec3 facing = mat3(INV_VIEW_MATRIX) * normal;
    float light = 1.0;
    float missing = 1.0;
    for (int step = 0; step < steps; step++) {
        vec4 world = INV_VIEW_MATRIX * vec4(place + normal * max(engine_sun_pixels[step] * 1.5, steps > 1 ? 0.01 : 0.03), 1.0);
        vec3 clip = (engine_sun_views[step] * world).xyz;
        float rim = max(abs(clip.x), abs(clip.y));
        if (rim >= 1.0) continue;
        // The rim of a step goes over into the next one, so that no line is seen.
        float share = steps > 1 ? clamp((1.0 - rim) * 10.0, 0.0, 1.0) * missing : 1.0;
        vec2 at = vec2(clip.x * 0.5 + 0.5, 0.5 - clip.y * 0.5);
        float open = engine_sun_wide > 0.0 ? engine_wide_sun_step(step, at, clip.z, facing) : engine_sun_step(step, at, clip.z);
        light += share * (open - 1.0);
        missing -= share;
        if (missing < 0.01) break;
    }
    return light;
}
#ifdef PAGES
#undef engine_sunlight
#endif

vec3 engine_tinted(vec3 colour, vec3 place) {
    if (engine_tint_middle.w < 0.5) return colour;
    vec3 at = ((INV_VIEW_MATRIX * vec4(place, 1.0)).xyz - engine_tint_middle.xyz) / engine_tint_extent.xyz + 0.5;
    if (any(lessThan(at, vec3(0.0))) || any(greaterThan(at, vec3(1.0)))) return colour;
    vec4 paint = textureLod(sampler2D(engine_tint, engine_tint_sampler), at.xz, 0.0);
    return mix(colour, paint.rgb, paint.a);
}

float engine_lamp_at(vec2 at, vec2 low, vec2 high, float depth) {
    return engine_compared(engine_lamp_map, clamp(at, low, high), depth);
}

#ifdef HYBRID
// What the lamps with a shadow give before anything stands in their way. Rays take away what does not arrive, see `queries.glsl`.
vec3 engine_lamps_open = vec3(0.0);
// How much of a shadow comes from the pictures and not from rays: all of it for the surroundings, and far away, where rays find nothing any more.
float engine_mapped = 0.0;
// What the picture left of the light of one lamp.
float engine_left_open = 1.0;
float engine_mapped_light(float light) { engine_left_open = mix(1.0, light, engine_mapped); return engine_left_open; }
#define ENGINE_LAMP_MAPS (engine_mapped > 0.0)
#define ENGINE_MAPPED(light) engine_mapped_light(light)
#else
#define ENGINE_LAMP_MAPS true
#define ENGINE_MAPPED(light) light
#endif

// 1 where a lamp shines, 0 where something stands before it.
float engine_lamplight(int first, float metres, vec3 lamp, vec3 place, vec3 normal, float away, bool all_ways) {
    vec3 world = (INV_VIEW_MATRIX * vec4(place + normal * max(away * metres * 2.0, 0.004), 1.0)).xyz;
    if (all_ways) {
        vec3 way = world - (INV_VIEW_MATRIX * vec4(lamp, 1.0)).xyz;
        vec3 far = abs(way);
        if (far.x >= far.y && far.x >= far.z) first += way.x > 0.0 ? 0 : 1;
        else if (far.y >= far.z) first += way.y > 0.0 ? 2 : 3;
        else first += way.z > 0.0 ? 4 : 5;
    }
    vec4 clip = engine_lamp_views[first] * vec4(world, 1.0);
    if (clip.w <= 0.0) return 1.0;
    vec3 seen = clip.xyz / clip.w;
    vec2 at = vec2(seen.x * 0.5 + 0.5, 0.5 - seen.y * 0.5);
    if (any(lessThan(at, vec2(0.0))) || any(greaterThan(at, vec2(1.0)))) return 1.0;
    float side = engine_counts.y;
    float pixel = 1.0 / (engine_counts.z * side);
    vec2 low = vec2(first % int(side), first / int(side)) / side;
    vec2 high = low + 1.0 / side - pixel * 0.5;
    at = low + at / side;
    low += pixel * 0.5;
    if (!engine_soft_shadow) return engine_lamp_at(at, low, high, seen.z);
    float light = 0.0;
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) light += engine_lamp_at(at + vec2(x, y) * pixel, low, high, seen.z);
    return light / 9.0;
}

float engine_brightest(vec3 colour) { return max(colour.r, max(colour.g, colour.b)); }

// Light in steps with a thin soft rim, and one spot of shine with a hard rim.
void engine_toon() {
    float lit = clamp(dot(NORMAL, LIGHT) * min(ATTENUATION, 1.0), 0.0, 1.0) * TOON;
    float soft = clamp(fwidth(lit), 0.01, 0.5);
    float steps = (floor(lit) + smoothstep(0.0, soft * 1.5, fract(lit)) * step(0.0001, lit)) / TOON;
    vec3 light = LIGHT_COLOR * max(ATTENUATION, 1.0);
    DIFFUSE_LIGHT += light * min(steps, 1.0) * (1.0 - METALLIC * 0.5) / PI;
    float size = mix(0.9995, 0.9, ROUGHNESS);
    float spot = dot(NORMAL, normalize(LIGHT + VIEW));
    SPECULAR_LIGHT += light * (1.0 - ROUGHNESS) * smoothstep(size, size + fwidth(spot) * 1.5 + 0.0005, spot) * step(0.0001, lit) * mix(vec3(0.2), ALBEDO, METALLIC);
}

vec2 engine_returned(float roughness, float cosine) {
    vec2 grid = clamp(vec2(sqrt(max(cosine, 0.0)), roughness), 0.0, 1.0) * 8.0;
    ivec2 cell = min(ivec2(grid), ivec2(7));
    vec2 f = grid - vec2(cell);
    int at = 9 * cell.y + cell.x;
    return mix(mix(engine_furnace[at].xy, engine_furnace[at+1].xy, f.x), mix(engine_furnace[at+9].xy, engine_furnace[at+10].xy, f.x), f.y);
}

// How much of the light from all sides comes back as shine.
vec3 engine_shine_here(vec3 base) {
    vec2 back = engine_returned(ROUGHNESS, dot(NORMAL, VIEW));
    return base * (back.x - back.y) + back.y * engine_rim(base);
}

// Sum repeated reflections between facets. The remaining energy may reach the diffuse base.
vec3 engine_facets(vec3 base, float roughness, float cosine, out vec3 extra, out float missing) {
    vec2 reflected = engine_returned(roughness, cosine);
    float r = clamp(roughness, 0.0, 1.0) * 8.0;
    int i = min(int(r), 7);
    float average = mix(engine_furnace[i].z, engine_furnace[i+1].z, r - float(i));
    vec3 fresnel = base + (1.0 - base) / 21.0;
    missing = 1.0 - average;
    extra = (1.0 - reflected.x) * fresnel * fresnel * average / (1.0 - fresnel * missing);
    return clamp(base * reflected.x + (1.0 - base) * reflected.y + extra, 0.0, 1.0);
}

// The usual light: a matt part, and a shine with the GGX shape.
void engine_light() {
    if (TOON > 0.5) { engine_toon(); return; }
    float to_light = dot(NORMAL, LIGHT);
#if defined(LIT_FROM_BEHIND) && !defined(HYBRID)
    if (to_light <= 0.0) DIFFUSE_LIGHT += LIGHT_COLOR * BACKLIGHT * (ATTENUATION / PI);
#endif
    if (to_light <= 0.0 || ATTENUATION <= 0.0) return;
    vec3 light = LIGHT_COLOR * (to_light * ATTENUATION);
    vec3 half_way = normalize(LIGHT + VIEW);
    float to_eye = max(dot(NORMAL, VIEW), 0.0001);
    float to_half = max(dot(NORMAL, half_way), 0.0);
    // In the picture of the surroundings a small shine would become a bright dot elsewhere.
    float rough = max(ROUGHNESS * ROUGHNESS, engine_around_at.w < 0.0 ? 0.15 : 0.002);
    vec3 base = mix(vec3(0.16 * SPECULAR * SPECULAR), ALBEDO, METALLIC);
    vec3 shine = base + (engine_rim(base) - base) * pow(1.0 - clamp(dot(VIEW, half_way), 0.0, 1.0), 5.0);
    vec3 matt = light * (1.0 - shine) * (1.0 - METALLIC) / PI;
    vec3 mirrored = light * engine_mirrors(to_light, to_eye, to_half, rough * rough) * shine;
    if (engine_moment.y > 0.0) {
        vec3 extra;
        float missing;
        vec3 energy = engine_facets(base, ROUGHNESS, to_eye, extra, missing);
        matt = light * (1.0 - energy) * (1.0 - METALLIC) / PI;
        mirrored += light * extra * ((1.0 - engine_returned(ROUGHNESS, to_light).x) / max(missing, 0.00001)) / PI;
    }
    if (engine_brightest(SHEEN) > 0.0) {
        // Fluff shines where one looks along it: the shape of Estevez and Kulla, seen as Neubelt does.
        float fluff = 1.0 / max(SHEEN_ROUGHNESS * SHEEN_ROUGHNESS, 0.01);
        float spread = (2.0 + fluff) * pow(max(1.0 - to_half * to_half, 0.0078), fluff * 0.5) / (2.0 * PI);
        matt *= 1.0 - 0.5 * engine_brightest(SHEEN);
        SPECULAR_LIGHT += light * SHEEN * spread / (4.0 * (to_light + to_eye - to_light * to_eye));
    }
    if (CLEARCOAT > 0.0) {
        float coat_to_light = max(dot(engine_flat_normal, LIGHT), 0.0);
        float coat_rough = max(CLEARCOAT_ROUGHNESS * CLEARCOAT_ROUGHNESS, engine_around_at.w < 0.0 ? 0.15 : 0.002);
        float coat = CLEARCOAT * (0.04 + 0.96 * pow(1.0 - clamp(dot(VIEW, half_way), 0.0, 1.0), 5.0));
        matt *= 1.0 - coat;
        mirrored *= 1.0 - coat;
        SPECULAR_LIGHT += LIGHT_COLOR * (coat_to_light * ATTENUATION * coat) * engine_mirrors(coat_to_light, max(dot(engine_flat_normal, VIEW), 0.0001), max(dot(engine_flat_normal, half_way), 0.0), coat_rough * coat_rough);
    }
#ifdef LIT_FROM_BEHIND
    matt += (LIGHT_COLOR * (ATTENUATION / PI) - matt) * BACKLIGHT;
#endif
    DIFFUSE_LIGHT += matt;
#ifndef NO_GLINT
    SPECULAR_LIGHT += mirrored;
#endif
}

#if defined(LIT_FROM_BEHIND) && defined(HYBRID)
// The ray of a pixel starts on the side of the eye and would meet the sheet itself, so its shadow stays that of the pictures here.
vec3 engine_behind = vec3(0.0);
#define ENGINE_BEHIND(shadow) if (dot(NORMAL, LIGHT) <= 0.0) engine_behind += LIGHT_COLOR * BACKLIGHT * (ATTENUATION * (shadow) / PI)
#else
#define ENGINE_BEHIND(shadow)
#endif

void engine_shine() {
#ifdef HAS_LIGHT
    look_light();
#else
    engine_light();
#endif
}

// 1 in the room of a lamp and 0 behind its walls, for a place that is seen from the lamp. It ends inside the wall, between 1 and 8 centimetres behind its face. `room_numbers` packs the room.
float engine_in_room(vec4 room, float last, float reach, vec3 from) {
    vec3 high = floor(room.xyz / 4096.0);
    vec3 low = room.xyz - high * 4096.0;
    float upper = floor(room.w / 65536.0), third = floor(last / 256.0);
    vec3 part = (vec3(room.w - upper * 65536.0, upper + (last - third * 256.0) * 256.0, third) - 1.0) / 32767.0 - 1.0;
    float along = dot(part, part);
    vec4 turn = vec4(2.0 * part, 1.0 - along) / (1.0 + along);
    vec3 at = mat3(INV_VIEW_MATRIX) * from;
    at += 2.0 * cross(turn.xyz, cross(turn.xyz, at) + turn.w * at);
    vec3 behind = max(at - high * (reach / 4095.0), -at - low * (reach / 4095.0));
    return clamp((0.08 - max(behind.x, max(behind.y, behind.z))) / 0.07, 0.0, 1.0);
}

void engine_lamp_of(vec4 place, vec4 way, vec4 colour, vec4 more) {
    LIGHT = way.xyz;
    ATTENUATION = 1.0;
    LIGHT_COLOR = colour.rgb * PI;
    if (place.w > 0.5) {
        vec3 to = place.xyz - lit_place;
        float away = length(to);
        if (away >= colour.w) return;
        LIGHT = to / max(away, 0.0001);
        float rim = 1.0 - pow(away / colour.w, 4.0);
        ATTENUATION = rim * rim / max(more.w == 2.0 ? away * away : pow(max(away, 0.0001), more.w), 0.0001);
        if (place.w > 1.5) {
            float cone = clamp((dot(way.xyz, LIGHT) - way.w) * more.x, 0.0, 1.0);
            ATTENUATION *= cone * cone;
        }
        if (ATTENUATION <= 0.0) return;
        float room = place.w < 1.5 && more.x > 0.0 && (more.y < 0.0 || fract(more.y) > 0.0) ? engine_in_room(way, more.x, colour.w, lit_place - place.xyz) : 1.0;
#ifdef DEEP_LIGHT
        if (more.y >= 0.0) engine_through += LIGHT_COLOR * engine_lamp_through(int(more.y), place.xyz, away, place.w < 1.5) * (ATTENUATION * engine_far_side() / PI);
#endif
        ENGINE_BEHIND(more.y >= 0.0 ? engine_lamplight(int(more.y), more.z, place.xyz, lit_place, engine_lit_side(), away, place.w < 1.5) : room);
#ifdef MANY_LAMPS
        if (more.y >= 0.0 && ENGINE_LAMP_MAPS) ATTENUATION *= ENGINE_MAPPED(mix(engine_lamplight(int(more.y), more.z, place.xyz, lit_place, engine_lit_side(), away, place.w < 1.5), room, fract(more.y) * 2.0));
#else
        if (more.y >= 0.0 && ENGINE_LAMP_MAPS) ATTENUATION *= ENGINE_MAPPED(engine_lamplight(int(more.y), more.z, place.xyz, lit_place, engine_lit_side(), away, place.w < 1.5));
#endif
        else if (more.y == -1.0) ATTENUATION *= room;
        else if (more.y < 0.0 && ENGINE_LAMP_MAPS) ATTENUATION *= ENGINE_MAPPED(room);
        if (ATTENUATION <= 0.0) return;
    }
    engine_shine();
}

void engine_lamp(int number) {
#ifdef HYBRID
    engine_left_open = 1.0;
    vec3 before = ALBEDO * DIFFUSE_LIGHT + SPECULAR_LIGHT;
#endif
    engine_lamp_of(engine_lamps[number * 4], engine_lamps[number * 4 + 1], engine_lamps[number * 4 + 2], engine_lamps[number * 4 + 3]);
#ifdef HYBRID
    if (engine_lamps[number * 4 + 3].y != -1.0) engine_lamps_open += (ALBEDO * DIFFUSE_LIGHT + SPECULAR_LIGHT - before) * ((1.0 - engine_mapped) / max(engine_left_open, 0.0001));
#endif
}

#ifdef MANY_LAMPS
// What one side of a surface gives to the matt light, when the corners are seen from the lit place. After Eric Heitz and Stephen Hill, "Real-Time Area Lighting: a Journey from Research to Production" (2016).
float engine_side(vec3 a, vec3 b) {
    float x = dot(a, b);
    float y = abs(x);
    float v = (0.8543985 + (0.4965155 + 0.0145206 * y) * y) / (3.4175940 + (4.1616724 + y) * y);
    return (a.x * b.y - a.y * b.x) * (x > 0.0 ? v : 0.5 * inversesqrt(max(1.0 - x * x, 0.0000001)) - v);
}

// The part of all light that comes from the surface with these corners, weighed with the cosine. What is below the horizon does not count.
float engine_surface(vec3 corners[4]) {
    vec3 begin = vec3(1.0, 0.0, 0.0), end = begin;
    float sum = 0.0;
    for (int i = 0; i < 4; i++) {
        vec3 a = corners[i], b = corners[(i + 1) & 3];
        if (a.z <= 0.0 && b.z <= 0.0) continue;
        if (a.z <= 0.0) { a = mix(a, b, a.z / (a.z - b.z)); a.z = 0.0; begin = normalize(a); }
        else if (b.z <= 0.0) { b = mix(a, b, a.z / (a.z - b.z)); b.z = 0.0; end = normalize(b); }
        sum += engine_side(normalize(a), normalize(b));
    }
    return max(sum + engine_side(end, begin), 0.0);
}

// The shine of a surface: a table says how to turn the shine of this roughness into a plain cosine.
float engine_surface_shine(vec3 corners[4], vec3 normal, float roughness) {
    float cosine = clamp(dot(normal, VIEW), 0.0, 1.0);
    vec2 grid = vec2(sqrt(1.0 - cosine), clamp(roughness, engine_around_at.w < 0.0 ? 0.39 : 0.045, 1.0)) * 15.0;
    ivec2 cell = min(ivec2(grid), ivec2(14));
    vec2 f = grid - vec2(cell);
    int at = 2 + 16 * cell.y + cell.x;
    vec4 lobe = mix(mix(uintBitsToFloat(engine_crowd[at]), uintBitsToFloat(engine_crowd[at + 1]), f.x), mix(uintBitsToFloat(engine_crowd[at + 16]), uintBitsToFloat(engine_crowd[at + 17]), f.x), f.y);
    vec3 across = VIEW - normal * dot(normal, VIEW);
    across = dot(across, across) > 0.000001 ? normalize(across) : normalize(cross(normal, abs(normal.x) < 0.7 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
    vec3 up = cross(normal, across);
    vec3 turned[4];
    for (int i = 0; i < 4; i++) {
        vec3 to = vec3(dot(corners[i], across), dot(corners[i], up), dot(corners[i], normal));
        turned[i] = vec3(lobe.x * to.x + lobe.y * to.z, to.y, lobe.z * to.x + lobe.w * to.z);
    }
    return engine_surface(turned);
}

float engine_surface_matt(vec3 corners[4], vec3 normal) {
    vec3 across = normalize(cross(normal, abs(normal.x) < 0.7 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
    vec3 up = cross(normal, across);
    vec3 turned[4];
    for (int i = 0; i < 4; i++) turned[i] = vec3(dot(corners[i], across), dot(corners[i], up), dot(corners[i], normal));
    return engine_surface(turned);
}

// A panel or a tube. A look with a light of its own, and one in steps, gets it as a point in the middle.
void engine_wide_lamp(vec4 place, vec4 way, vec4 colour, vec4 more) {
    vec3 to = place.xyz - lit_place;
    float away = length(to);
    if (away >= colour.w) return;
    float rim = 1.0 - pow(away / colour.w, 4.0);
    vec3 facing = way.xyz, side;
    if (place.w > 3.5) {
        side = way.xyz;
        facing = to - side * dot(to, side);
        facing /= max(length(facing), 0.0001);
    } else {
        if (dot(to, facing) <= 0.0) return;
        float s = facing.z >= 0.0 ? 1.0 : -1.0;
        float a = -1.0 / (s + facing.z), b = facing.x * facing.y * a;
        side = cos(more.w) * vec3(1.0 + s * facing.x * facing.x * a, s * b, -s * facing.x) + sin(more.w) * vec3(b, s + facing.y * facing.y * a, -facing.y);
    }
    vec3 x = side * way.w, y = cross(facing, side) * more.x;
    vec3 corners[4] = vec3[4](to + x + y, to - x + y, to - x - y, to + x - y);
    float lit = rim * rim;
#ifdef DEEP_LIGHT
    if (more.y >= 0.0) {
        LIGHT = (place.xyz - lit_place) / max(away, 0.0001);
        engine_through += colour.rgb * engine_lamp_through(int(more.y), place.xyz, away, place.w > 3.5) * (lit * engine_far_side() * engine_surface_matt(corners, LIGHT));
    }
#endif
    if (more.y >= 0.0 && ENGINE_LAMP_MAPS) lit *= ENGINE_MAPPED(mix(engine_lamplight(int(more.y), more.z, place.xyz, lit_place, lit_normal, away, place.w > 3.5), 1.0, fract(more.y) * 2.0));
    if (lit <= 0.0) return;
    vec3 light = colour.rgb * lit;
#ifdef HAS_LIGHT
    bool wide = false;
#else
    bool wide = TOON <= 0.5;
#endif
    if (!wide) {
        LIGHT = to / max(away, 0.0001);
        LIGHT_COLOR = light;
        ATTENUATION = 4.0 * way.w * more.x * abs(dot(LIGHT, facing)) / max(away * away, 0.0001);
        engine_shine();
        return;
    }
    vec3 base = mix(vec3(0.16 * SPECULAR * SPECULAR), ALBEDO, METALLIC);
    vec3 back = engine_shine_here(base);
    if (engine_moment.y > 0.0) {
        vec3 extra;
        float missing;
        back = engine_facets(base, ROUGHNESS, max(dot(NORMAL, VIEW), 0.0001), extra, missing);
    }
    vec3 matt = light * (1.0 - back) * ((1.0 - METALLIC) * engine_surface_matt(corners, NORMAL));
    vec3 mirrored = light * back * engine_surface_shine(corners, NORMAL, ROUGHNESS);
    if (engine_brightest(SHEEN) > 0.0) {
        SPECULAR_LIGHT += light * SHEEN * (engine_surface_shine(corners, NORMAL, 1.0) * pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0) * 0.5);
        matt *= 1.0 - 0.5 * engine_brightest(SHEEN);
    }
    if (CLEARCOAT > 0.0) {
        float coat = CLEARCOAT * (0.04 + 0.96 * pow(1.0 - max(dot(engine_flat_normal, VIEW), 0.0), 5.0));
        matt *= 1.0 - coat;
        mirrored = mirrored * (1.0 - coat) + light * (coat * engine_surface_shine(corners, engine_flat_normal, CLEARCOAT_ROUGHNESS));
    }
#ifdef LIT_FROM_BEHIND
    matt += light * BACKLIGHT * engine_surface_matt(corners, -NORMAL);
#endif
    DIFFUSE_LIGHT += matt;
#ifndef NO_GLINT
    SPECULAR_LIGHT += mirrored;
#endif
}

void engine_crowd_lamp(uint number) {
    uint row = 258u + number * 4u;
    vec4 place = uintBitsToFloat(engine_crowd[row]);
#ifdef HYBRID
    engine_left_open = 1.0;
    vec3 before = ALBEDO * DIFFUSE_LIGHT + SPECULAR_LIGHT;
#endif
    if (place.w > 2.5) engine_wide_lamp(place, uintBitsToFloat(engine_crowd[row + 1u]), uintBitsToFloat(engine_crowd[row + 2u]), uintBitsToFloat(engine_crowd[row + 3u]));
    else engine_lamp_of(place, uintBitsToFloat(engine_crowd[row + 1u]), uintBitsToFloat(engine_crowd[row + 2u]), uintBitsToFloat(engine_crowd[row + 3u]));
#ifdef HYBRID
    if (uintBitsToFloat(engine_crowd[row + 3u].y) != -1.0) engine_lamps_open += (ALBEDO * DIFFUSE_LIGHT + SPECULAR_LIGHT - before) * ((1.0 - engine_mapped) / max(engine_left_open, 0.0001));
#endif
}

// All lamps that reach the cell of this pixel: 20 cells across, 12 down and 24 into the depth.
void engine_crowd_lamps() {
    uvec4 rows = engine_crowd[0];
    vec2 depth = uintBitsToFloat(engine_crowd[1].xy);
    for (uint i = 0u; i < rows.x; i++) engine_crowd_lamp(i);
    float away = -lit_place.z;
    int layer = away <= depth.x ? 0 : min(int(1.0 + log(away / depth.x) * depth.y), 23);
    ivec2 at = clamp(ivec2(gl_FragCoord.xy / VIEWPORT_SIZE * vec2(20.0, 12.0)), ivec2(0), ivec2(19, 11));
    uint cell = uint((layer * 12 + at.y) * 20 + at.x);
    uint part = engine_crowd[rows.y + cell / 4u][cell % 4u];
    uint first = part >> 12u, end = first + (part & 4095u);
    for (uint i = first; i < end; i++) {
        uint two = engine_crowd[rows.z + i / 8u][(i / 2u) % 4u];
        engine_crowd_lamp(i % 2u == 0u ? two & 65535u : two >> 16u);
    }
}
#endif

vec3 engine_room_way(vec3 from, vec3 room, vec3 way) {
    vec3 ray = mix(way, vec3(0.000001), lessThan(abs(way), vec3(0.000001)));
    vec3 walls = (room * sign(ray) - from) / ray;
    return from + way * max(min(walls.x, min(walls.y, walls.z)), 0.0);
}

vec3 engine_sky_seen(vec3 way, float rough) {
    vec3 world = mat3(INV_VIEW_MATRIX) * way;
    vec3 point = (INV_VIEW_MATRIX * vec4(lit_place, 1.0)).xyz;
    if (engine_around_room.w > 0.0) {
        vec3 light = vec3(0.0);
        float total = 0.0;
        for (int i = 0; i < min(int(engine_around_room.w), 4); i++) {
            vec4 centre = engine_probes[2 * i];
            vec3 room = engine_probes[2 * i + 1].xyz;
            vec3 from = point - centre.xyz;
            vec3 inside = room - abs(from);
            float edge = min(inside.x, min(inside.y, inside.z));
            if (edge < 0.0) continue;
            float weight = max(0.00001, smoothstep(0.0, 1.0, edge));
            light += weight * engine_around_seen(engine_room_way(from, room, world), rough, centre.w);
            total += weight;
        }
        if (total > 0.0) return light / total;
    }
    vec3 seen;
    if (engine_around_at.w < 0.5) seen = engine_sky_light(engine_dome_top.rgb, engine_dome_middle.rgb, engine_dome_ground.rgb, world, rough);
    else seen = engine_around_seen(engine_around_at.w > 1.5 ? engine_room_way(point - engine_around_at.xyz, engine_around_room.xyz, world) : world, rough, 0.0) * engine_around_share.x;
    if (engine_dome_top.w < 0.5) return seen;
    return mix(seen, engine_sky_light(engine_sky_top.rgb, engine_sky_middle.rgb, engine_sky_ground.rgb, world, rough), smoothstep(0.1, 0.6, rough));
}

// A local reflection never supplies diffuse light.
vec3 engine_sky_matt(vec3 normal) {
    vec3 world = mat3(INV_VIEW_MATRIX) * normal;
    if (engine_around_at.w > 0.5 && engine_around_share.y >= 1.0) return engine_around_light(5, world, 0.0) * engine_around_share.x;
    vec3 sky = engine_sky_light(engine_sky_top.rgb, engine_sky_middle.rgb, engine_sky_ground.rgb, world, 1.0);
    return engine_around_at.w < 0.5 ? sky : mix(sky, engine_around_light(5, world, 0.0) * engine_around_share.x, engine_around_share.y);
}

// Turns the normal by a picture whose green part points up; the ways of the picture on the surface come from the neighbour pixels.
vec3 engine_bump(vec3 normal, vec3 texel, vec2 at, float much) {
    vec3 across = dFdx(seen_place);
    vec3 up = -dFdy(seen_place);
    vec2 at_across = dFdx(at);
    vec2 at_up = -dFdy(at);
    vec3 side = cross(up, normal);
    vec3 other = cross(normal, across);
    vec3 x = side * at_across.x + other * at_up.x;
    vec3 y = side * at_across.y + other * at_up.y;
    float size = max(dot(x, x), dot(y, y));
    if (size <= 0.0) return normal;
    vec3 turn = texel * 2.0 - 1.0;
    turn = vec3(turn.x * much, -turn.y * much, max(turn.z, 0.001));
    return normalize(mat3(x * inversesqrt(size), y * inversesqrt(size), normal) * turn);
}

// How much fog lies before a place that the camera sees, and its colour.
vec4 engine_fog_before(vec3 place) {
    if (engine_fog.w <= 0.0) return vec4(0.0);
    vec3 from = engine_parallel ? vec3(place.xy, 0.0) : vec3(0.0);
    vec3 way = mat3(INV_VIEW_MATRIX) * (place - from);
    float far = length(way);
    way /= max(far, 0.0001);
    vec3 eye = (INV_VIEW_MATRIX * vec4(from, 1.0)).xyz;
    vec2 span = engine_fog_span(eye, way, far);
    return vec4(engine_fog_colour(way), engine_fog_amount(eye.y + way.y * span.x, way, span.y));
}

#if defined(SOLID) && !defined(DEPTH_ONLY)
// How much rain falls to a place: none under a roof.
float engine_rained_on(vec3 world) {
    int tile = int(engine_moment.w) - 1;
    if (tile < 0) return 1.0;
    float side = engine_counts.y, pixel = 1.0 / (engine_counts.z * side), open = 0.0;
    float metre = 0.5 * length(vec3(engine_lamp_views[tile][0].x, engine_lamp_views[tile][1].x, engine_lamp_views[tile][2].x)) / side;
    // The rain does not fall quite straight: the rim is a quarter of a metre wide to each side.
    float reach = max(0.25 * metre, pixel);
    // A little out of the surface, so that no wall and no slope is its own roof.
    vec3 out_of = mat3(INV_VIEW_MATRIX) * engine_flat_normal;
    world += vec3(out_of.xz * (reach + pixel) / metre, 0.12 + 0.12 * out_of.y).xzy;
    vec3 seen = (engine_lamp_views[tile] * vec4(world, 1.0)).xyz;
    float near = clamp((1.0 - max(abs(seen.x), abs(seen.y))) * 10.0, 0.0, 1.0);
    if (near <= 0.0) return 1.0;
    vec2 low = vec2(tile % int(side), tile / int(side)) / side, high = low + 1.0 / side - pixel * 0.5;
    vec2 at = low + (seen.xy * vec2(0.5, -0.5) + 0.5) / side;
    low += pixel * 0.5;
    for (int i = 0; i < 8; i++) {
        float angle = float(i) * 2.39996323;
        open += engine_lamp_at(at + vec2(cos(angle), sin(angle)) * (sqrt((float(i) + 0.5) / 8.0) * reach), low, high, seen.z);
    }
    return mix(1.0, open / 8.0, near);
}

void engine_wetted() {
    float wet = clamp(engine_rain.x * WETNESS, 0.0, 1.0);
    if (wet <= 0.0) return;
    vec3 world = (INV_VIEW_MATRIX * vec4(seen_place, 1.0)).xyz;
    wet *= engine_rained_on(world);
    if (wet <= 0.0) return;
    mat3 view = mat3(VIEW_MATRIX);
    vec3 water = engine_water(wet, dot(engine_flat_normal, view * vec3(0.0, 1.0, 0.0)), world.xz + engine_rain.zw, engine_rain.y, engine_moment.x, length(seen_place), ALBEDO, ROUGHNESS, METALLIC, SPECULAR);
    if (water.x > 0.0) NORMAL = normalize(mix(NORMAL, engine_flat_normal, water.x));
    if (water.yz != vec2(0.0)) NORMAL = normalize(NORMAL + view * vec3(water.y, 0.0, water.z));
}
#endif

float engine_brightness(vec3 light) { return dot(light, vec3(0.2126, 0.7152, 0.0722)); }

void main() {
    FRONT_FACING = gl_FrontFacing;
    NORMAL = normalize(seen_normal);
    if (!gl_FrontFacing) NORMAL = -NORMAL;
    COLOR = seen_colour;
    UV = seen_uvs.xy;
    UV2 = seen_uvs.zw;
    VERTEX = seen_place;
    VIEW = engine_parallel ? vec3(0.0, 0.0, 1.0) : -normalize(seen_place);
    INSTANCE_CUSTOM = seen_custom;
    FRAGCOORD = gl_FragCoord;
    SCREEN_UV = gl_FragCoord.xy / VIEWPORT_SIZE;
#ifdef KNOWS_PLACE
    MODEL_MATRIX = transpose(mat4(seen_row_x, seen_row_y, seen_row_z, vec4(0.0, 0.0, 0.0, 1.0)));
    MODELVIEW_MATRIX = VIEW_MATRIX * MODEL_MATRIX;
#endif
    take_varyings();
#ifdef MOVED_LIGHT
    LIGHT_VERTEX = seen_place;
#endif
    engine_flat_normal = NORMAL;
#ifdef HAS_FRAGMENT
    look_fragment();
#endif
#if defined(BUMPED) && !defined(DEPTH_ONLY)
    NORMAL = engine_bump(NORMAL, NORMAL_MAP, UV, NORMAL_MAP_DEPTH);
#endif
#ifdef SCISSOR
    if (ALPHA < ALPHA_SCISSOR_THRESHOLD) discard;
#endif
#ifdef MOVED_LIGHT
    lit_place = LIGHT_VERTEX;
    lit_normal = NORMAL;
    if (!engine_parallel) VIEW = -normalize(lit_place);
#else
    lit_place = seen_place;
    lit_normal = normalize(seen_normal);
#endif
#ifndef DEPTH_ONLY
#if defined(SOLID) && !defined(UNSHADED)
    if (engine_rain.x > 0.0) engine_wetted();
#endif
    vec3 around = vec3(0.0);
#ifdef HYBRID
    painted_sun = vec4(0.0);
    painted_glint = vec4(0.0);
    painted_environment = vec4(0.0);
#endif
#ifdef UNSHADED
    painted_light = vec4(ALBEDO + EMISSION, ALPHA);
#else
    ALBEDO = engine_tinted(ALBEDO, lit_place);
    LIGHT = engine_sun_way.xyz;
    LIGHT_COLOR = engine_sun_colour.rgb * PI;
#ifdef AIR
    LIGHT_COLOR *= engine_air_sunlight((INV_VIEW_MATRIX * vec4(lit_place, 1.0)).xyz);
#endif
#ifdef HYBRID
    float engine_ray_reach = uintBitsToFloat(engine_half.y);
    engine_mapped = engine_around_at.w < 0.0 ? 1.0 : engine_ray_reach > 0.0 ? smoothstep(0.7, 0.95, length(lit_place) / engine_ray_reach) : 0.0;
    ATTENUATION = 1.0;
    ENGINE_BEHIND(engine_sunlight(lit_place, engine_lit_side()));
    ATTENUATION = engine_mapped > 0.0 ? mix(1.0, engine_sunlight(lit_place, lit_normal), engine_mapped) : 1.0;
    float open_sun = ATTENUATION;
    vec3 before_sun = ALBEDO * DIFFUSE_LIGHT + SPECULAR_LIGHT;
    engine_shine();
    painted_sun.rgb = (ALBEDO * DIFFUSE_LIGHT + SPECULAR_LIGHT - before_sun) * ((1.0 - engine_mapped) / max(open_sun, 0.0001));
#else
    ATTENUATION = engine_sunlight(lit_place, engine_lit_side());
    engine_shine();
#endif
#ifdef DEEP_LIGHT
    engine_through += LIGHT_COLOR * engine_sun_through() * (engine_far_side() / PI);
#endif
#ifdef MANY_LAMPS
    if (engine_counts.w > 0.5) engine_crowd_lamps();
    else
#endif
    for (int i = 0; i < min(int(engine_counts.x), 64); i++) engine_lamp(i);
#ifdef DEEP_LIGHT
    DIFFUSE_LIGHT += engine_through;
#endif
#if defined(LIT_FROM_BEHIND) && defined(HYBRID)
    DIFFUSE_LIGHT += engine_behind;
#endif
#ifdef DARK_IN_LIGHT
    float left = mix(1.0, AO, AO_LIGHT_AFFECT);
    DIFFUSE_LIGHT *= left;
    SPECULAR_LIGHT *= left;
#ifdef HYBRID
    painted_sun.rgb *= left;
    engine_lamps_open *= left;
#endif
#endif
#ifndef NO_AMBIENT
#ifdef OWN_IRRADIANCE
    vec3 matt = mix(engine_sky_matt(NORMAL), IRRADIANCE.rgb, IRRADIANCE.a) * (AO * (1.0 - METALLIC));
#else
    vec3 matt = engine_sky_matt(NORMAL) * (AO * (1.0 - METALLIC));
#endif
    vec3 weight = engine_shine_here(mix(vec3(0.16 * SPECULAR * SPECULAR), ALBEDO, METALLIC)) * AO;
    if (engine_moment.y > 0.0) {
        vec3 extra;
        float missing;
        vec3 energy = engine_facets(mix(vec3(0.16 * SPECULAR * SPECULAR), ALBEDO, METALLIC), ROUGHNESS, dot(NORMAL, VIEW), extra, missing);
        matt *= 1.0 - energy;
        weight = energy * AO;
    }
    vec3 shine = engine_sky_seen(reflect(-VIEW, NORMAL), ROUGHNESS) * weight;
    if (TOON > 0.5) shine *= METALLIC;
#ifdef HYBRID
    float reflectivity = (TOON > 0.5 ? METALLIC : 1.0) * (1.0 - smoothstep(0.45, 0.75, ROUGHNESS));
    painted_glint.rgb = weight * reflectivity;
    painted_environment.rgb = shine * (1.0 - smoothstep(0.45, 0.75, ROUGHNESS));
#endif
    if (engine_brightest(SHEEN) > 0.0) shine += SHEEN * engine_sky_matt(NORMAL) * (pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * AO);
    if (CLEARCOAT > 0.0) {
        float coat = CLEARCOAT * (0.04 + 0.96 * pow(1.0 - clamp(dot(engine_flat_normal, VIEW), 0.0, 1.0), 5.0));
        matt *= 1.0 - coat;
#ifdef HYBRID
        painted_glint.rgb *= 1.0 - coat;
        painted_environment.rgb *= 1.0 - coat;
#endif
        shine = shine * (1.0 - coat) + engine_sky_seen(reflect(-VIEW, engine_flat_normal), CLEARCOAT_ROUGHNESS) * coat * AO;
    }
    around = ALBEDO * matt + shine;
    DIFFUSE_LIGHT += matt;
    SPECULAR_LIGHT += shine;
#endif
    painted_light = vec4(ALBEDO * DIFFUSE_LIGHT + SPECULAR_LIGHT + EMISSION, ALPHA);
#endif
#ifndef NO_FOG
#ifdef AIR
    vec3 air_light, air_through;
    vec3 air_way = mat3(INV_VIEW_MATRIX) * (engine_parallel ? vec3(0.0, 0.0, lit_place.z) : lit_place);
    engine_air_before(normalize(air_way), length(air_way), air_light, air_through);
#ifdef ADDED
    painted_light.rgb *= air_through;
#elif defined(MULTIPLIED)
    painted_light.rgb = mix(vec3(1.0), painted_light.rgb, air_through);
#else
    painted_light.rgb = painted_light.rgb * air_through + air_light;
    around *= air_through;
#ifdef HYBRID
    painted_sun.rgb *= air_through;
    engine_lamps_open *= air_through;
    painted_glint.rgb *= air_through;
    painted_environment.rgb *= air_through;
#endif
#endif
#endif
    vec4 fog = engine_fog_before(lit_place);
#ifdef ADDED
    painted_light.rgb *= 1.0 - fog.a;
#elif defined(MULTIPLIED)
    painted_light.rgb = mix(painted_light.rgb, vec3(1.0), fog.a);
#else
    painted_light.rgb = mix(painted_light.rgb, fog.rgb, fog.a);
    around *= 1.0 - fog.a;
#ifdef HYBRID
    painted_sun.rgb *= 1.0 - fog.a;
    engine_lamps_open *= 1.0 - fog.a;
    painted_glint.rgb *= 1.0 - fog.a;
    painted_environment.rgb *= 1.0 - fog.a;
#endif
#endif
#endif
#ifdef SOLID
    // How much of the light comes from everywhere: dark corners take only from that.
    painted_light.a = engine_tint_extent.w > 0.5 ? 1.0 : clamp(engine_brightness(around) / max(engine_brightness(painted_light.rgb), 0.0001), 0.0, 1.0);
    painted_normal = vec4(NORMAL * 0.5 + 0.5, ROUGHNESS);
#ifdef HYBRID
    // All of it, and the parts of red and green, in what the other three leave free.
    painted_sun.a = engine_lamps_open.r + engine_lamps_open.g + engine_lamps_open.b;
    vec3 engine_lamps_parts = clamp(engine_lamps_open / max(painted_sun.a, 0.000001), 0.0, 1.0);
    painted_environment.a = engine_lamps_parts.r;
    painted_glint.a = engine_lamps_parts.g;
#endif
#ifdef MOTION
#ifdef SAMPLED_LIGHTS
#ifdef UNSHADED
    painted_albedo = vec4(0.0);
#else
    // Metal keeps the colour of its shine and has no alpha; all else keeps its matt colour, and how much of its light the fog lets through.
    painted_albedo = METALLIC > 0.9 ? vec4(ALBEDO, 0.0) : vec4(ALBEDO * (1.0 - METALLIC), 1.0);
#ifndef NO_FOG
    painted_albedo *= 1.0 - fog.a;
#ifdef AIR
    painted_albedo *= vec4(air_through, dot(air_through, vec3(1.0 / 3.0)));
#endif
#endif
#endif
#endif
    painted_motion = (seen_now.xy / seen_now.w - seen_before.xy / seen_before.w) * 0.5;
#endif
#endif
#endif
}
#endif
