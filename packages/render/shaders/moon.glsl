float engine_grit(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float engine_grain(vec3 p) {
    vec3 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(engine_grit(i), engine_grit(i + vec3(1.0, 0.0, 0.0)), f.x), mix(engine_grit(i + vec3(0.0, 1.0, 0.0)), engine_grit(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
        mix(mix(engine_grit(i + vec3(0.0, 0.0, 1.0)), engine_grit(i + vec3(1.0, 0.0, 1.0)), f.x), mix(engine_grit(i + vec3(0.0, 1.0, 1.0)), engine_grit(i + vec3(1.0)), f.x), f.y), f.z);
}
// The moon at a place of its disc, from -1 to 1 to the right and up, lit by the sun from where it stands, with its dark seas. `towards`: the way from it to the eye.
vec3 engine_moon(vec2 at, vec3 towards, vec3 sun, float bright) {
    float far = dot(at, at);
    vec3 ball = vec3(at, sqrt(max(1.0 - far, 0.0)));
    vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), towards));
    vec3 normal = right * ball.x + cross(towards, right) * ball.y + towards * ball.z;
    float seas = smoothstep(0.42, 0.62, engine_grain(ball * 2.3 + 4.0) * 0.7 + engine_grain(ball * 6.0) * 0.3);
    float light = sqrt(max(dot(normal, sun), 0.0)) + 0.004;
    return vec3(1.0, 0.97, 0.9) * light * mix(0.09, 0.16, seas) * bright * smoothstep(1.0, 0.96, far);
}
