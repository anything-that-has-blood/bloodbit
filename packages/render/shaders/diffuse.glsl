#ifdef IN_FRAGMENT
layout(set = 0, binding = 7) uniform texture2D depths;
layout(set = 0, binding = 8) uniform texture2D normals;
layout(set = 0, binding = 9) uniform texture2D motions;
layout(set = 0, binding = 10) uniform texture2D points;
layout(set = 0, binding = 11) uniform texture2D lights;
layout(set = 0, binding = 12) uniform texture2D guides;
#ifdef CACHE
layout(set = 0, binding = 13) uniform texture2D probes;
layout(set = 0, binding = 14) uniform texture2D irradiance;
#endif
// Hit and sample count, incident radiance and weight, receiver normal, solid angle per unit area and depth.
layout(location = 0) out vec4 point;
layout(location = 1) out vec4 light;
layout(location = 2) out vec4 guide;
#ifdef SHARE
layout(set = 0, binding = 13) uniform texture2D old_light;
layout(set = 0, binding = 14) uniform texture2D old_guide;
layout(location = 3) out vec4 bounce;
layout(location = 4) out vec4 surface;
#endif

struct Reservoir { vec3 hit; vec3 radiance; float geometry; float target; float sum; float count; };
float brightness(vec3 value) { return dot(value, vec3(0.2126, 0.7152, 0.0722)); }

void offer(inout Reservoir r, vec3 hit, vec3 value, float geometry, float target, float weight, float count) {
    r.count += count;
    r.sum += weight;
    if (random_value() * r.sum < weight) {
        r.hit = hit;
        r.radiance = value;
        r.geometry = geometry;
        r.target = target;
    }
}

float factor(Reservoir r) { return min(32.0, r.sum / max(0.000001, r.count * r.target)); }

void gather(inout Reservoir r, vec3 start, vec3 n) {
    vec3 way = hemisphere(n);
    Hit hit = cast_ray(start, way, screen_bounce.x, SEEN);
    if (hit.copy < 0) { r.count++; return; }
    vec3 face;
    bool inside;
    Surface here = hit_surface(hit, way, 0.01 * hit.distance, face, inside);
    int kind = int(rows[COPIES + COPY * hit.copy + 9].w);
    if (inside && (kind & BOTH) == 0) { r.count++; return; }
    vec3 place = start + hit.distance * way;
    wetted(COPIES + COPY * hit.copy, place, distance(place, screen_world[3].xyz), here);
    // The light of a panel or a tube is there already.
    vec3 value = (kind & LAMP) != 0 ? vec3(0.0) : here.glow;
    if ((kind & UNLIT) != 0) value += (kind & LAMP) != 0 ? vec3(0.0) : here.paint;
    else {
        float bias = max(0.0003, 0.000002 * length(place));
        Coat coat = coat_of(COPIES + COPY * hit.copy, here.paint * (1.0 - here.metal), vec3(0.0), 1.0, face, bias);
        value += direct_light(place + face * bias, here.normal, -way, coat);
        value += rows[3].rgb * coat.matt * here.open;
#ifdef CACHE
        value += cached_light(probes, irradiance, place, here.normal) * coat.matt * here.open;
#endif
    }
    value = min(value * here.alpha, vec3(12.0));
    float geometry = dot(face, -way) / max(0.0001, hit.distance * hit.distance);
    float pdf = max(0.0001, dot(n, way));
    offer(r, place, value, geometry, brightness(value) * pdf, brightness(value), 1.0);
}

// Reconnect to the same point. A nearer hit, even on a thin wall, blocks the old path.
void reuse(inout Reservoir r, ivec2 at, vec3 start, vec3 n, float depth, float limit) {
    vec4 old = texelFetch(guides, at, 0);
    if (old.w <= 0.0 || abs(depth - old.w) > depth * 0.015 || dot(n, unfolded(old.xy)) < 0.96) return;
    vec4 sample_point = texelFetch(points, at, 0);
    vec4 value = texelFetch(lights, at, 0);
    float count = min(limit, sample_point.w);
    if (value.w <= 0.0) { r.count += count; return; }
    vec3 delta = sample_point.xyz - start;
    float distance = length(delta);
    if (distance < 0.001 || distance > screen_bounce.x || dot(delta, n) <= 0.0) return;
    vec3 way = delta / distance;
    float tolerance = max(0.0003, distance * 0.0001);
    Hit hit = cast_ray(start, way, distance + tolerance, SEEN);
    if (hit.copy < 0 || abs(hit.distance - distance) > tolerance) return;
    int index = COPIES + COPY * hit.copy;
    int a = corners_of(index, hit.triangle);
    vec3 face = normalize(normal_to_world(index, cross(rows[a+2].xyz - rows[a].xyz, rows[a+1].xyz - rows[a].xyz)) * rows[index+9].y);
    if (dot(face, way) > 0.0 && (int(rows[index+9].w) & BOTH) == 0) return;
    float geometry = abs(dot(face, way)) / max(0.0001, distance * distance);
    float ratio = geometry / max(0.000001, old.z);
    if (ratio < 0.1 || ratio > 10.0) return;
    float target = brightness(value.rgb) * dot(n, way);
    offer(r, sample_point.xyz, value.rgb, geometry, target, target * value.w * count * ratio, count);
}

