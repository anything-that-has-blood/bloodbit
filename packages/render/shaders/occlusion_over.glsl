#ifdef IN_FRAGMENT
// Takes from the light of each pixel what comes from everywhere and does not get into the corner.
layout(set = 0, binding = 0) uniform texture2D dark;
layout(set = 0, binding = 1) uniform texture2D depths;
layout(set = 0, binding = 2) uniform texture2D lights;
layout(location = 0) out vec4 painted;

float away(ivec2 pixel) { return -screen_place(vec2(0.5), texelFetch(depths, pixel, 0).r).z; }

void main() {
    vec2 position = gl_FragCoord.xy;
#ifdef ALONE
    position *= screen_size.xy / screen_size.zw;
#endif
    ivec2 pixel = ivec2(position);
    if (texelFetch(depths, pixel, 0).r <= 0.0) { painted = vec4(1.0); return; }
    float here = away(pixel);
    vec2 at = position * 0.5 - 0.5;
    ivec2 first = ivec2(floor(at));
    vec2 part = at - vec2(first);
    ivec2 last = textureSize(dark, 0) - 1;
    float sum = 0.0, weights = 0.0;
    for (int i = 0; i < 4; i++) {
        ivec2 corner = ivec2(i & 1, i >> 1);
        ivec2 there = clamp(first + corner, ivec2(0), last);
        vec2 near = mix(1.0 - part, part, vec2(corner));
        float weight = (near.x * near.y + 0.001) / (0.0001 + abs(away(min(there * 2, ivec2(screen_size.xy) - 1)) - here) / here);
        sum += texelFetch(dark, there, 0).r * weight;
        weights += weight;
    }
    float open = screen_kernel.y > 1.5 ? sum / weights : screen_occlusion.y > 0.0 ? pow(sum / weights, screen_occlusion.y) : 1.0;
#ifdef ALONE
    painted = vec4(vec3(open), 1.0);
#else
    painted = vec4(vec3(1.0 - (1.0 - open) * mix(texelFetch(lights, pixel, 0).a, 1.0, screen_kernel.w)), 1.0);
#endif
}
#endif
