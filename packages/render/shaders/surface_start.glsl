// What a look reads and sets. The names are those of Godot's shading language.
vec3 VERTEX, NORMAL, TANGENT = vec3(1.0, 0.0, 0.0), BINORMAL = vec3(0.0, 0.0, 1.0), VIEW;
vec4 COLOR, CUSTOM0, CUSTOM1, CUSTOM2, CUSTOM3, INSTANCE_CUSTOM, POSITION, FRAGCOORD;
vec2 UV, UV2, SCREEN_UV, POINT_COORD;
mat4 MODEL_MATRIX, MODELVIEW_MATRIX;
mat3 MODEL_NORMAL_MATRIX;
vec3 NODE_POSITION_WORLD;
#define AT_CUBEMAP_PASS (engine_around_at.w < 0.0)
#define CAMERA_POSITION_WORLD (INV_VIEW_MATRIX[3].xyz)
int INSTANCE_ID, VERTEX_ID;
bool FRONT_FACING;
vec3 ALBEDO = vec3(1.0), EMISSION = vec3(0.0), LIGHT, LIGHT_COLOR, DIFFUSE_LIGHT = vec3(0.0), SPECULAR_LIGHT = vec3(0.0);
vec3 NORMAL_MAP = vec3(0.5, 0.5, 1.0);
float ALPHA = 1.0, NORMAL_MAP_DEPTH = 1.0, AO = 1.0, ROUGHNESS = 1.0, SPECULAR = 0.5, METALLIC = 0.0, ATTENUATION = 1.0, ALPHA_SCISSOR_THRESHOLD = 0.0;
// Lacquer over the surface, the fluff of cloth, and in how many steps a drawn figure gets its light (0 for the usual light).
// The light from everywhere that a look counts itself: its fourth number is how much of it stands in the place of that of the sky. And how much `AO` takes from lamps and the sun.
vec4 IRRADIANCE = vec4(0.0);
float AO_LIGHT_AFFECT = 0.0;
// The light that a thin thing, such as a leaf, lets through from its other side.
vec3 BACKLIGHT = vec3(0.0);
// Light that goes through a thick thing, such as an ear or a candle: what is left of it after the depth, in metres.
vec4 SSS_TRANSMITTANCE_COLOR = vec4(0.0);
float SSS_TRANSMITTANCE_DEPTH = 0.0;
// How much of the rain of `scene.wet` reaches the surface.
float WETNESS = 1.0;
float CLEARCOAT = 0.0, CLEARCOAT_ROUGHNESS = 0.05, SHEEN_ROUGHNESS = 0.4, TOON = 0.0;
vec3 SHEEN = vec3(0.0);
vec3 engine_flat_normal;

#ifdef IN_FRAGMENT
#ifdef COMPARED_BY_HAND
// The card of the iPhone simulator has no sampler that compares. This gives what the sampler gives elsewhere.
float engine_compared(texture2D map, vec2 at, float depth) {
    ivec2 last = textureSize(map, 0) - 1;
    vec2 place = at * vec2(last + 1) - 0.5;
    ivec2 low = ivec2(floor(place));
    vec2 share = place - vec2(low);
    vec4 depths;
    for (int i = 0; i < 4; i++) depths[i] = texelFetch(map, clamp(low + ivec2(i % 2, i / 2), ivec2(0), last), 0).r;
    vec4 open = step(depths, vec4(depth));
    return mix(mix(open.x, open.y, share.x), mix(open.z, open.w, share.x), share.y);
}
#else
#define engine_compared(map, at, depth) textureLod(sampler2DShadow(map, engine_shadow_compare), vec3(at, depth), 0.0)
#endif

vec3 engine_spots_in_air(vec3 world) {
    vec3 point = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
    vec3 sum = vec3(0.0);
    for (int i = 0; i < min(int(engine_counts.x), 64); i++) {
        vec4 lamp = engine_lamps[i * 4];
        vec4 more = engine_lamps[i * 4 + 3];
        if (lamp.w < 1.5 || more.y < 0.0) continue;
        vec4 way = engine_lamps[i * 4 + 1], light = engine_lamps[i * 4 + 2];
        vec3 delta = lamp.xyz - point;
        float d = length(delta);
        if (d >= light.w || d < 0.05) continue;
        float cone = clamp((dot(way.xyz, delta / d) - way.w) * more.x, 0.0, 1.0);
        if (cone <= 0.0) continue;
        int tile = int(more.y);
        vec4 clip = engine_lamp_views[tile] * vec4(world, 1.0);
        vec3 at = clip.xyz / clip.w;
        if (clip.w <= 0.0 || max(abs(at.x), abs(at.y)) > 1.0) continue;
        int side = int(engine_counts.y);
        vec2 uv = clamp(at.xy * vec2(0.5, -0.5) + 0.5, 0.5 / engine_counts.z, 1.0 - 0.5 / engine_counts.z);
        uv = (uv + vec2(tile % side, tile / side)) / float(side);
        float fade = cone * (1.0 - pow(d / light.w, 4.0));
        sum += light.rgb * (engine_compared(engine_lamp_map, uv, at.z) * fade * fade / max(0.25, d * d));
    }
    return sum;
}
// The pages of `pages_seen.glsl` stand here.
#ifdef PAGES
#define ENGINE_STEPS_AT(at) vec2((at).x, (at).y * uintBitsToFloat(engine_half.w))
#define engine_sun_in_air engine_stepped_in_air
#else
#define ENGINE_STEPS_AT(at) (at)
#endif
// 1 where the sun shines on the air at a place of the world, 0 in a shadow.
float engine_sun_in_air(vec3 world) {
    if (engine_sun_way.w < 0.5) return 1.0;
    for (int step = 0; step < min(int(engine_sun_colour.w), 4); step++) {
        vec3 clip = (engine_sun_views[step] * vec4(world, 1.0)).xyz;
        if (max(abs(clip.x), abs(clip.y)) > 0.97) continue;
        if (clip.z >= 1.0 || clip.z <= 0.0) return 1.0;
        vec2 at = vec2(clip.x * 0.5 + 0.5, 0.5 - clip.y * 0.5);
        if (engine_sun_colour.w > 1.5) at = (vec2(step % 2, step / 2) + at) * 0.5;
        return engine_compared(engine_shadow_map, ENGINE_STEPS_AT(at), clip.z);
    }
    return 1.0;
}
#ifdef PAGES
#undef engine_sun_in_air
float engine_sun_in_air(vec3 world) {
    float light = engine_stepped_in_air(world);
    return engine_half.z > 0u && engine_sun_way.w > 0.5 ? min(light, engine_paged_in_air(world)) : light;
}
#endif
#endif

#ifdef MOVED_LIGHT
vec3 LIGHT_VERTEX;
#endif
// Where `vertex()` put the corner in the picture before, and the TIME of that picture.
#ifdef TELLS_OLD
vec3 OLD_VERTEX;
#endif
#define OLD_TIME engine_moment.z
#ifdef IN_VERTEX
#define fwidth(x) (x)
#define dFdx(x) (x)
#define dFdy(x) (x)
#endif
#ifdef MOTION
#define PLACE_AT 7
#else
#define PLACE_AT 5
#endif
#ifdef KNOWS_PLACE
#define FIRST_VARYING PLACE_AT + 3
#else
#define FIRST_VARYING PLACE_AT
#endif

