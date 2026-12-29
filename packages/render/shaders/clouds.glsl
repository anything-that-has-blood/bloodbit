// Clouds as numbers in the air: after Andrew Schneider, "The Real-time Volumetric Cloudscapes of Horizon Zero Dawn" (2015), and Sébastien Hillaire, "Physically Based Sky,
// Atmosphere and Cloud Rendering in Frostbite" (2016). The shapes are those of `stage.Clouds.thick_at`, and the light that is scattered often is that of `stage.cloud_scatter`.
layout(std140, set = 0, binding = 0) uniform Clouds {
    // The lowest and the highest height over the sea, how much light a metre takes, and the cover without a map.
    vec4 cloud_room;
    // The radius of the planet and the height of the eye in metres, how many looks, and the number of the picture.
    vec4 cloud_eye;
    // The light of the sun outside of the air; w: how torn the edges are.
    vec4 cloud_sun;
    // The light of the sky from above and from below; w: 1 when the last picture counts too.
    vec4 cloud_above;
    vec4 cloud_below;
    // Where the eye is in the room of the shapes, in parts of it; y: how far that room moved up.
    vec4 cloud_at;
    // Where the eye is on the map, in parts of it, and how many maps lie on a metre, 0 for none.
    vec4 cloud_map_at;
    // How far the clouds moved since the last picture.
    vec4 cloud_drift;
    // The place of the eye in the scene.
    vec4 cloud_place;
    vec4 engine_air;
    vec4 engine_air_up;
    vec4 engine_air_sun;
    vec4 engine_shade_right;
    vec4 engine_shade_ahead;
    vec4 engine_fog;
    vec4 engine_fog_shape;
    vec4 engine_fog_centre;
    vec4 engine_fog_extent;
};
layout(set = 0, binding = 1) uniform sampler engine_tint_sampler;
layout(set = 0, binding = 2) uniform sampler cloud_sampler;
layout(set = 0, binding = 3) uniform texture3D cloud_shapes;
layout(set = 0, binding = 4) uniform texture2D cloud_map;
#ifndef SHADE
#define AIR 1
layout(set = 0, binding = 5) uniform texture2D engine_air_map;
#endif
#define INV_VIEW_MATRIX mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(cloud_place.xyz, 1.0))

const float CLOUD_ROOM = 192000.0;

// How high over the sea a place lies, that is so far away from the eye.
float cloud_height(vec3 way) {
    float more = cloud_eye.y * (2.0 * cloud_eye.x + cloud_eye.y) + dot(way, way) + 2.0 * (cloud_eye.x + cloud_eye.y) * dot(way, engine_air_up.xyz);
    return more / (sqrt(max(cloud_eye.x * cloud_eye.x + more, 0.0)) + cloud_eye.x);
}

// The weather at a place: the cover, the lowest and the highest height as parts of the room, and how thick.
vec4 cloud_cell(vec3 way) {
    if (cloud_map_at.z <= 0.0) return vec4(cloud_room.w, 0.0, 1.0, 1.0);
    return textureLod(sampler2D(cloud_map, engine_tint_sampler), cloud_map_at.xy + way.xz * cloud_map_at.z, 0.0) * vec4(1.0, 1.0, 1.0, 2.0);
}

// How thick the cloud is at a place, 1 for a common one. `span`: how many metres it is high there. `edge`: how torn it is, or -1 for the true small shapes there.
float cloud_thick(vec3 way, float height, float edge, out float span) {
    vec4 cell = cloud_cell(way);
    float room = cloud_room.y - cloud_room.x;
    span = max((cell.z - cell.y) * room, 1.0);
    float up = (height - cloud_room.x - cell.y * room) / span;
    if (up <= 0.0 || up >= 1.0 || cell.x <= 0.0) return 0.0;
    vec3 at = vec3(cloud_at.x + way.x / CLOUD_ROOM, height / CLOUD_ROOM + cloud_at.y, cloud_at.z + way.z / CLOUD_ROOM);
    // Large and small groups, which also push the shapes aside, so that nobody sees them again.
    vec2 large = textureLod(sampler3D(cloud_shapes, cloud_sampler), vec3(at.x, 0.37, at.z), 0.0).rg - 0.5, group = textureLod(sampler3D(cloud_shapes, cloud_sampler), vec3(at.x * 4.0, 0.71, at.z * 4.0), 0.0).rg - 0.5;
    float cover = cell.x + (large.r + group.r) * min(cell.x, 1.0 - min(cell.x, 1.0));
    vec2 aside = (large * 2.0 + group) * 0.45;
    float thin = 1.0 - cover * min(up * 12.0, 1.0) * sqrt(1.0 - up);
    float much = clamp((textureLod(sampler3D(cloud_shapes, cloud_sampler), at * 24.0 + vec3(aside.x, 0.0, aside.y), 0.0).r - thin) * 4.0, 0.0, 1.0);
    if (much <= 0.0) return 0.0;
    float torn = cloud_sun.w * 0.6 * (1.0 - much) * (edge < 0.0 ? 1.0 - textureLod(sampler3D(cloud_shapes, cloud_sampler), at * 168.0, 0.0).g : edge);
    return clamp((much - torn) / (1.0 - torn), 0.0, 1.0) * (0.4 + 0.6 * up) * cell.w;
}

// Where a line meets a height over the sea: the first and the second time, and both the lowest place when it never does.
vec2 cloud_meets(float height, float half_way, float ball) {
    float more = (height - ball) * (2.0 * cloud_eye.x + height + ball);
    float under = half_way * half_way - more;
    if (under < 0.0) return vec2(-half_way);
    float root = sqrt(under);
    if (half_way < 0.0) return vec2(more / (root - half_way), root - half_way);
    return vec2(-half_way - root, -more / (half_way + root));
}

