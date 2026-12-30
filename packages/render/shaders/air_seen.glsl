#ifdef AIR
vec3 engine_air_read(vec2 pixel) { return textureLod(sampler2D(engine_air_map, engine_tint_sampler), pixel / vec2(textureSize(engine_air_map, 0)), 0.0).rgb; }

// How much of the light of the sun comes through the air to a place of the world, and none behind the planet.
vec3 engine_air_sun_at(vec3 world) {
    if (engine_air.z <= 0.0) return vec3(1.0);
    vec3 way = (world - INV_VIEW_MATRIX[3].xyz) * 0.001;
    float from = engine_air.y + engine_air_up.w;
    float far = length(way);
    float height = max(engine_air_height(engine_air_up.w, engine_air.y, dot(way, engine_air_up.xyz) / max(far, 0.000001), far), 0.0);
    float over = (from * dot(engine_air_sun.xyz, engine_air_up.xyz) + dot(way, engine_air_sun.xyz)) / (engine_air.y + height);
    vec2 at = clamp(vec2(sqrt(height / ENGINE_AIR_HIGH), (over - engine_air.w) / max(engine_air.z / engine_air.y, 0.02) * 0.5 + 0.5), 0.0, 1.0);
    return engine_air_read(ENGINE_AIR_SUN.xy + 0.5 + at * 63.0);
}

// The shadow of the clouds on a place: a picture as the sun sees them, once near the eye and once far around it. It has where the clouds begin and end on the way of the light,
// in kilometres, and how much of it they take.
float engine_air_dark(vec3 world) {
    if (engine_shade_right.xyz == vec3(0.0)) return 0.0;
    vec3 way = world - INV_VIEW_MATRIX[3].xyz;
    vec2 at = vec2(dot(way, engine_shade_right.xyz) + engine_shade_right.w, dot(way, engine_shade_ahead.xyz) + engine_shade_ahead.w) / ENGINE_SHADE_NEAR;
    float square = max(abs(at.x), abs(at.y)) < 0.49 ? 0.0 : 1.0;
    if (square > 0.5) at *= ENGINE_SHADE_NEAR / ENGINE_SHADE_FAR;
    vec2 pixel = clamp(at + 0.5, 0.0, 1.0) * (ENGINE_SHADE.z - 1.0) + 0.5;
    vec3 found = engine_air_read(ENGINE_SHADE.xy + pixel + vec2(square * ENGINE_SHADE.z, 0.0));
    return found.z * clamp((found.x - dot(world, engine_air_sun.xyz) * 0.001) / max(found.x - found.y, 0.001), 0.0, 1.0);
}

vec3 engine_air_sunlight(vec3 world) { return engine_air.z <= 0.0 ? vec3(1.0) : engine_air_sun_at(world) * exp(-engine_air_dark(world)); }

// The light of the sky from a way of the world, without the disc of the sun.
vec3 engine_air_sky(vec3 way) {
    float row = engine_air_row(asin(clamp(dot(way, engine_air_up.xyz), -1.0, 1.0)), engine_air_horizon(engine_air.x, engine_air.y), ENGINE_AIR_SKY.w, true);
    return engine_air_read(ENGINE_AIR_SKY.xy + vec2(0.5 + engine_air_side(way, engine_air_up.xyz, engine_air_sun.xyz) * (ENGINE_AIR_SKY.z - 1.0), row));
}

// How much of the light of a star comes through the air, 0 where the ground hides it.
float engine_air_clear(vec3 way) {
    if (engine_air.z <= 0.0) return 1.0;
    float row = engine_air_row(asin(clamp(dot(way, engine_air_up.xyz), -1.0, 1.0)), engine_air_horizon(engine_air.x, engine_air.y), ENGINE_AIR_SKY.w, true);
    vec2 pixel = ENGINE_AIR_SKY.xy + vec2(0.5 + engine_air_side(way, engine_air_up.xyz, engine_air_sun.xyz) * (ENGINE_AIR_SKY.z - 1.0), row);
    return textureLod(sampler2D(engine_air_map, engine_tint_sampler), pixel / vec2(textureSize(engine_air_map, 0)), 0.0).a;
}

