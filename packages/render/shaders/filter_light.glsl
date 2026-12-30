#ifdef IN_FRAGMENT
#ifdef SHINE_MANY
#define SHINE 1
#define MANY 1
#endif
layout(set = 0, binding = 0) uniform texture2D lights;
layout(set = 0, binding = 1) uniform texture2D depths;
layout(set = 0, binding = 2) uniform texture2D normals;
#ifdef MANY
layout(set = 0, binding = 3) uniform texture2DMS albedo;
#else
layout(set = 0, binding = 3) uniform texture2D albedo;
#endif
layout(std140, set = 0, binding = 4) uniform Lamps { vec4 settings; };
#ifdef SHINE
layout(set = 0, binding = 6) uniform texture2D shines;
#endif
layout(location = 0) out vec4 painted;
void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    vec4 kept = texelFetch(albedo, pixel, 0);
    vec3 colour = kept.a > 0.0 ? kept.rgb : vec3(0.0);
    float depth = texelFetch(depths, pixel, 0).r;
    vec3 sum = texelFetch(lights, pixel, 0).rgb;
    float total = 1.0;
#ifdef SHINE
    vec3 shine = texelFetch(shines, pixel, 0).rgb;
    float all = 1.0, rough = max(texelFetch(normals, pixel, 0).a, 0.14);
#endif
    if (settings.w > 0.0 && depth > 0.0) {
        vec3 normal = texelFetch(normals, pixel, 0).xyz * 2.0 - 1.0;
        for (int y = -2; y <= 2; ++y) {
            for (int x = -2; x <= 2; ++x) {
                if (x == 0 && y == 0) continue;
                ivec2 at = clamp(pixel + ivec2(x, y), ivec2(0), ivec2(screen_size.xy) - 1);
                float gap = (texelFetch(depths, at, 0).r - depth) / (depth * 0.012);
                vec3 axis = texelFetch(normals, at, 0).xyz * 2.0 - 1.0;
                float w = smoothstep(0.85, 0.99, dot(normal, axis)) / (1.0 + gap * gap + float(x*x + y*y) * 0.35);
                sum += texelFetch(lights, at, 0).rgb * w;
                total += w;
#ifdef SHINE
                // The narrower the shine, the more alike must be the way of the surfaces that share it.
                vec3 turn = (normalize(axis) - normalize(normal)) / (0.5 * rough * rough);
                w *= smoothstep(0.05, 0.3, rough) * exp(-dot(turn, turn));
                shine += texelFetch(shines, at, 0).rgb * w;
                all += w;
#endif
            }
        }
    }
    painted = vec4(colour * (sum / total), 1.0);
#ifdef SHINE
    painted.rgb += shine / all * (kept.a > 0.0 ? vec3(0.04 * kept.a) : max(kept.rgb, vec3(0.04)) * step(0.001, dot(kept.rgb, vec3(1.0))));
#endif
}
#endif
