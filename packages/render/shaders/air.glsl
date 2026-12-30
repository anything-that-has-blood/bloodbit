// The air round a planet, in kilometres: after Sébastien Hillaire, "A Scalable and Production Ready Sky and Atmosphere Rendering Technique" (2020), with the
// lengths of Eric Bruneton, "Precomputed Atmospheric Scattering" (2008). The picture has the sky as the eye sees it, how much of the light each way loses, the light of
// the sun at each height, and the air before things in 32 distances. It depends on the height of the eye and of the sun, and on no turn of the camera.
const vec4 ENGINE_AIR_SKY = vec4(0.0, 0.0, 192.0, 128.0);
const vec4 ENGINE_AIR_DEPTH = vec4(192.0, 0.0, 64.0, 64.0);
const vec4 ENGINE_AIR_SUN = vec4(192.0, 64.0, 64.0, 64.0);
const vec4 ENGINE_AIR_BEFORE = vec4(0.0, 128.0, 32.0, 64.0);
const float ENGINE_AIR_SLICES = 32.0;
// The things that stand in the air are lower than this.
const float ENGINE_AIR_HIGH = 100.0;

// The angle of the horizon, below 0.
float engine_air_horizon(float height, float radius) { return -atan(sqrt(height * (2.0 * radius + height)), radius); }

// How high a place lies that is `far` away from one at `height`. `rise` is the cosine to the zenith.
float engine_air_height(float height, float radius, float rise, float far) {
    float from = radius + height;
    float more = height * (2.0 * radius + height) + far * (far + 2.0 * from * rise);
    return more / (sqrt(max(radius * radius + more, 0.0)) + radius);
}

// How far away the air begins for an eye above it, 0 for one that is in it or that looks past it.
float engine_air_enter(float height, float radius, float rise) {
    if (height <= ENGINE_AIR_HIGH || rise >= 0.0) return 0.0;
    float half_way = (radius + height) * rise, more = (height - ENGINE_AIR_HIGH) * (2.0 * radius + height + ENGINE_AIR_HIGH), under = half_way * half_way - more;
    return under <= 0.0 ? 0.0 : more / (sqrt(under) - half_way);
}

// The longest way through the air that the picture has. For an eye above the air each way has its own: to the ground, or past it to its lowest place. So the ground always lies at the end of the picture.
float engine_air_long(float farthest, float height, float radius, float rise, float start) {
    if (start <= 0.0) return farthest;
    float past = (radius + height) * sqrt(max(1.0 - rise * rise, 0.0));
    return max(-(radius + height) * rise - start - sqrt(max((radius - past) * (radius + past), 0.0)), 0.001);
}

// Rows lie close together at the horizon. `apart`: the sky ends at the horizon, so its two halves do not mix.
float engine_air_row(float angle, float horizon, float rows, bool apart) {
    float half_rows = rows * 0.5;
    float share = angle > horizon ? sqrt((angle - horizon) / (1.570796327 - horizon)) : -sqrt((horizon - angle) / (horizon + 1.570796327));
    if (apart) return angle > horizon ? half_rows + 0.5 + share * (half_rows - 1.0) : half_rows - 0.5 + share * (half_rows - 1.0);
    return half_rows + share * (half_rows - 0.5);
}

float engine_air_angle(float row, float horizon, float rows, bool apart) {
    float half_rows = rows * 0.5;
    float share = apart ? (row > half_rows ? row - half_rows - 0.5 : row - half_rows + 0.5) / (half_rows - 1.0) : (row - half_rows) / (half_rows - 0.5);
    share = clamp(share, -1.0, 1.0);
    return horizon + share * abs(share) * (row > half_rows ? 1.570796327 - horizon : horizon + 1.570796327);
}

// From the way of the sun, 0, to the other side, 1.
float engine_air_side(vec3 way, vec3 up, vec3 sun) {
    vec3 flat_way = way - up * dot(way, up), flat_sun = sun - up * dot(sun, up);
    float size = sqrt(dot(flat_way, flat_way) * dot(flat_sun, flat_sun));
    return size < 0.0000001 ? 0.5 : sqrt(clamp(0.5 - 0.5 * dot(flat_way, flat_sun) / size, 0.0, 1.0));
}

// Beside the rest lie, only with clouds, two squares with their shadows, so many metres wide.
const vec4 ENGINE_SHADE = vec4(256.0, 0.0, 384.0, 384.0);
const float ENGINE_SHADE_NEAR = 48000.0;
const float ENGINE_SHADE_FAR = 384000.0;
