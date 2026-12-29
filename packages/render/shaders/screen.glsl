#ifdef IN_FRAGMENT
// What every pass over the whole picture can read. The order is that of `Renderer.write_screen`.
layout(std140, set = 0, binding = NUMBERS) uniform Screen {
    // The size of the world's picture and of the finished one, in pixels.
    vec4 screen_size;
    mat4 screen_projection;
    mat4 screen_unproject;
    // From what the camera sees to the world, and from the world to where it was on the last picture.
    mat4 screen_world;
    mat4 screen_before;
    // The brightness, the number of the tone, the length of the blur, the seconds.
    vec4 screen_tone;
    // How much is added, how bright a thing must be, how wide the rim is, and how much the table of colours counts.
    vec4 screen_bloom;
    // The metres, the strength, 1 for a camera without depth; the strength of the shadows of what touches.
    vec4 screen_occlusion;
    // How many pixels the camera moved the picture, and 1 when the last large picture is there.
    vec4 screen_shift;
    // The metres to what is sharp, how much around it is sharp too, the widest spot as a part of the height, and 1 when also near things get soft.
    vec4 screen_focus;
    // How bright the picture wants to be, the least and the most that it is changed, and how far it goes there now.
    vec4 screen_adapt;
    // The way to the sun, as the camera sees it, and the metres of the shadows of what touches.
    vec4 screen_contact;
    // Reach in metres, frame number reuse of the last bounce, 0 for screen space, 1 for temporal rays, 2 to share.
    vec4 screen_bounce;
    // The samples, 1 for the half ball and 2 for the drawn way, 1 when they are made soft, and how much of its dark also the direct light gets.
    vec4 screen_kernel;
    // Of the drawn way: the power, and the metres from which on it fades and where it ends. Then how much of its sharpening the last pass takes back, in stops.
    vec4 screen_drawn;
    // The light that becomes white, the contrast and the saturation.
    vec4 screen_shade;
};

// The motion of a pixel that nobody knows: as from outside the picture. The number in `surface_end.glsl` is the same.
#define ENGINE_UNSEEN 64.0

#ifdef LARGE
#define picture_size screen_size.zw
#else
#define picture_size screen_size.xy
#endif

vec3 only_finite(vec3 light) { return mix(vec3(0.0), min(light, vec3(65504.0)), greaterThanEqual(light, vec3(-65504.0))); }

// Where a pixel is, as the camera sees it. `at` runs from 0 to 1 over the picture.
vec3 screen_place(vec2 at, float depth) {
    vec4 place = screen_unproject * vec4(at * 2.0 - 1.0, depth, 1.0);
    return place.xyz / place.w;
}
#endif
