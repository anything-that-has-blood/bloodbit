#ifdef IN_FRAGMENT
#ifdef LAMPS_MANY
#define LAMPS 1
#define MANY 1
#endif
layout(set = 0, binding = 0) uniform texture2D lights;
layout(set = 0, binding = 1) uniform texture2D guides;
#ifdef MANY
#define picture2D texture2DMS
#else
#define picture2D texture2D
#endif
layout(set = 0, binding = 2) uniform picture2D normals;
layout(set = 0, binding = 3) uniform picture2D sunlight;
#ifdef LAMPS
layout(set = 0, binding = 5) uniform texture2D shades;
layout(set = 0, binding = 6) uniform picture2D glints;
layout(set = 0, binding = 7) uniform picture2D environment;
#endif
layout(location = 0) out vec4 painted;

float brightness(vec3 light) { return dot(light, vec3(0.2126, 0.7152, 0.0722)); }

// The mean of what a rough surface mirrors here and round it. Few rays meet a small bright thing, and each of them would be a dot: it counts only as much as its neighbours allow.
vec3 mirrored_round(ivec2 pixel, vec4 guide, vec3 normal, float blur) {
    vec3 found[17];
    float weights[17];
    float total = 0.0, mean = 0.0, square = 0.0, wide = smoothstep(0.15, 0.35, guide.z);
    for (int i = 0; i < 17; ++i) {
        int j = i == 0 ? 4 : (i - 1) % 8 < 4 ? (i - 1) % 8 : (i - 1) % 8 + 1;
        ivec2 at = clamp(pixel + ivec2(j % 3 - 1, j / 3 - 1) * (i > 8 ? 2 : 1), ivec2(0), textureSize(lights, 0) - 1);
        vec4 near = texelFetch(guides, at, 0);
        float gap = (near.w - guide.w) / (guide.w * 0.01);
        vec3 change = texelFetch(normals, at, 0).xyz - normal;
        found[i] = texelFetch(lights, at, 0).rgb;
        weights[i] = i == 0 ? 1.0 : max(0.0, 1.0 - 60.0 * dot(change, change) - 10.0 * abs(near.z - guide.z)) / (1.0 + gap * gap) * (i > 8 ? blur * wide : blur);
        float bright = brightness(found[i]);
        total += weights[i];
        mean += bright * weights[i];
        square += bright * bright * weights[i];
    }
    mean /= total;
    float most = mean + 1.0 * sqrt(max(square / total - mean * mean, 0.0));
    vec3 sum = vec3(0.0);
    for (int i = 0; i < 17; ++i) {
        float bright = brightness(found[i]);
        sum += found[i] * (weights[i] * (most > 0.0 && bright > most ? mix(1.0, most / bright, blur) : 1.0));
    }
    return sum / total;
}

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    vec4 guide = texelFetch(guides, pixel, 0);
    painted = vec4(0.0);
    if (guide.w <= 0.0) return;
    vec4 sum = texelFetch(lights, pixel, 0);
    vec4 total = vec4(1.0);
    vec3 normal = texelFetch(normals, pixel, 0).xyz;
    float blur = smoothstep(0.05, 0.25, guide.z);
#ifdef LAMPS
    vec4 shade = vec4(texelFetch(shades, pixel, 0).rgb, 1.0);
#endif
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            if (x == 0 && y == 0) continue;
            ivec2 at = clamp(pixel + ivec2(x,y), ivec2(0), textureSize(lights, 0) - 1);
            vec4 near = texelFetch(guides, at, 0);
            float gap = (near.w - guide.w) / (guide.w * 0.01);
            vec3 change = texelFetch(normals, at, 0).xyz - normal;
            float w = max(0.0, 1.0 - 60.0 * dot(change, change) - 10.0 * abs(near.z - guide.z)) / (1.0 + gap * gap);
            vec4 weight = vec4(vec3(0.0), w);
            sum += weight * texelFetch(lights, at, 0);
            total += weight;
#ifdef LAMPS
            shade += vec4(texelFetch(shades, at, 0).rgb, 1.0) * w;
            // A second ring farther out: a pixel learns from its neighbours which lamps are hidden.
            at = clamp(pixel + ivec2(x, y) * 3, ivec2(0), textureSize(lights, 0) - 1);
            near = texelFetch(guides, at, 0);
            gap = (near.w - guide.w) / (guide.w * 0.02);
            change = texelFetch(normals, at, 0).xyz - normal;
            w = 0.6 * max(0.0, 1.0 - 60.0 * dot(change, change)) / (1.0 + gap * gap);
            shade += vec4(texelFetch(shades, at, 0).rgb, 1.0) * w;
#endif
        }
    }
    vec4 change = sum / total;
    if (blur > 0.0) change.rgb = mirrored_round(pixel, guide, normal, blur);
    painted = vec4(change.rgb - change.a * texelFetch(sunlight, pixel, 0).rgb, 1.0);
#ifdef LAMPS
    vec2 parts = vec2(texelFetch(environment, pixel, 0).a, texelFetch(glints, pixel, 0).a);
    painted.rgb -= min(shade.rgb / shade.a, vec3(1.0)) * texelFetch(sunlight, pixel, 0).a * vec3(parts, max(1.0 - parts.x - parts.y, 0.0));
#endif
}
#endif
