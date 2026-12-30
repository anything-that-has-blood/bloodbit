#ifdef IN_FRAGMENT
// The light that a ray of a probe finds, and how far it is there: a row for each probe, a column for each way.
layout(location = 0) out vec4 found;

void main() {
    ivec2 at = ivec2(gl_FragCoord.xy);
    found = vec4(0.0);
    if (at.y >= int(lattice[1].w)) return;
    vec4 probe = lattice[LATTICE_FRESH + 2 * at.y], how = lattice[LATTICE_FRESH + 2 * at.y + 1];
    vec3 way = lattice_way(at.x, how.y);
    seed = (uint(at.x) + 1u) * 73856093u ^ (uint(how.y * 16.0) + 1u) * 19349663u;
    Hit hit = cast_ray(probe.xyz, way, screen_bounce.x, SEEN);
    found.a = hit.distance;
    if (hit.copy < 0) return;
    vec3 face;
    bool inside;
    Surface here = hit_surface(hit, way, 0.1 * hit.distance, face, inside);
    int kind = int(rows[COPIES + COPY * hit.copy + 9].w);
    if (inside && (kind & BOTH) == 0) { found.a = 0.0; return; }
    vec3 place = probe.xyz + hit.distance * way;
    wetted(COPIES + COPY * hit.copy, place, distance(place, screen_world[3].xyz), here);
    // The light of a panel or a tube is there already.
    vec3 value = (kind & LAMP) != 0 ? vec3(0.0) : here.glow;
    if ((kind & UNLIT) != 0) value += (kind & LAMP) != 0 ? vec3(0.0) : here.paint;
    else {
        vec3 matt = here.paint * (1.0 - here.metal);
        float bias = max(0.001, 0.000002 * length(place));
        value += direct_light(place + face * bias, here.normal, -way, coat_of(COPIES + COPY * hit.copy, matt, vec3(0.0), 1.0, face, bias));
        value += rows[3].rgb * matt * here.open;
#ifdef LATTICE_LIGHT
        // Walls as white as nothing is would keep old light for seconds.
        value += lattice_light(place, here.normal, -way) * min(matt, vec3(0.9)) * here.open;
#endif
    }
    found.rgb = only_finite(min(value * here.alpha, vec3(12.0)));
}
#endif
