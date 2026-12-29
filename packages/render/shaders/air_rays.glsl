// The air in pictures of rays: what `air_seen.glsl` names comes from the rows, see `Renderer.air_rows`.
layout(set = 0, binding = AIR) uniform texture2D engine_air_map;
#ifdef SMOOTH_AT
layout(set = 0, binding = SMOOTH_AT) uniform sampler engine_tint_sampler;
#else
#define engine_tint_sampler tiled
#endif
const int AIR_ROWS = 1280;
#define INV_VIEW_MATRIX mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(rows[AIR_ROWS].xyz, 1.0))
#define engine_air rows[AIR_ROWS + 1]
#define engine_air_up rows[AIR_ROWS + 2]
#define engine_air_sun rows[AIR_ROWS + 3]
#define engine_shade_right rows[AIR_ROWS + 4]
#define engine_shade_ahead rows[AIR_ROWS + 5]
