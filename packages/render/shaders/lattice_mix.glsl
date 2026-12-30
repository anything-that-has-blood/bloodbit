// Brings what the rays of this picture found to the tiles of their probes: over the light and the distances that they know.
#ifdef DEEP
#define SIDE LATTICE_DEPTH_SIDE
#else
#define SIDE LATTICE_LIGHT_SIDE
#endif
#ifdef IN_VERTEX
layout(location = 0) out vec2 on_tile;
layout(location = 1) flat out int row;
void main() {
    row = gl_InstanceIndex;
    int probe = int(lattice[LATTICE_FRESH + 2 * row].w);
    vec2 corner = vec2(gl_VertexIndex == 1 || gl_VertexIndex == 2 || gl_VertexIndex == 4 ? 1.0 : 0.0, gl_VertexIndex == 2 || gl_VertexIndex >= 4 ? 1.0 : 0.0);
    on_tile = corner * SIDE;
    vec2 uv = (vec2(lattice_tile(probe)) + corner) / vec2(128.0, float(LATTICE_SIDES.z * LATTICE_LEVELS));
    gl_Position = vec4(uv * vec2(2.0, -2.0) + vec2(-1.0, 1.0), 0.0, 1.0);
}
#endif
#ifdef IN_FRAGMENT
layout(set = 0, binding = 0) uniform texture2D rays;
layout(location = 0) in vec2 on_tile;
layout(location = 1) flat in int row;
layout(location = 0) out vec4 painted;

void main() {
    vec4 how = lattice[LATTICE_FRESH + 2 * row + 1];
    // The rim of a tile is what lies on the other side of its edge, so that the sampler goes over it.
    vec2 f = (floor(on_tile) + 0.5 - 0.5 * SIDE) / (0.5 * SIDE - 1.0);
    if (abs(f.x) > 1.0) { f.x = sign(f.x) * 2.0 - f.x; f.y = -f.y; }
    if (abs(f.y) > 1.0) { f.y = sign(f.y) * 2.0 - f.y; f.x = -f.x; }
    vec3 way = lattice_unfolded(f);
    vec3 sum = vec3(0.0);
    float total = 0.0;
    for (int i = 0; i < LATTICE_WAYS; ++i) {
        vec4 ray = texelFetch(rays, ivec2(i, row), 0);
        float weight = max(0.0, dot(way, lattice_way(i, how.y)));
#ifdef DEEP
        weight = pow(weight, 40.0);
        float far = min(ray.a, how.z);
        ray.rgb = vec3(far, far * far, 0.0);
#endif
        sum += weight * ray.rgb;
        total += weight;
    }
    painted = vec4(sum / max(total, 0.000001), how.x);
}
#endif
