#ifdef IN_VERTEX
layout(set = 0, binding = 0) uniform texture2D seeds;
layout(location = 0) flat out vec4 chosen;
void main() {
    int side = textureSize(seeds, 0).x;
    chosen = texelFetch(seeds, ivec2(gl_InstanceIndex % side, gl_InstanceIndex / side), 0);
    if (chosen.w == 0.0) { gl_Position = vec4(2,2,0,1); return; }
    ivec2 at = slot_of(cell(chosen.xyz, probe_normal(chosen)), side);
    // One pixel per request. The last request for a slot wins.
    vec2 offset = gl_VertexIndex == 0 ? vec2(-0.49,-0.49) : (gl_VertexIndex == 1 ? vec2(1.4,-0.49) : vec2(-0.49,1.4));
    vec2 uv = (vec2(at) + 0.5 + offset) / float(side);
    gl_Position = vec4(uv * vec2(2,-2) + vec2(-1,1), 0, 1);
}
#endif
#ifdef IN_FRAGMENT
layout(location = 0) flat in vec4 chosen;
layout(location = 0) out vec4 request;
void main() { request = chosen; }
#endif
