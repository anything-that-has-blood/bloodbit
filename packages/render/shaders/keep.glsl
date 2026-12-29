#ifdef IN_FRAGMENT
// Keeps light and surface data for the next frame.
layout(set = 0, binding = 0) uniform texture2D light;
layout(set = 0, binding = 1) uniform texture2D facts;
layout(location = 0) out vec4 kept_light;
layout(location = 1) out vec4 kept_facts;
#ifdef LAMPS
layout(set = 0, binding = 2) uniform texture2D shade;
layout(location = 2) out vec4 kept_shade;
#endif

void main() {
    kept_light = texelFetch(light, ivec2(gl_FragCoord.xy), 0);
    kept_facts = texelFetch(facts, ivec2(gl_FragCoord.xy), 0);
#ifdef LAMPS
    kept_shade = texelFetch(shade, ivec2(gl_FragCoord.xy), 0);
#endif
}
#endif
