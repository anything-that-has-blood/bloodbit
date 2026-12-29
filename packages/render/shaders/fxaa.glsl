#ifdef IN_FRAGMENT
// Soft edges in one pass, after the idea of FXAA (Timothy Lottes, NVIDIA): the light of the four corners round a pixel tells which way an edge runs, and the pixel is mixed along it.
layout(set = 0, binding = 0) uniform texture2D picture;
layout(set = 0, binding = 1) uniform sampler smooth_sampler;
layout(location = 0) out vec4 painted;

const float LONGEST = 8.0;
const float SHARE = 1.0 / 8.0;
const float LEAST = 1.0 / 128.0;

vec3 seen(vec2 at) { return textureLod(sampler2D(picture, smooth_sampler), at, 0.0).rgb; }
float light(vec3 colour) { return dot(colour, vec3(0.299, 0.587, 0.114)); }

void main() {
    vec2 one = 1.0 / vec2(textureSize(picture, 0));
    vec2 at = gl_FragCoord.xy * one;
    vec4 own = texelFetch(picture, ivec2(gl_FragCoord.xy), 0);
    float middle = light(own.rgb);
    float left_up = light(seen(at + vec2(-0.5, -0.5) * one));
    float right_up = light(seen(at + vec2(0.5, -0.5) * one));
    float left_down = light(seen(at + vec2(-0.5, 0.5) * one));
    float right_down = light(seen(at + vec2(0.5, 0.5) * one));
    float darkest = min(middle, min(min(left_up, right_up), min(left_down, right_down)));
    float brightest = max(middle, max(max(left_up, right_up), max(left_down, right_down)));

    vec2 way = vec2((left_down + right_down) - (left_up + right_up), (left_up + left_down) - (right_up + right_down));
    float dull = max((left_up + right_up + left_down + right_down) * 0.25 * SHARE, LEAST);
    way = clamp(way / (min(abs(way.x), abs(way.y)) + dull), vec2(-LONGEST), vec2(LONGEST)) * one;

    vec3 near = 0.5 * (seen(at - way / 6.0) + seen(at + way / 6.0));
    vec3 far = 0.5 * near + 0.25 * (seen(at - way * 0.5) + seen(at + way * 0.5));
    float mixed = light(far);
    painted = vec4(mixed < darkest || mixed > brightest ? near : far, own.a);
}
#endif
