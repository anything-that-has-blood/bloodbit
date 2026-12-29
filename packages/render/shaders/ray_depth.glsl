#ifdef IN_FRAGMENT
// How far the first thing on each ray is, as the depth that a picture without rays has.
layout(set = 0, binding = 0) uniform texture2D guides;
layout(location = 0) out float painted;

void main() {
    float far = abs(texelFetch(guides, ivec2(gl_FragCoord.xy), 0).w);
    vec4 place = screen_projection * vec4(0.0, 0.0, -far, 1.0);
    painted = far > 0.0 ? clamp(place.z / place.w, 0.0000000001, 1.0) : 0.0;
}
#endif
