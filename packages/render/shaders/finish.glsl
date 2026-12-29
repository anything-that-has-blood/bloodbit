#ifdef IN_FRAGMENT
// From light to the colours of a screen, with a table of grades (a volume, or 1 x 1 x 1 for none).
layout(set = 0, binding = 0) uniform texture2D light;
layout(set = 0, binding = 1) uniform texture3D grades;
layout(set = 0, binding = 2) uniform sampler smooth_sampler;
#ifdef BLOOM_ADAPTED
#define BLOOM 1
#define ADAPTED 1
layout(set = 0, binding = 5) uniform texture2D level;
#elif defined(ADAPTED)
layout(set = 0, binding = 4) uniform texture2D level;
#endif
#ifdef BLOOM
layout(set = 0, binding = 4) uniform texture2D rim;
#endif
layout(location = 0) out vec4 painted;

// Keeps the colours and only bends what is brighter than the screen: Khronos PBR Neutral, as three.js (MIT) has it.
vec3 neutral(vec3 light) {
    float least = min(light.r, min(light.g, light.b));
    light -= least < 0.08 ? least - 6.25 * least * least : 0.04;
    float most = max(light.r, max(light.g, light.b));
    if (most < 0.76) return light;
    float bent = 1.0 - 0.24 * 0.24 / (most + 0.24 - 0.76);
    light *= bent / most;
    return mix(light, vec3(bent), 1.0 - 1.0 / (0.15 * (most - bent) + 1.0));
}

// The curve that Krzysztof Narkowicz fitted to the look of ACES.
vec3 filmic(vec3 light) { return light * (2.51 * light + 0.03) / (light * (2.43 * light + 0.59) + 0.14); }

// The curves of Stephen Hill (MIT) for the look of ACES: what is `white` times as bright as paper is white.
vec3 aces_curve(vec3 light) { return (light * (light + 0.0245786) - 0.000090537) / (light * (0.983729 * light + 0.432951) + 0.238081); }
vec3 aces(vec3 light, float white) {
    const mat3 INTO = mat3(0.59719, 0.35458, 0.04823, 0.07600, 0.90834, 0.01566, 0.02840, 0.13383, 0.83777);
    const mat3 BACK = mat3(1.60475, -0.53108, -0.07367, -0.10208, 1.10813, -0.00605, -0.00327, -0.07276, 1.07602);
    return aces_curve(light * 1.8 * INTO) * BACK / aces_curve(vec3(white * 1.8));
}

// The curve of John Hable, with the numbers that Godot (MIT) takes for what it calls Filmic.
vec3 hable_curve(vec3 light) { return (light * (0.88 * light + 0.06) + 0.002) / (light * (0.88 * light + 0.6) + 0.06) - 0.01 / 0.3; }

void main() {
    vec4 found = texelFetch(light, ivec2(gl_FragCoord.xy), 0);
#ifdef CLEAR
    float cover = clamp(found.a, 0.0, 1.0);
    found.rgb /= max(cover, 0.0001);
#else
    const float cover = 1.0;
#endif
    vec3 seen = only_finite(found.rgb);
#ifdef BLOOM
    vec3 glow = textureLod(sampler2D(rim, smooth_sampler), gl_FragCoord.xy / picture_size, 0.0).rgb;
    seen = screen_bloom.y < 0.0 ? mix(seen, glow, clamp(screen_bloom.x, 0.0, 1.0)) : seen + glow * screen_bloom.x;
#endif
#ifdef ADAPTED
    seen *= exp(texelFetch(level, ivec2(0), 0).r);
#endif
    vec3 bright = max(seen * screen_tone.x, 0.0);
    if (screen_tone.y > 3.5) bright = hable_curve(bright * 2.0) / hable_curve(vec3(screen_shade.x * 2.0)); else if (screen_tone.y > 2.5) bright = aces(bright, screen_shade.x); else if (screen_tone.y > 1.5) bright = filmic(bright); else if (screen_tone.y > 0.5) bright = neutral(bright);
    vec3 linear = clamp(bright, 0.0, 1.0);
    vec3 shown = mix(1.055 * pow(linear, vec3(1.0 / 2.4)) - 0.055, linear * 12.92, lessThan(linear, vec3(0.0031308)));
    if (screen_shade.y != 1.0 || screen_shade.z != 1.0) {
        shown = mix(vec3(0.5), shown, screen_shade.y);
        shown = clamp(mix(vec3((shown.r + shown.g + shown.b) / 3.0), shown, screen_shade.z), 0.0, 1.0);
    }
    float side = float(textureSize(grades, 0).x);
    if (side > 1.0 && screen_bloom.w > 0.0) shown = mix(shown, textureLod(sampler3D(grades, smooth_sampler), (shown * (side - 1.0) + 0.5) / side, 0.0).rgb, screen_bloom.w);
    // A little noise, so that slow changes of light have no steps.
    float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    painted = vec4(shown + (noise - 0.5) / 255.0, cover);
}
#endif
