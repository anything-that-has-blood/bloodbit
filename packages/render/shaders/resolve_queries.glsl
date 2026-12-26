#ifdef IN_FRAGMENT
layout(set = 0, binding = 0) uniform texture2D lights;
layout(set = 0, binding = 1) uniform texture2D guides;
#ifdef MANY
#define picture2D texture2DMS
#else
#define picture2D texture2D
#endif
layout(set = 0, binding = 2) uniform picture2D normals;
layout(set = 0, binding = 3) uniform picture2D sunlight;
layout(location = 0) out vec4 painted;
void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    vec4 guide = texelFetch(guides, pixel, 0);
    painted = vec4(0.0);
    if (guide.w <= 0.0) return;
    vec4 sum = texelFetch(lights, pixel, 0);
    vec4 total = vec4(1.0);
    vec3 normal = texelFetch(normals, pixel, 0).xyz;
    float blur = smoothstep(0.05, 0.25, guide.z);
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            if (x == 0 && y == 0) continue;
            ivec2 at = clamp(pixel + ivec2(x,y), ivec2(0), textureSize(lights, 0) - 1);
            vec4 near = texelFetch(guides, at, 0);
            float gap = (near.w - guide.w) / (guide.w * 0.01);
            vec3 change = texelFetch(normals, at, 0).xyz - normal;
            float w = max(0.0, 1.0 - 60.0 * dot(change, change) - 10.0 * abs(near.z - guide.z)) / (1.0 + gap * gap);
            vec4 weight = vec4(vec3(blur), 1.0) * w;
            sum += weight * texelFetch(lights, at, 0);
            total += weight;
        }
    }
    vec4 change = sum / total;
    painted = vec4(change.rgb - change.a * texelFetch(sunlight, pixel, 0).rgb, 1.0);
}
#endif