#ifndef SHADE
float cloud_thrown(float bent, float ahead) { return 0.0795774715 * (1.0 - bent * bent) / pow(1.0 + bent * bent - 2.0 * bent * ahead, 1.5); }

// How high a place lies over the flat layer that takes the place of the clouds when there is only one look.
float cloud_over_layer(vec3 way) {
    vec4 cell = cloud_cell(way);
    return cloud_height(way) - mix(cloud_room.x, cloud_room.y, mix(cell.y, cell.z, 0.25));
}

// The light that comes from the clouds on a way that ends after `far` metres, and how much of the light behind them comes through. `middle`: how far away the clouds are.
vec4 cloud_look(vec3 way, float far, float steps, float shift, out float middle) {
    float half_way = (cloud_eye.x + cloud_eye.y) * dot(way, engine_air_up.xyz);
    vec2 top = cloud_meets(cloud_eye.y, half_way, cloud_room.y), low = cloud_meets(cloud_eye.y, half_way, cloud_room.x);
    float start = 0.0, end = top.y;
    if (cloud_eye.y > cloud_room.y) start = top.x;
    if (cloud_eye.y < cloud_room.x) start = low.y;
    else if (low.x > start && low.y > low.x) end = low.x;
    end = min(end, min(far, start + 150000.0));
    middle = 0.0;
    if (end <= start || start < 0.0 || end <= 0.0) return vec4(0.0, 0.0, 0.0, 1.0);
    float ahead = dot(way, engine_air_sun.xyz);
    float once = 0.7 * cloud_thrown(0.8, ahead) + 0.3 * cloud_thrown(-0.2, ahead), again = cloud_thrown(0.56, ahead);
    vec3 light = vec3(0.0);
    float through = 1.0, weights = 0.0, last = start;
    // The looks lie close together near the eye. Where one finds a cloud, there are some in its place, and also in the part after it.
    // All parts of the way move together with `shift`. When only the looks move and the parts stay, each row of the picture has another fault, and far clouds get lines.
    float near = max(start * 0.5, 800.0), more = (end - start + near) / near;
    bool found = false, layer = steps < 1.5;
    float side = layer ? cloud_over_layer(way * start) : 0.0;
    // A step that is longer than a cloud goes past it, so few looks become more steps with fewer looks at the light in each.
    float inner = 3.0;
    if (layer) { steps = 16.0; shift = 1.0; }
    else if (steps < 64.0) { steps = min(steps * 2.0, 64.0); inner = 2.0; }
    for (float i = 0.0; i < steps + 1.0 - shift && through > 0.0; i += 1.0) {
        float next = start + near * (pow(more, min((i + shift) / steps, 1.0)) - 1.0), span;
        vec3 there = way * (last + next) * 0.5;
        float parts = inner, metres = (next - last) / parts, across = 0.0;
        bool here;
        if (layer) {
            // One look where the way goes through the layer, with all that the cloud has there above and below.
            float other_side = cloud_over_layer(way * next);
            here = side * other_side < 0.0;
            across = here ? mix(last, next, side / (side - other_side)) : 0.0;
            side = other_side;
            found = false;
            parts = 1.0;
        } else here = cloud_thick(there, cloud_height(there), 0.0, span) > 0.0;
        for (float part = 0.0; part < parts && (here || found); part += 1.0) {
            float at = layer ? across : last + (part + 0.5) * metres;
            there = way * at;
            float height = cloud_height(there);
            float lost = cloud_thick(there, height, at < 40000.0 ? -1.0 : 0.5, span) * cloud_room.z;
            if (lost <= 0.0) continue;
            if (layer) metres = span * 0.5 / max(abs(dot(way, engine_air_up.xyz)), 0.2);
            float before = 0.0, reach = 60.0, along = 0.0, other;
            for (int k = 0; k < 6; k++) {
                vec3 lit = there + engine_air_sun.xyz * (along + reach * 0.5);
                before += cloud_thick(lit, cloud_height(lit), 0.5, other) * cloud_room.z * reach;
                along += reach;
                reach *= 2.0;
            }
            // The clouds farther away throw their shadows too. Their picture ends where the land is dark.
            before += 3.0 * engine_air_dark(cloud_place.xyz + there + engine_air_sun.xyz * along);
            float whole = span * cloud_room.z * 0.5, up = clamp((height - cloud_room.x) / (cloud_room.y - cloud_room.x), 0.0, 1.0);
            float thrown = once * exp(-before) + (2.14 * exp(-0.545 * before) * again + 3.04 * exp(-0.064 * before) * 0.0795774715) * whole / (whole + 5.0);
            float passed = exp(-lost * metres), weight = through * (1.0 - passed);
            light += (cloud_sun.rgb * engine_air_sun_at(cloud_place.xyz + there) * thrown + mix(cloud_below.rgb, cloud_above.rgb, 0.3 + 0.7 * up)) * weight;
            middle += at * weight;
            weights += weight;
            through *= passed;
            if (through < 0.005) { through = 0.0; break; }
        }
        found = here;
        last = next;
    }
    if (weights <= 0.0) return vec4(0.0, 0.0, 0.0, 1.0);
    middle /= weights;
    vec3 air_light, air_through;
    engine_air_before(way, middle, air_light, air_through);
    light = light * air_through + air_light * (1.0 - through);
    float fog = engine_fog.w > 0.0 ? engine_fog_of_sky(way) : 0.0;
    return vec4(light * (1.0 - fog), mix(through, 1.0, fog));
}
#endif