// Between two distances of the picture the air gets thicker. From far above that is most of all air, so there a place counts by how thick it is, after a height of 8 km.
float engine_air_part(float start, float rise, float far, float near, float next) {
    if (start > 0.0) {
        vec3 high = vec3(engine_air_height(engine_air.x, engine_air.y, rise, start + near), engine_air_height(engine_air.x, engine_air.y, rise, start + far), engine_air_height(engine_air.x, engine_air.y, rise, start + next));
        vec3 thick = exp(max(high, vec3(0.0)) * -0.125);
        if (thick.z - thick.x > 0.000001) return clamp((thick.y - thick.x) / (thick.z - thick.x), 0.0, 1.0);
    }
    return clamp((far - near) / (next - near), 0.0, 1.0);
}

// What the air before a place brings of its own light, and how much of the light of the place it lets through.
void engine_air_before(vec3 way, float metres, out vec3 light, out vec3 through) {
    light = vec3(0.0);
    through = vec3(1.0);
    if (engine_air.z <= 0.0) return;
    float rise = clamp(dot(way, engine_air_up.xyz), -1.0, 1.0);
    float start = engine_air_enter(engine_air.x, engine_air.y, rise), long_way = engine_air_long(engine_air.z, engine_air.x, engine_air.y, rise, start);
    float gone = max(metres * 0.001 - start, 0.0), far = min(gone, long_way), share = sqrt(far / long_way);
    float angle = asin(rise), horizon = engine_air_horizon(engine_air.x, engine_air.y);
    float row = engine_air_row(angle, horizon, ENGINE_AIR_BEFORE.w, false);
    if (start > 0.0) {
        float column = min(floor(share * (ENGINE_AIR_DEPTH.z - 1.0)), ENGINE_AIR_DEPTH.z - 2.0);
        vec2 between = vec2(column, column + 1.0) / (ENGINE_AIR_DEPTH.z - 1.0);
        between *= between * long_way;
        vec3 before = between.x * engine_air_read(ENGINE_AIR_DEPTH.xy + vec2(0.5 + column, row)), after = between.y * engine_air_read(ENGINE_AIR_DEPTH.xy + vec2(1.5 + column, row));
        through = exp(-mix(before, after, engine_air_part(start, rise, far, between.x, between.y)));
    } else through = exp(-far * engine_air_read(ENGINE_AIR_DEPTH.xy + vec2(0.5 + share * (ENGINE_AIR_DEPTH.z - 1.0), row)));
    vec2 at = ENGINE_AIR_BEFORE.xy + vec2(0.5 + engine_air_side(way, engine_air_up.xyz, engine_air_sun.xyz) * (ENGINE_AIR_BEFORE.z - 1.0), row);
    float slice = min(floor(share * ENGINE_AIR_SLICES), ENGINE_AIR_SLICES - 1.0);
    vec2 ends = vec2(slice, slice + 1.0) / ENGINE_AIR_SLICES;
    ends *= ends * long_way;
    float part = engine_air_part(start, rise, far, ends.x, ends.y);
    vec3 near_light = slice < 0.5 ? vec3(0.0) : engine_air_read(at + vec2(mod(slice - 1.0, 8.0), floor((slice - 1.0) / 8.0)) * ENGINE_AIR_BEFORE.zw);
    light = mix(near_light, engine_air_read(at + vec2(mod(slice, 8.0), floor(slice / 8.0)) * ENGINE_AIR_BEFORE.zw), part);
    // Behind the lowest place of a way the air is as thick again.
    if (start > 0.0) {
        float more = clamp(gone / long_way - 1.0, 0.0, 1.0);
        light += light * through * more;
        through = pow(through, vec3(1.0 + more));
    }
}
#endif
