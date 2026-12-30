#ifdef IN_FRAGMENT
layout(set = 0, binding = 0) uniform texture2D lights;
layout(set = 0, binding = 1) uniform texture2D guides;
layout(set = 0, binding = 2) uniform texture2D depths;
layout(set = 0, binding = 3) uniform texture2D normals;
#ifdef MANY
layout(set = 0, binding = 4) uniform texture2DMS albedo;
#else
layout(set = 0, binding = 4) uniform texture2D albedo;
#endif
layout(location = 0) out vec4 painted;

// Metal has no alpha there: its colour is that of its shine.
vec3 matt_of(vec4 kept) { return kept.a > 0.0 ? kept.rgb : vec3(0.0); }

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    float depth = texelFetch(depths, pixel, 0).r;
    painted = vec4(0.0);
    if (depth <= 0.0) return;
    vec3 normal = mat3(screen_world) * normalize(texelFetch(normals, pixel, 0).xyz * 2.0 - 1.0);
    vec3 sum = vec3(0.0);
    float total = 0.0;
    int radius = screen_bounce.w > 0.0 ? 3 : 1;
    for (int y = -radius; y <= radius; ++y) {
        for (int x = -radius; x <= radius; ++x) {
            ivec2 at = clamp(pixel / 2 + ivec2(x,y), ivec2(0), textureSize(lights, 0) - 1);
            vec4 guide = texelFetch(guides, at, 0);
            float gap = (guide.w - depth) / (depth * 0.012);
            if (radius > 1 && abs(gap) > 3.0) continue;
            vec2 delta = vec2(at * 2 - pixel);
            float weight = smoothstep(0.85, 0.99, dot(guide.xyz, normal)) / (1.0 + gap * gap + dot(delta, delta) * 0.15);
            sum += weight * texelFetch(lights, at, 0).rgb;
            total += weight;
        }
    }
    painted = vec4(matt_of(texelFetch(albedo, pixel, 0)) * sum / max(total, 0.001), 1.0);
}
#endif
