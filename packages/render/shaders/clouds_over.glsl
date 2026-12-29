#ifdef IN_FRAGMENT
// Lays the clouds, half as wide and high, over what the solid things left: only from pixels with the same things behind them.
layout(set = 0, binding = 0) uniform texture2D clouds;
layout(set = 0, binding = 1) uniform texture2D facts;
layout(set = 0, binding = 2) uniform texture2D depths;
layout(location = 0) out vec4 painted;

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    float depth = texelFetch(depths, pixel, 0).r;
    float far = depth <= 0.0 ? 60000.0 : min(length(screen_place(gl_FragCoord.xy / screen_size.xy, depth)) * 0.001, 60000.0);
    vec2 at = vec2(pixel) * 0.5;
    ivec2 first = ivec2(floor(at)), last = textureSize(clouds, 0) - 1;
    vec2 part = at - vec2(first);
    vec4 sum = vec4(0.0);
    float weights = 0.0;
    // Few pictures are in the light: the grain of four times four pixels is even together.
    bool young = texelFetch(facts, min(first, last), 0).z < 8.0;
    int least = young ? -1 : 0, most = young ? 2 : 1;
    for (int y = least; y <= most; y++) for (int x = least; x <= most; x++) {
        ivec2 there = clamp(first + ivec2(x, y), ivec2(0), last);
        vec2 off = abs(vec2(x, y) - part);
        vec2 near = young ? exp(-off * off * 0.4) : 1.0 - off;
        float behind = texelFetch(facts, there, 0).y;
        float weight = (near.x * near.y + 0.0001) / (0.02 + abs(behind - far) / min(behind + 0.001, far + 0.001));
        sum += texelFetch(clouds, there, 0) * weight;
        weights += weight;
    }
    sum /= weights;
    painted = vec4(sum.rgb, 1.0 - sum.a);
}
#endif