void main() {
    ivec2 at = ivec2(gl_FragCoord.xy);
    int phase = int(screen_bounce.y) & 3;
    ivec2 pixel = min(at * 2 + ivec2(phase & 1, phase >> 1), textureSize(depths, 0) - 1);
    float depth = texelFetch(depths, pixel, 0).r;
    point = light = guide = vec4(0.0);
#ifdef SHARE
    bounce = surface = vec4(0.0);
#endif
    if (depth <= 0.0) return;
    vec2 uv = (vec2(pixel) + 0.5) / screen_size.xy;
    vec3 place = screen_place(uv, depth);
    vec3 centre = (screen_world * vec4(place, 1.0)).xyz;
    vec3 n = normalize(mat3(screen_world) * (texelFetch(normals, pixel, 0).xyz * 2.0 - 1.0));
    float width = (screen_occlusion.z > 0.5 ? 1.0 : -place.z) * 1.5 / (screen_projection[0][0] * screen_size.x);
    vec3 start = centre + n * (max(width, 0.0003) + fract(rows[3].w) * length(place));
    vec2 previous = uv - texelFetch(motions, pixel, 0).xy;
    vec4 before = screen_before * vec4(centre, 1.0);
    bool valid = screen_bounce.z > 0.0 && rows[2].w > 0.0 && before.w > 0.0 && all(greaterThanEqual(previous, vec2(0.0))) && all(lessThan(previous, vec2(1.0)));
    ivec2 last = ivec2(previous * screen_size.xy * 0.5);
    seed = (uint(at.x)+1u)*73856093u ^ (uint(at.y)+1u)*19349663u ^ (uint(screen_bounce.y)+1u)*83492791u;
#ifndef SHARE
    Reservoir r = Reservoir(vec3(0), vec3(0), 0.0, 0.0, 0.0, 0.0);
    gather(r, start, n);
    gather(r, start, n);
    if (valid) reuse(r, last, start, n, before.z / before.w, 12.0);
    point = vec4(r.hit, r.count);
    light = vec4(only_finite(r.radiance), only_finite(vec3(factor(r))).x);
    guide = vec4(folded(n), r.geometry, depth);
#else
    // Only the temporal selection survives into the next frame.
    point = texelFetch(points, at, 0);
    light = texelFetch(lights, at, 0);
    guide = texelFetch(guides, at, 0);
    float target = light.w > 0.0 ? brightness(light.rgb) * max(0.0, dot(n, normalize(point.xyz - start))) : 0.0;
    Reservoir r = Reservoir(point.xyz, light.rgb, guide.z, target, target * light.w * point.w, point.w);
    if (screen_bounce.w > 1.0) {
        float angle = 6.2831853 * random_value();
        for (int i = 0; i < 4; ++i) {
            ivec2 neighbour = at + ivec2(round(vec2(cos(angle), sin(angle)) * (1.0 + 4.0 * random_value())));
            angle += 1.5707963;
            if (all(greaterThanEqual(neighbour, ivec2(0))) && all(lessThan(neighbour, textureSize(points, 0))))
                reuse(r, neighbour, start, n, depth, 8.0);
        }
    }
    surface = vec4(n, depth);
    bounce = vec4(only_finite(r.radiance * (r.sum / max(0.000001, r.count * brightness(r.radiance)))), 1.0);
    if (!valid) return;
    vec4 old = texelFetch(old_guide, last, 0);
    if (abs(old.w - before.z / before.w) > depth * 0.015 || dot(old.xyz, n) < 0.96) return;
    vec4 kept = texelFetch(old_light, last, 0);
    bounce.a = min(kept.a + 1.0, 12.0);
    bounce.rgb = mix(only_finite(kept.rgb), bounce.rgb, 1.0 / bounce.a);
#endif
}
#endif
