// What a filter of a game or of a package can use. Its own text gives `vec3 paint(vec2 at)`; `at` runs from 0 to 1 over the picture.
layout(set = 0, binding = 0) uniform texture2D filter_picture;
layout(set = 0, binding = 1) uniform sampler filter_smooth;
layout(std140, set = 0, binding = 2) uniform Values { vec4 filter_values[4]; };
#ifdef DEEP
layout(set = 0, binding = 4) uniform texture2D filter_depth;
layout(set = 0, binding = 5) uniform texture2D filter_normal;
#endif
layout(location = 0) out vec4 painted;

#define size picture_size
#define seconds screen_tone.w

vec3 picture(vec2 at) { return textureLod(sampler2D(filter_picture, filter_smooth), at, 0.0).rgb; }

// What `float note(vec2 at)` of the filter before this one said about a pixel.
float noted(ivec2 pixel) { return texelFetch(filter_picture, clamp(pixel, ivec2(0), ivec2(size) - 1), 0).a; }

vec3 picture(ivec2 pixel) { return texelFetch(filter_picture, clamp(pixel, ivec2(0), ivec2(size) - 1), 0).rgb; }

float value(int number) { return filter_values[number >> 2][number & 3]; }

// The metres to what is there; 1e6 for the sky, and with ray tracing.
float metres(vec2 at) {
#ifdef DEEP
    float depth = texelFetch(filter_depth, clamp(ivec2(at * screen_size.xy), ivec2(0), ivec2(screen_size.xy) - 1), 0).r;
    if (depth > 0.0) return -screen_place(at, depth).z;
#endif
    return 1e6;
}

// The way that a surface looks, as the camera sees it: z 1 is to the camera.
vec3 facing(vec2 at) {
#ifdef DEEP
    return normalize(texelFetch(filter_normal, clamp(ivec2(at * screen_size.xy), ivec2(0), ivec2(screen_size.xy) - 1), 0).rgb * 2.0 - 1.0);
#else
    return vec3(0.0, 0.0, 1.0);
#endif
}


// How rough a surface is, as its shader said.
float rough(vec2 at) {
#ifdef DEEP
    return texelFetch(filter_normal, clamp(ivec2(at * screen_size.xy), ivec2(0), ivec2(screen_size.xy) - 1), 0).a;
#else
    return 1.0;
#endif
}

// From the space of the camera to the world, for ways: `up` of the world is `vec3(0.0, 1.0, 0.0) * to_world()`.
mat3 to_world() { return mat3(screen_world); }

// Where the camera sees a pixel, and where in the picture it sees a place.
vec3 place(vec2 at) {
#ifdef DEEP
    return screen_place(at, max(texelFetch(filter_depth, clamp(ivec2(at * screen_size.xy), ivec2(0), ivec2(screen_size.xy) - 1), 0).r, 1e-7));
#else
    return vec3(0.0, 0.0, -1e6);
#endif
}
vec2 seen_at(vec3 place) { vec4 clip = screen_projection * vec4(place, 1.0); return clip.xy / clip.w * 0.5 + 0.5; }

// Towards the sun, as the camera sees it.
#define sun_way screen_contact.xyz
