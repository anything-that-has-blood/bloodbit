#ifdef IN_FRAGMENT
#extension GL_EXT_samplerless_texture_functions : require
// Puts the shadow picture of all that stands still below what moves.
layout(set = 0, binding = 0) uniform texture2D still;

void main() { gl_FragDepth = texelFetch(still, ivec2(gl_FragCoord.xy), 0).r; }
#endif
