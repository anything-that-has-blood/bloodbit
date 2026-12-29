// Notes which pages of the shadow of the sun the picture needs, see `pages.blood`: each second pixel each way writes the number of the picture for its page.
#extension GL_EXT_samplerless_texture_functions : require
#ifdef MANY
#define picture2D texture2DMS
#else
#define picture2D texture2D
#endif
layout(set = 0, binding = 0) uniform picture2D depths;
layout(std140, set = 0, binding = 1) uniform Marks {
    // From a place in the picture to the world, and the rows from the world to the picture of the sun.
    mat4 back;
    vec4 across;
    vec4 down;
    // The eye, and where it looks; w: how far shadows go, and the metres of a pixel for each metre from the eye.
    vec4 eye;
    vec4 ahead;
    // The metres of the finest pixel, how many levels coarser all are, the level that wide shadows need or -1, and 1 when the sun shines on air that is seen.
    vec4 ways;
    // The pixels of the picture, how many levels, the number of the picture.
    uvec4 size;
    // For each level its corner and how many pages a metre has.
    vec4 grids[14];
};
layout(std430, set = 0, binding = 2) buffer Noted { uint noted[]; };
layout(local_size_x = 8, local_size_y = 8) in;

void mark(int level, vec2 at) {
    for (int k = clamp(level, 0, int(size.z) - 1); k < int(size.z); k++) {
        ivec2 one = ivec2(floor((at - grids[k].xy) * grids[k].z));
        if (one.x < 0 || one.y < 0 || one.x > 31 || one.y > 31) continue;
        noted[k * 1024 + one.y * 32 + one.x] = size.w;
        return;
    }
}

float level_of(float away) { return clamp(log2(max(away * ahead.w, 1e-6) / ways.x) + ways.y, 0.0, float(size.z) - 1.0); }

void main() {
    uvec2 pixel = gl_GlobalInvocationID.xy * 2u + uvec2(size.w & 1u, size.w >> 1u & 1u);
    if (pixel.x >= size.x || pixel.y >= size.y) return;
    float depth = texelFetch(depths, ivec2(pixel), 0).r;
    vec4 place = back * vec4((vec2(pixel) + 0.5) / vec2(size.xy) * 2.0 - 1.0, max(depth, 1e-7), 1.0);
    vec3 way = place.xyz / place.w - eye.xyz;
    float far = length(way);
    if (depth > 0.0 && far < eye.w) {
        vec4 world = vec4(eye.xyz + way, 1.0);
        vec2 at = vec2(dot(across, world), dot(down, world));
        float fine = level_of(dot(way, ahead.xyz));
        mark(int(fine), at);
        if (fract(fine) > 0.55) mark(int(fine) + 1, at);
        if (ways.z >= 0.0) mark(max(int(fine), int(ways.z)), at);
    }
    if (ways.w > 0.0 && gl_LocalInvocationIndex % 16u == 0u) {
        way *= min(1.0, eye.w / far);
        float part = fract(float(gl_WorkGroupID.x * 7u + gl_WorkGroupID.y * 13u + size.w) * 0.618034);
        for (int i = 0; i < 8; i++) {
            float along = (float(i) + part) / 8.0;
            vec4 world = vec4(eye.xyz + way * along * along, 1.0);
            mark(int(level_of(length(way) * along * along)), vec2(dot(across, world), dot(down, world)));
        }
    }
}
