#ifdef IN_FRAGMENT
// rays.blood packs the lights, the copies, the tree over them, and for each mesh its corners, its normals and its tree.
layout(std430, set = 0, binding = 0) readonly buffer World { vec4 rows[]; };
// The pictures of all materials, as they are and as light: one layer for each.
layout(set = 0, binding = 2) uniform texture2DArray pictures;
layout(set = 0, binding = 3) uniform texture2DArray colours;
layout(set = 0, binding = 4) uniform sampler tiled;
layout(set = 0, binding = 5) uniform texture2D panorama;
#ifndef HYBRID
// The light without the glints, and how bright these are. They go round the filter: so they stay sharp, and no old picture has a part in them.
layout(location = 0) out vec4 light;
// The normal folded into two numbers, the name of the copy, and how far it is: below zero for mirrors and glass.
// Where a smooth mirror shows a thing, the normal is that of the thing, and the name is below zero and of both.
layout(location = 1) out vec4 guide;
// How many pixels the place moved since the last picture, how far it was then (0 for metal and glass whose light follows what they show, and below it the colour of a glint), and how little its light depends on the eye.
layout(location = 2) out vec4 drift;
// The colour of the surface. The light is without it, so that the filter smooths only light.
layout(location = 3) out vec4 surface;
#endif

const int SIZES = 1024;
const int LAMP_CELLS = 1292;
// How wet all things are, how much rain falls and where the middle of the scene lies, then the seconds of the rings and whether a roof keeps things dry.
const int RAIN = 4878;
const int COPIES = 4880;
const int COPY = 13;
const int SEEN = 1;
const int DARK = 2;
const int CLEAR = 4;
const int UNLIT = 1;
const int THIN = 2;
const int SHARP = 4;
const int GLASSY = 8;
const int BOTH = 16;
const int BENT = 32;
const int LAMP = 64;
const int PAINTED = 128;

// With air its texts stand here, see `Texts.part`.

uint seed;
float random_value() {
    seed ^= seed >> 16;
    seed *= 0x7feb352du;
    seed ^= seed >> 15;
    seed *= 0x846ca68bu;
    seed ^= seed >> 16;
    return float(seed >> 8) * (1.0 / 16777216.0);
}

vec3 hemisphere(vec3 normal) {
    float z = 2.0 * random_value() - 1.0;
    float angle = 6.2831853 * random_value();
    vec3 sphere = vec3(vec2(cos(angle), sin(angle)) * sqrt(max(0.0, 1.0 - z*z)), z);
    return normalize(normal * 1.00001 + sphere);
}

#ifdef AIR
#define SUN_LIGHT rows[AIR_ROWS + 6].rgb
#else
#define SUN_LIGHT rows[2].rgb
#endif

struct Hit { int copy; int triangle; float distance; vec2 bary; };

vec3 to_mesh(int at, vec4 place) { return vec3(dot(rows[at], place), dot(rows[at+1], place), dot(rows[at+2], place)); }
vec3 normal_to_world(int at, vec3 n) { return rows[at].xyz * n.x + rows[at+1].xyz * n.y + rows[at+2].xyz * n.z; }

vec3 unfolded(vec2 f) {
    vec3 n = vec3(f, 1.0 - abs(f.x) - abs(f.y));
    float back = max(-n.z, 0.0);
    n.xy += vec2(n.x >= 0.0 ? -back : back, n.y >= 0.0 ? -back : back);
    return normalize(n);
}

vec3 blend(vec3 a, vec3 b, vec3 c, vec2 bary) { return a * (1.0 - bary.x - bary.y) + b * bary.x + c * bary.y; }

int corners_of(int at, int triangle) { return int(rows[at+5].x) + 3 * triangle; }

vec2 place_on_picture(int at, int normals, vec2 bary) {
    return (rows[normals].zw * (1.0 - bary.x - bary.y) + rows[normals+1].zw * bary.x + rows[normals+2].zw * bary.y) * rows[at+11].xy;
}

// The colour of a corner, see `kept_colour`.
vec4 corner_colour(float kept) {
    uint bits = floatBitsToUint(kept);
    uint colour = (bits & 0x7fffffu) | ((bits >> 8) & 0x800000u);
    return vec4(float(colour & 255u), float((colour >> 8) & 255u), float(colour >> 16), 0.0) / 255.0 + vec4(0.0, 0.0, 0.0, float(((bits >> 23) & 255u) - 64u) / 63.0);
}

vec4 corner_colours(int corners, vec2 bary) {
    return corner_colour(rows[corners].w) * (1.0 - bary.x - bary.y) + corner_colour(rows[corners+1].w) * bary.x + corner_colour(rows[corners+2].w) * bary.y;
}

// The middle of the pixel for a picture that shows its pixels.
vec2 snapped(int at, float layer, vec2 uv) {
    if ((int(rows[at+9].w) & SHARP) == 0) return uv;
    vec2 size = rows[SIZES + int(layer) - 1].xy;
    return (floor(uv * size) + 0.5) / size;
}

// The alpha of a surface with holes is all or nothing.
float cut_out(float alpha, int kind, float least) {
    if (least <= 0.0) return min(alpha, 1.0);
    return alpha < least ? 0.0 : (kind & THIN) != 0 ? min(alpha, 1.0) : 1.0;
}

// How much light a hit keeps back.
float cover(Hit hit) {
    int at = COPIES + COPY * hit.copy;
    float alpha = rows[at+9].x, layer = rows[at+10].x;
    if (hit.triangle < 0) return alpha;
    if (layer == 0.0) return min(alpha, 1.0);
    int corners = corners_of(at, hit.triangle);
    vec2 uv = snapped(at, layer, place_on_picture(at, corners + 3 * int(rows[at+5].y), hit.bary));
    int kind = int(rows[at+9].w);
    alpha *= textureLod(sampler2DArray(pictures, tiled), vec3(uv, layer - 1.0), 0.0).a;
    if ((kind & PAINTED) == 0) alpha *= corner_colours(corners, hit.bary).a;
    return cut_out(alpha, kind, rows[at+11].w);
}

#ifdef HARDWARE_RAYS
layout(set = 0, binding = 6) uniform accelerationStructureEXT world;

Hit cast_triangles(vec3 origin, vec3 way, float limit, int mask) {
    if (limit <= 0.0001) return Hit(-1, 0, limit, vec2(0.0));
    rayQueryEXT query;
    rayQueryInitializeEXT(query, world, mask == DARK ? gl_RayFlagsOpaqueEXT | gl_RayFlagsTerminateOnFirstHitEXT : gl_RayFlagsOpaqueEXT, uint(mask), origin, 0.0001, way, limit);
    for (int step = 0; step < 4096 && rayQueryProceedEXT(query); ++step) {}
    if (rayQueryGetIntersectionTypeEXT(query, true) == gl_RayQueryCommittedIntersectionNoneEXT) return Hit(-1, 0, limit, vec2(0.0));
    return Hit(rayQueryGetIntersectionInstanceCustomIndexEXT(query, true), rayQueryGetIntersectionPrimitiveIndexEXT(query, true),
               rayQueryGetIntersectionTEXT(query, true), rayQueryGetIntersectionBarycentricsEXT(query, true));
}
#else
bool meets(vec4 low, vec4 high, vec3 origin, vec3 inv, float limit) {
    vec3 a = (low.xyz - origin) * inv;
    vec3 b = (high.xyz - origin) * inv;
    vec3 near = min(a, b), far = max(a, b);
    return max(max(near.x, near.y), max(near.z, 0.0)) <= min(min(far.x, far.y), min(far.z, limit)) * 1.000001;
}

vec3 inverse_way(vec3 way) { return 1.0 / mix(way, vec3(1e-20), lessThan(abs(way), vec3(1e-20))); }

void cast_mesh(int copy, vec3 origin, vec3 way, bool any, inout Hit best) {
    vec4 mesh = rows[COPIES + COPY * copy + 5];
    vec3 inv = inverse_way(way);
    int corners = int(mesh.x);
    int start = corners + 6 * int(mesh.y);
    int end = corners + int(mesh.z);
    int node = start;
    while (node < end) {
        vec4 low = rows[node], high = rows[node+1];
        if (!meets(low, high, origin, inv, best.distance)) { node = max(start + int(low.w), node + 2); continue; }
        node += 2;
        int leaf = int(high.w);
        for (int triangle = leaf >> 3; triangle < (leaf >> 3) + (leaf & 7); ++triangle) {
            int at = corners + 3 * triangle;
            vec3 point = rows[at].xyz;
            vec3 edge = rows[at+1].xyz - point, other = rows[at+2].xyz - point;
            vec3 p = cross(way, other);
            float det = dot(edge, p);
            if (det == 0.0) continue;
            vec3 from = origin - point;
            float u = dot(from, p) / det;
            if (u < -0.001 || u > 1.001) continue;
            vec3 q = cross(from, edge);
            float v = dot(way, q) / det;
            float inner = min(u, min(v, 1.0 - u - v));
            if (inner < -0.001) continue;
            // Two triangles share a line, and rounding must not let a ray through between them.
            if (inner < 0.0 && -inner * abs(det) > 0.0000005 * sqrt(dot(from, from) * dot(way, way) * max(dot(edge, edge), dot(other, other)))) continue;
            float distance = dot(other, q) / det;
            if (distance <= 0.0001 || distance >= best.distance) continue;
            best = Hit(copy, triangle, distance, vec2(u, v));
            if (any) return;
        }
    }
}

Hit cast_triangles(vec3 origin, vec3 way, float limit, int mask) {
    Hit best = Hit(-1, 0, limit, vec2(0.0));
    vec3 inv = inverse_way(way);
    int start = int(rows[0].x);
    int end = start + int(rows[0].y);
    int node = start;
    while (node < end) {
        vec4 low = rows[node], high = rows[node+1];
        if (!meets(low, high, origin, inv, best.distance)) { node = max(start + int(low.w), node + 2); continue; }
        node += 2;
        if (high.w == 0.0) continue;
        int copy = int(high.w) - 1;
        int at = COPIES + COPY * copy;
        if ((int(rows[at+5].w) & mask) == 0) continue;
        cast_mesh(copy, to_mesh(at, vec4(origin, 1.0)), to_mesh(at, vec4(way, 0.0)), mask == DARK, best);
        if (mask == DARK && best.copy >= 0) return best;
    }
    return best;
}
#endif

vec2 folded(vec3 n);

vec2 solid_span(int at, vec3 origin, vec3 way) {
    vec3 size = rows[at+1].xyz;
    vec2 empty = vec2(1e30, -1e30);
    if (any(lessThanEqual(size, vec3(0.0)))) return empty;
    vec3 p = (origin - rows[at].xyz) / size, d = way / size;
    int kind = int(rows[at].w);
    vec3 safe = mix(d, vec3(1e-18), lessThan(abs(d), vec3(1e-18)));
    vec3 a = (-1.0 - p) / safe, b = (1.0 - p) / safe;
    vec3 lo = min(a, b), hi = max(a, b);
    if (kind == 1) return vec2(max(lo.x, max(lo.y, lo.z)), min(hi.x, min(hi.y, hi.z)));
    if (kind == 2) { p.z = 0.0; d.z = 0.0; }
    float aa = dot(d,d), half_b = dot(p,d), c = dot(p,p) - 1.0;
    if (aa < 1e-24) return c <= 0.0 ? vec2(lo.z, hi.z) : empty;
    float discriminant = half_b * half_b - aa * c;
    if (discriminant < 0.0) return empty;
    vec2 span = (-half_b + vec2(-1.0, 1.0) * sqrt(discriminant)) / aa;
    return kind == 2 ? vec2(max(span.x, lo.z), min(span.y, hi.z)) : span;
}

vec3 solid_normal(int at, vec3 point) {
    vec3 size = rows[at+1].xyz, p = (point - rows[at].xyz) / size;
    int kind = int(rows[at].w);
    vec3 extent = abs(p);
    if (kind == 1) {
        if (extent.x >= max(extent.y, extent.z)) return vec3(sign(p.x),0,0);
        if (extent.y >= extent.z) return vec3(0,sign(p.y),0);
        return vec3(0,0,sign(p.z));
    }
    if (kind == 2) {
        if (extent.z > length(p.xy)) return vec3(0,0,sign(p.z));
        p.z = 0.0;
    }
    return p / size;
}

void solid_interval(vec2 span, int front, int back, inout float distance, inout int side) {
    if (span.x > span.y) return;
    bool entering = span.x > 0.0001;
    float t = entering ? span.x : span.y;
    if (t <= 0.0001 || t >= distance) return;
    distance = t;
    side = entering ? front : back;
}

Hit cast_ray(vec3 origin, vec3 way, float limit, int mask) {
    Hit best = cast_triangles(origin, way, limit, mask);
    int base = 8 + 3 * int(rows[0].z);
    int count = int(rows[base+1].w);
    for (int i = 0; i < count; ++i) {
        int at = base + 6 + 5 * i;
        if ((int(rows[at].y) & mask) == 0) continue;
        int copy = int(rows[at].x), operation = int(rows[at].z);
        int place = COPIES + COPY * copy;
        if (rows[place+9].y == 0.0) continue;
        vec3 p = to_mesh(place, vec4(origin,1)), d = to_mesh(place, vec4(way,0));
        vec2 a = solid_span(at+1, p, d), b = solid_span(at+3, p, d);
        int side = 0;
        float t = best.distance;
        if (a.x > a.y || b.x > b.y || a.y < b.x || b.y < a.x) {
            if (operation != 1) solid_interval(a, 1, 1, t, side);
            if (operation == 0) solid_interval(b, 2, 2, t, side);
        } else if (operation == 0) {
            solid_interval(vec2(min(a.x,b.x), max(a.y,b.y)), a.x <= b.x ? 1 : 2, a.y >= b.y ? 1 : 2, t, side);
        } else if (operation == 1) {
            solid_interval(vec2(max(a.x,b.x), min(a.y,b.y)), a.x >= b.x ? 1 : 2, a.y <= b.y ? 1 : 2, t, side);
        } else {
            if (a.x < b.x) solid_interval(vec2(a.x,b.x), 1, -2, t, side);
            if (b.y < a.y) solid_interval(vec2(b.y,a.y), -2, 1, t, side);
        }
        if (side == 0) continue;
        vec3 normal = solid_normal(at + (side == 1 ? 1 : 3), p + t*d);
        best = Hit(copy, -1, t, folded(normal_to_world(place, side < 0 ? -normal : normal)));
    }
    return best;
}

float transmission(vec3 start, vec3 way, float limit, bool focused) {
    if (cast_ray(start, way, limit, DARK).copy >= 0) return 0.0;
    float open = 1.0;
    if (rows[3].w < 0.5) return open;
    for (int i = 0; i < 16; ++i) {
        Hit hit = cast_ray(start, way, limit, CLEAR);
        if (hit.copy < 0) break;
        if (focused && (int(rows[COPIES + COPY * hit.copy + 9].w) & GLASSY) != 0) return 0.0;
        open *= 1.0 - cover(hit);
        if (open <= 0.0) return 0.0;
        start += way * (hit.distance + 0.0002);
        limit -= hit.distance + 0.0002;
    }
    return open;
}

float visibility(vec3 start, vec3 way, float limit) { return transmission(start, way, limit, false); }

vec2 folded(vec3 n) {
    n /= abs(n.x) + abs(n.y) + abs(n.z);
    vec2 side = vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0);
    return n.z >= 0.0 ? n.xy : (1.0 - abs(n.yx)) * side;
}

// Less light than this is not worth a ray: most of a smooth surface throws no light of a lamp to the eye.
const float UNSEEN = 0.00002;

// What a surface does with light: the colour of its matt part, the colour of its shine straight from before, and how rough it is.
// `through` is the colour of the light that goes through it, and after how many metres it has this colour: 0 for a sheet, whose other side lies `across`.
struct Coat { vec3 matt; vec3 base; float rough; vec4 through; vec3 across; };

Coat a_coat(vec3 matt, vec3 base, float rough) { return Coat(matt, base, rough, vec4(0.0), vec3(0.0)); }

Coat coat_of(int at, vec3 matt, vec3 base, float rough, vec3 face, float bias) {
    vec4 through = rows[at+12];
    return Coat(matt, base, rough, through, through.a > 0.0 ? vec3(0.0) : face * (-2.0 * bias));
}

vec3 shine_from(vec3 base, float to_half) { return base + (1.0 - base) * pow(clamp(1.0 - to_half, 0.0, 1.0), 5.0); }

// The part of the light from `way` that goes to the eye.
vec3 thrown(Coat coat, vec3 n, vec3 eye, vec3 way) {
    if (coat.rough < 0.0) return coat.matt * (1.0 / 12.5663706);
    float to_light = dot(n, way);
    vec3 sheet = coat.through.a > 0.0 ? vec3(0.0) : coat.through.rgb;
    if (to_light <= 0.0) return coat.matt * sheet;
    vec3 half_way = normalize(way + eye);
    vec3 shine = shine_from(coat.base, dot(eye, half_way));
    float mirrors = engine_mirrors(to_light, max(dot(n, eye), 0.0001), max(dot(n, half_way), 0.0), coat.rough * coat.rough);
    return (coat.matt * (1.0 - shine) + shine * (3.141592654 * mirrors)) * to_light + coat.matt * (1.0 - (1.0 - shine) * to_light) * sheet;
}

// A sheet does not hide the light from itself.
vec3 lit_from(Coat coat, vec3 point, vec3 way) { return dot(coat.across, way) > 0.0 ? point + coat.across : point; }

vec3 left_after(Coat coat, float depths) { return pow(clamp(coat.through.rgb, 0.0001, 0.9999), vec3(depths)); }

// The most light that goes through a body from its other side to the eye, as `engine_far_side` and `engine_left_after` in `surface_end.glsl`.
vec3 thrown_through(Coat coat, vec3 n, vec3 way) { return coat.through.a > 0.0 ? coat.matt * left_after(coat, 0.4) * clamp(0.3 - dot(n, way), 0.0, 1.0) : vec3(0.0); }

// The part of it that is left after the way through the body.
vec3 part_through(Coat coat, vec3 point, vec3 way, float limit) {
    float most = max(coat.through.r, max(coat.through.g, coat.through.b));
    float reach = min(coat.through.a * min(4.6 / -log(clamp(most, 0.0001, 0.9)), 12.0), limit);
    vec3 side = normalize(cross(way, abs(way.y) < 0.9 ? vec3(0,1,0) : vec3(1,0,0)));
    float angle = 6.2831853 * random_value();
    // Light spreads in the body, so the shadow of its own shape is soft.
    vec3 start = point + (cos(angle) * side + sin(angle) * cross(way, side)) * (coat.through.a * 0.5 * sqrt(random_value())) + way * reach;
    float open = visibility(start, way, limit - reach);
    if (open <= 0.0) return vec3(0.0);
    return open * left_after(coat, (reach - cast_ray(start, -way, reach, DARK | CLEAR).distance) / coat.through.a);
}

// Entry and optical depth through a homogeneous box, or the whole view for unbounded fog.
vec2 medium(vec3 start, vec3 way, float limit) {
    int at = 8 + 3 * int(rows[0].z);
    float density = rows[at].w;
    if (density <= 0.0) return vec2(0.0);
    vec3 extent = rows[at+2].xyz;
    if (any(lessThanEqual(extent, vec3(0.0)))) return vec2(0.0, density * min(limit, rows[7].y));
    vec3 centre = rows[at+1].xyz - start;
    vec3 safe = mix(way, vec3(1e-12), lessThan(abs(way), vec3(1e-12)));
    vec3 a = (centre - extent) / safe, b = (centre + extent) / safe;
    vec3 lo = min(a, b), hi = max(a, b);
    float enter = max(0.0, max(lo.x, max(lo.y, lo.z)));
    float leave = min(limit, min(hi.x, min(hi.y, hi.z)));
    return vec2(enter, density * max(0.0, leave - enter));
}

float brightness_of(vec3 light) { return dot(light, vec3(0.2126, 0.7152, 0.0722)); }

// The list of the lamps near a place: where it begins, or -1 for all lamps, and how long it is.
ivec2 lamps_near(vec3 point) {
    vec4 cells = rows[LAMP_CELLS];
    if (cells.w > 0.0) {
        ivec3 cell = ivec3(floor((point - cells.xyz) / cells.w)), many = ivec3(rows[LAMP_CELLS + 1].xyz);
        if (all(greaterThanEqual(cell, ivec3(0))) && all(lessThan(cell, many))) {
            int at = (cell.y * many.z + cell.z) * many.x + cell.x;
            int list = int(rows[LAMP_CELLS + 2 + at / 4][at % 4]);
            return ivec2(list / 512, list % 512);
        }
    }
    return ivec2(-1, int(rows[0].z));
}

// The row of a lamp in such a list.
int lamp_of(int first, int number) {
    if (first >= 0) {
        int place = first + number, two = int(rows[LAMP_CELLS + 514 + place / 8][place / 2 % 4]);
        number = place % 2 == 0 ? two % 512 : two / 512;
    }
    return 8 + 3 * number;
}

// The way to a lamp, how far it is, and how much of its light comes here without a shadow.
float lamp_reaches(vec3 lamp, float far, vec4 cone, vec3 point, out vec3 way, out float reach) {
    way = lamp;
    reach = 1e20;
    if (far < 0.0) return 1.0;
    if (cone.w < -2.0) {
        vec3 across = normalize(cross(cone.xyz, abs(cone.y) < 0.9 ? vec3(0,1,0) : vec3(1,0,0)));
        float radius = (-2.0 - cone.w) * sqrt(random_value());
        float angle = 6.2831853 * random_value();
        way += radius * (cos(angle) * across + sin(angle) * cross(cone.xyz, across));
    }
    way -= point;
    reach = length(way);
    if (reach >= far || reach <= 0.0001) return 0.0;
    way /= reach;
    float ratio = reach / far;
    float fade = 1.0 - ratio * ratio * ratio * ratio;
    float fall = fade * fade / max(reach * reach, 0.0001);
    // The inverse area of a fixed-power emitter cancels the uniform area PDF.
    if (cone.w < -2.0) return fall * max(0.0, dot(-way, cone.xyz));
    return dot(-way, cone.xyz) < cone.w ? 0.0 : fall;
}

// A glint is the light of one lamp or of the sun on a smooth surface above this brightness.
const float GLINT = 0.05;
// A ray to a lamp costs much more than a look at it, so chance chooses among so many.
#ifdef HYBRID
const int LOOKS = 8;
#else
const int LOOKS = 16;

// The light of all glints here. Each lamp has a place of its own on a smooth surface, so chance would miss most of them. Lamps with a surface are not in it, because chance chooses the place on them.
vec3 glints_at(vec3 point, vec3 n, vec3 eye, Coat coat) {
    vec3 sum = vec3(0.0);
    ivec2 near = lamps_near(point);
    float rays = 0.0, met = 0.0;
    for (int i = -1; i < near.y; ++i) {
        vec3 way = rows[1].xyz, value = SUN_LIGHT;
        float reach = 1e20, shadow = rows[1].w;
        if (i >= 0) {
            int at = lamp_of(near.x, i);
            vec4 lamp = rows[at], colour = rows[at+1], cone = rows[at+2];
            if (cone.w < -2.0) continue;
            value = colour.rgb * lamp_reaches(lamp.xyz, colour.w, cone, point, way, reach);
            shadow = lamp.w;
        }
        value *= thrown(coat, n, eye, way);
#ifdef AIR
        if (i < 0 && brightness_of(value) > GLINT) value *= engine_air_sunlight(point);
#endif
        if (brightness_of(value) <= GLINT) continue;
        // Where so many lamps meet that more rays would not pay, the others count as the first ones do.
        float open = rays > 0.0 ? met / rays : 1.0;
        if (shadow > 0.0 && rays < 8.0) {
            open = transmission(lit_from(coat, point, way), way, reach, shadow > 1.0);
            rays += 1.0;
            met += open;
        }
        sum += value * (open * exp(-medium(point, way, reach).y));
    }
    return sum;
}
#endif

// With `faint` without what `glints_at` has.
vec3 direct_light(vec3 point, vec3 n, vec3 eye, Coat coat, bool faint) {
    vec3 light_here = vec3(0.0);
    vec3 sun = SUN_LIGHT * thrown(coat, n, eye, rows[1].xyz);
#ifdef AIR
    // The light outside of the air, and what the air and the clouds leave of it here.
    if (max(sun.r, max(sun.g, sun.b)) > UNSEEN) sun *= engine_air_sunlight(point);
#endif
    if (max(sun.r, max(sun.g, sun.b)) > UNSEEN && !(faint && brightness_of(sun) > GLINT)) light_here = sun * exp(-medium(point, rows[1].xyz, 1e20).y) * (rows[1].w > 0.0 ? visibility(lit_from(coat, point, rows[1].xyz), rows[1].xyz, 1e20) : 1.0);
    bool thick = coat.through.a > 0.0;
    if (thick && rows[1].w > 0.0) {
        vec3 inner = SUN_LIGHT * thrown_through(coat, n, rows[1].xyz);
#ifdef AIR
        inner *= engine_air_sunlight(point);
#endif
        if (max(inner.r, max(inner.g, inner.b)) > UNSEEN) light_here += inner * part_through(coat, point, rows[1].xyz, 1e20) * exp(-medium(point, rows[1].xyz, 1e20).y);
    }
    ivec2 near = lamps_near(point);
    int count = near.y;
    if (count == 0) return light_here;
    // Keep one weighted light and trace one shadow ray, even for hundreds of lamps.
    vec3 chosen = vec3(0.0), chosen_inner = vec3(0.0), direction = vec3(0.0);
    float total = 0.0, distance = 0.0, target = 0.0;
    bool shadow = false, focused = false;
    int tries = min(LOOKS, count);
    for (int i = 0; i < tries; ++i) {
        int at = lamp_of(near.x, count <= LOOKS ? i : min(int(random_value() * float(count)), count - 1));
        vec4 lamp = rows[at], colour = rows[at+1], cone = rows[at+2];
        vec3 way;
        float reach, fall = lamp_reaches(lamp.xyz, colour.w, cone, point, way, reach);
        if (fall <= 0.0) continue;
        vec3 value = colour.rgb * thrown(coat, n, eye, way) * fall;
        vec3 inner = thick && lamp.w > 0.0 ? colour.rgb * thrown_through(coat, n, way) * fall : vec3(0.0);
        if (faint && cone.w >= -2.0 && brightness_of(value) > GLINT) value = vec3(0.0);
        float weight = dot(value + inner, vec3(0.2126, 0.7152, 0.0722));
        if (weight <= UNSEEN) continue;
        total += weight;
        if (random_value() * total < weight) {
            chosen = value;
            chosen_inner = inner;
            target = weight;
            direction = way;
            distance = reach;
            shadow = lamp.w > 0.0;
            focused = lamp.w > 1.0;
        }
    }
    if (target > 0.0) {
        float open = shadow && chosen != vec3(0.0) ? transmission(lit_from(coat, point, direction), direction, distance, focused) : 1.0;
        light_here += chosen * (open * total / target * float(count) / float(tries)) * exp(-medium(point, direction, distance).y);
        if (chosen_inner != vec3(0.0)) light_here += chosen_inner * part_through(coat, point, direction, distance) * (total / target * float(count) / float(tries) * exp(-medium(point, direction, distance).y));
    }
    return light_here;
}

vec3 direct_light(vec3 point, vec3 n, vec3 eye, Coat coat) { return direct_light(point, n, eye, coat, false); }

// A way in which a rough surface mirrors the eye, met as often as the eye sees such small mirrors.
vec3 mirrored(vec3 n, vec3 eye, float rough) {
    vec3 side = normalize(cross(n, abs(n.x) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
    vec3 other = cross(n, side);
    vec3 seen = normalize(vec3(rough * dot(side, eye), rough * dot(other, eye), max(dot(n, eye), 0.0001)));
    float angle = 6.2831853 * random_value();
    float z = (1.0 - random_value()) * (1.0 + seen.z) - seen.z;
    vec3 cap = vec3(vec2(cos(angle), sin(angle)) * sqrt(clamp(1.0 - z * z, 0.0, 1.0)), z) + seen;
    vec3 half_way = normalize(vec3(cap.xy * rough, max(cap.z, 0.000001)));
    return reflect(-eye, side * half_way.x + other * half_way.y + n * half_way.z);
}

// How much of the light on such a way is not kept back by the surface itself.
float freed(float to_light, float to_eye, float rough) {
    float square = rough * rough;
    float light = sqrt(square + (1.0 - square) * to_light * to_light) / to_light;
    float eye = sqrt(square + (1.0 - square) * to_eye * to_eye) / to_eye;
    return (1.0 + eye) / (light + eye);
}

vec4 sky_of_air(vec3 way) { return textureLod(sampler2D(panorama, tiled), engine_pixel_of(way, 512.0) / vec2(textureSize(panorama, 0)), 0.0); }

// The disc of the sun in the air, where no cloud is before it. Only the eye sees it: things have its light already.
vec3 disc(vec3 way) {
    float off = length(way - rows[1].xyz), wide = rows[5].w;
#ifdef AIR
    if (wide <= 0.0 || off >= wide || asin(clamp(dot(way, engine_air_up.xyz), -1.0, 1.0)) < engine_air_horizon(engine_air_up.w, engine_air.y)) return vec3(0.0);
    return SUN_LIGHT * engine_air_sun_at(rows[AIR_ROWS].xyz) * min(1.0 / (wide * wide), 1000.0) * (0.4 + 0.6 * sqrt(1.0 - off * off / (wide * wide)));
#endif
    if (rows[4].w < 2.5 || off >= wide) return vec3(0.0);
    return rows[2].rgb * min(1.0 / (wide * wide), 1000.0) * (0.4 + 0.6 * sqrt(1.0 - off * off / (wide * wide))) * (1.0 - sky_of_air(way).a);
}

// Matt surfaces have the ambient light already, so only a `clear` way to the sky brings it.
vec3 sky(vec3 way, bool seen, bool clear) {
    int dome = 11 + 3 * int(rows[0].z);
    if (rows[4].w < 1.5 || (!seen && rows[dome].w > 0.0)) {
        int first = seen ? dome : 4;
        return engine_sky_light(rows[first].rgb, rows[first+1].rgb, rows[first+2].rgb, way, 0.0) + (clear && rows[4].w > 0.0 ? rows[3].rgb : vec3(0.0));
    }
    vec3 light = rows[4].w > 2.5 ? sky_of_air(way).rgb : textureLod(sampler2D(panorama, tiled), engine_panorama_at(way, rows[5].w), 0.0).rgb * rows[6].w;
    // Few rays from a rough surface meet a small sun in the picture. Each of them would be a white dot.
    return seen ? light : min(light, vec3(10.0));
}

// What the pictures of a material say at a hit.
// `flat_normal` is the normal without bumps, and `gloss` how much the matt part shines, as SPECULAR says it.
struct Surface { vec3 paint; float alpha; vec3 glow; float rough; float metal; float open; vec3 normal; vec3 flat_normal; float gloss; };

vec3 base_of(Surface here) { return mix(vec3(0.16 * here.gloss * here.gloss), here.paint, here.metal); }

// The rain on a solid thing, as `engine_wetted` in `surface_end.glsl` has it. Gives how deep the water stands there.
float wetted(int at, vec3 point, float far, inout Surface here) {
    vec4 rain = rows[RAIN];
    float kind = rows[at+9].w, wet = rain.x * (1.0 - fract(kind) * 1.001);
    if (wet < 0.001 || (int(kind) & (UNLIT | THIN | GLASSY)) != 0) return 0.0;
    if (rows[RAIN + 1].y > 0.0) {
        float angle = 6.2831853 * random_value();
        vec2 slant = vec2(cos(angle), sin(angle)) * 0.1 * sqrt(random_value());
        if (dot(slant, here.flat_normal.xz) < 0.0) slant = -slant;
        if (cast_ray(point + here.flat_normal * 0.01, normalize(vec3(slant.x, 1.0, slant.y)), 200.0, DARK).copy >= 0) return 0.0;
    }
    vec3 water = engine_water(min(wet, 1.0), here.flat_normal.y, point.xz + rain.zw, rain.y, rows[RAIN + 1].x, far, here.paint, here.rough, here.metal, here.gloss);
    if (water.x > 0.0) here.normal = normalize(mix(here.normal, here.flat_normal, water.x) + vec3(water.y, 0.0, water.z));
    return water.x;
}

Surface surface_at(int at, int triangle, vec2 bary, vec3 way, vec3 face, vec3 normal, float width) {
    int corners = corners_of(at, triangle);
    int normals = corners + 3 * int(rows[at+5].y);
    vec4 tint = corner_colours(corners, bary);
    vec4 paint = rows[at+3], glow = rows[at+4], layers = rows[at+10], more = rows[at+11];
    Surface found = Surface(paint.rgb * tint.rgb, 1.0, glow.rgb, glow.w, clamp(paint.w, 0.0, 1.0), 1.0, normal, normal, 0.5);
    int kind = int(rows[at+9].w);
    if ((kind & (THIN | GLASSY)) != 0 || more.w > 0.0) found.alpha = min(rows[at+9].x * tint.a, 1.0);
    if ((kind & PAINTED) != 0) {
        found.alpha = 1.0;
        if ((kind & (THIN | GLASSY)) != 0) found.alpha = min(rows[at+9].x, 1.0);
        vec2 stuff = place_on_picture(at, normals, bary);
        found.rough = stuff.x;
        found.metal = clamp(stuff.y, 0.0, 1.0);
        found.glow = found.paint * tint.a * 8.0;
    }
    if (layers == vec4(0.0)) return found;
    vec2 uv = place_on_picture(at, normals, bary);
    // How the picture runs over the surface, and how much of it the pixel covers.
    vec3 a = rows[corners].xyz, edge = rows[corners+1].xyz - a, other = rows[corners+2].xyz - a;
    vec3 up = cross(edge, other);
    vec2 along = rows[normals+1].zw - rows[normals].zw, across = rows[normals+2].zw - rows[normals].zw;
    vec3 side = cross(other, up) / dot(up, up), rise = cross(up, edge) / dot(up, up);
    vec3 x = normal_to_world(at, side * along.x + rise * across.x) * more.x;
    vec3 y = normal_to_world(at, side * along.y + rise * across.y) * more.y;
    float slant = dot(way, face);
    vec3 far = way - face * slant;
    vec3 near = cross(face, way);
    float size = max(length(near), 0.0001);
    near *= width / size;
    far *= width / (size * max(abs(slant), 0.02));
    if (size < 0.001) { near = normalize(cross(face, abs(face.x) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))) * width; far = cross(face, near); }
    vec2 dx = vec2(dot(x, near), dot(y, near)), dy = vec2(dot(x, far), dot(y, far));
    if (layers.x > 0.0) {
        vec4 texel = textureGrad(sampler2DArray(colours, tiled), vec3(snapped(at, layers.x, uv), layers.x - 1.0), dx, dy);
        found.paint *= texel.rgb;
        if ((kind & THIN) != 0 || more.w > 0.0) found.alpha = cut_out(found.alpha * texel.a, kind, more.w);
    }
    if (layers.z > 0.0) {
        vec3 texel = textureGrad(sampler2DArray(pictures, tiled), vec3(snapped(at, layers.z, uv), layers.z - 1.0), dx, dy).rgb;
        found.open = texel.r;
        found.rough *= texel.g;
        found.metal *= texel.b;
    }
    if (layers.w > 0.0) found.glow *= textureGrad(sampler2DArray(colours, tiled), vec3(snapped(at, layers.w, uv), layers.w - 1.0), dx, dy).rgb;
    float steep = max(dot(x, x), dot(y, y));
    if (layers.y > 0.0 && steep > 0.0) {
        vec4 texel = textureGrad(sampler2DArray(pictures, tiled), vec3(snapped(at, layers.y, uv), layers.y - 1.0), dx, dy);
        vec2 slope = vec2(texel.r * texel.a, texel.g) * 2.0 - 1.0;
        vec3 turn = vec3(slope.x * more.z, -slope.y * more.z, max(sqrt(max(1.0 - dot(slope, slope), 0.0)), 0.001));
        found.normal = normalize(mat3(x * inversesqrt(steep), y * inversesqrt(steep), normal) * turn);
        if (dot(found.normal, way) >= 0.0) found.normal = normal;
    }
    return found;
}

Surface hit_surface(Hit hit, vec3 way, float width, out vec3 face, out bool inside) {
    int at = COPIES + COPY * hit.copy;
    if (hit.triangle < 0) {
        face = unfolded(hit.bary);
        inside = dot(face, way) > 0.0;
        if (inside) face = -face;
        return Surface(rows[at+3].rgb, rows[at+9].x, rows[at+4].rgb, rows[at+4].w, rows[at+3].w, 1.0, face, face, 0.5);
    }
    int corners = corners_of(at, hit.triangle);
    int normals = corners + 3 * int(rows[at+5].y);
    vec3 a = rows[corners].xyz;
    face = normalize(normal_to_world(at, cross(rows[corners+2].xyz - a, rows[corners+1].xyz - a)) * rows[at+9].y);
    inside = dot(face, way) > 0.0;
    if (inside) face = -face;
    vec3 normal = normal_to_world(at, blend(unfolded(rows[normals].xy), unfolded(rows[normals+1].xy), unfolded(rows[normals+2].xy), hit.bary));
    normal = dot(normal, normal) < 1e-8 ? face : normalize(normal);
    if (dot(face, normal) < 0.0) normal = -normal;
    if (dot(normal, way) >= 0.0) normal = face;
    return surface_at(at, hit.triangle, hit.bary, way, face, normal, width);
}

#ifndef HYBRID
float reflection(float index, float cosine) {
    float r = (index - 1.0) / (index + 1.0);
    return mix(r*r, 1.0, pow(clamp(1.0 - cosine, 0.0, 1.0), 5.0));
}

// Launch paths uniformly over the cone. Gather the same flux on a tangent plane or along a beam in air.
vec3 caustic(int lamp, vec3 receiver, vec3 normal, bool air) {
    vec3 sum = vec3(0.0);
    vec4 source = rows[lamp], colour = rows[lamp+1], cone = rows[lamp+2];
    float radius = source.w - 1.0;
    vec3 side = normalize(cross(cone.xyz, abs(cone.y) < 0.9 ? vec3(0,1,0) : vec3(1,0,0)));
    const int samples = 4;
    for (int i = 0; i < samples; ++i) {
        float z = 1.0 - (1.0 - cone.w) * (float(i) + random_value()) / float(samples);
        float angle = 6.2831853 * random_value();
        vec3 way = z * cone.xyz + sqrt(max(0.0, 1.0 - z*z)) * (cos(angle) * side + sin(angle) * cross(cone.xyz, side));
        vec3 start = source.xyz, flux = colour.rgb;
        float left = colour.w;
        for (int leg = 0; leg < 3; ++leg) {
            Hit hit = cast_ray(start, way, left, DARK | CLEAR);
            if (leg > 0) {
                vec3 delta = receiver - start;
                float slope = dot(normal, way);
                float t = air ? dot(delta, way) : (slope < -0.0001 ? dot(delta, normal) / slope : -1.0);
                if (t > 0.0 && t <= hit.distance + 0.001) {
                    vec3 offset = delta - way * t;
                    float kernel = max(0.0, 1.0 - dot(offset, offset) / (radius * radius));
                    float fall = 1.0 - pow(clamp((colour.w - left + t) / colour.w, 0.0, 1.0), 4.0);
                    sum += flux * (kernel * fall * fall * exp(-medium(start, way, t).y));
                }
            }
            if (hit.copy < 0 || leg == 2) break;
            int at = COPIES + hit.copy * COPY;
            if ((int(rows[at+9].w) & GLASSY) == 0) break;
            vec3 face;
            bool inside;
            Surface glass = hit_surface(hit, way, 0.0, face, inside);
            float index = abs(rows[at+9].y);
            vec3 bent = refract(way, glass.normal, inside ? index : 1.0 / index);
            if (dot(bent,bent) < 0.5) break;
            flux *= mix(vec3(1.0), glass.paint, glass.alpha) * (1.0 - reflection(index, -dot(way, glass.normal))) * exp(-medium(start, way, hit.distance).y);
            start += way * hit.distance - face * 0.0003;
            left -= hit.distance;
            way = bent;
        }
    }
    return sum * (4.0 * (1.0 - cone.w) / (float(samples) * radius * radius));
}

// Where a place of a thing was in the last picture.
vec3 place_before(int at, Hit hit, vec3 point) {
    vec4 place = vec4(to_mesh(at, vec4(point, 1.0)), 1.0);
    if ((int(rows[at+9].w) & BENT) != 0) {
        int old = corners_of(at, hit.triangle) + int(rows[at+5].z);
        place.xyz = blend(rows[old].xyz, rows[old+1].xyz, rows[old+2].xyz, hit.bary);
    }
    return vec3(dot(rows[at+6], place), dot(rows[at+7], place), dot(rows[at+8], place));
}

// How fast the normal of a mirror turns with each metre: above zero for a ball seen from outside.
float bend_of(int at, int triangle, vec3 normal) {
    int corners = corners_of(at, triangle), normals = corners + 3 * int(rows[at+5].y);
    vec3 sides = vec3(0.0), n = vec3(0.0);
    float turns = 0.0, ways = 0.0;
    for (int i = 0; i < 3; ++i) {
        int j = (i + 1) % 3;
        vec3 one = unfolded(rows[normals+i].xy);
        vec3 side = rows[corners+j].xyz - rows[corners+i].xyz;
        turns += dot(unfolded(rows[normals+j].xy) - one, side);
        ways += dot(side, side);
        n += one;
    }
    return turns / max(ways, 1e-12) * length(rows[at].xyz) * (dot(normal_to_world(at, n), normal) < 0.0 ? -1.0 : 1.0);
}

// A smooth mirror that the eye sees, now and in the last picture.
struct Mirror { float bend; vec3 way, normal, old_place, old_normal; };

// Where the last picture had what a mirror shows now. A bent mirror brings its picture nearer and makes it smaller, more so along the way of the light.
vec3 image_before(Mirror mirror, float far, vec3 old_seen) {
    float slope = max(-dot(mirror.way, mirror.normal), 0.05), near = 1.0 / far;
    float across = near / max(near + 2.0 * mirror.bend * slope, 0.02 * near);
    float along = near / max(near + 2.0 * mirror.bend / slope, 0.02 * near);
    vec3 side = cross(mirror.way, mirror.normal);
    side = dot(side, side) < 1e-8 ? normalize(cross(mirror.way, abs(mirror.way.y) < 0.9 ? vec3(0,1,0) : vec3(1,0,0))) : normalize(side);
    vec3 up = cross(side, mirror.way);
    vec3 out_ = reflect(old_seen - mirror.old_place, mirror.old_normal);
    return mirror.old_place + mirror.way * dot(out_, mirror.way) * 0.5 * (across + along) + side * dot(out_, side) * across + up * dot(out_, up) * along;
}

Mirror a_mirror(int at, Hit hit, vec3 way, vec3 normal, vec3 old_place) {
    vec3 own = to_mesh(at, vec4(normal, 0.0));
    return Mirror(bend_of(at, hit.triangle, normal), way, normal, old_place, normalize(vec3(dot(rows[at+6].xyz, own), dot(rows[at+7].xyz, own), dot(rows[at+8].xyz, own))));
}

// A surface that turns the light from the eye, as it was in the last picture: how its normal changes on each way along it, and how much it bends the light, 0 for a mirror.
struct Turn { vec3 place, normal, one, other, along_one, along_other; float index; };
const int TURNS = 6;
Turn turns[TURNS];
int turned = 0;

// False when the list is full, and for what has no such normals: joined solids, moving bones and bumps from a picture.
bool add_turn(int at, Hit hit, vec3 point, Surface here, float index) {
    if (turned == TURNS || hit.triangle < 0 || (int(rows[at+9].w) & BENT) != 0 || dot(here.normal, here.flat_normal) < 0.9999) return false;
    int corners = corners_of(at, hit.triangle), normals = corners + 3 * int(rows[at+5].y);
    vec3 n = unfolded(rows[normals].xy), one = unfolded(rows[normals+1].xy) - n, other = unfolded(rows[normals+2].xy) - n;
    vec3 a = rows[corners].xyz, edge = rows[corners+1].xyz - a, side = rows[corners+2].xyz - a, up = cross(edge, side);
    float area = max(dot(up, up), 1e-30);
    // The way of normals from the mesh to the last picture, also for a thing that is stretched.
    vec3 x = rows[at+6].xyz, y = rows[at+7].xyz, z = rows[at+8].xyz;
    mat3 out_ = mat3(cross(y, z), cross(z, x), cross(x, y));
    float size = 1.0 / dot(x, out_[0]);
    n = (n + one * hit.bary.x + other * hit.bary.y) * out_;
    float long_ = 1.0 / max(length(n), 1e-30);
    turns[turned] = Turn(place_before(at, hit, point), n * long_, one * out_ * long_, other * out_ * long_, cross(side, up) * out_ * (size / area), cross(up, edge) * out_ * (size / area), index);
    ++turned;
    return true;
}

vec3 turn_of_normal(Turn turn, vec3 off) { return turn.one * dot(turn.along_one, off) + turn.other * dot(turn.along_other, off); }

// Follows a ray of the last picture over all turns. Gives where it met the first one, and how far from `seen` it ended across `side` and `up`.
bool follow_turns(vec3 eye, vec3 way, vec3 seen, vec3 side, vec3 up, out vec3 first, out vec2 miss) {
    vec3 place = eye;
    first = eye;
    miss = vec2(0.0);
    for (int i = 0; i < turned; ++i) {
        Turn turn = turns[i];
        float slope = dot(way, turn.normal);
        if (abs(slope) < 0.001) return false;
        float flat_ = dot(turn.place - place, turn.normal), far = flat_ / slope;
        for (int j = 0; j < 2; ++j) {
            vec3 off = place + way * far - turn.place;
            far = (flat_ - 0.5 * dot(off, turn_of_normal(turn, off))) / slope;
        }
        if (far <= 0.0) return false;
        place += way * far;
        vec3 normal = normalize(turn.normal + turn_of_normal(turn, place - turn.place));
        if (dot(normal, way) > 0.0) normal = -normal;
        way = turn.index == 0.0 ? reflect(way, normal) : refract(way, normal, turn.index);
        if (dot(way, way) < 0.5) return false;
        if (i == 0) first = place;
    }
    vec3 ahead = cross(side, up);
    float slope = dot(way, ahead);
    if (abs(slope) < 0.01) return false;
    vec3 off = place - seen;
    off -= way * (dot(off, ahead) / slope);
    miss = vec2(dot(off, side), dot(off, up));
    return true;
}

// Where glass that bends the light had a thing in the last picture: the place on its first surface through which the eye saw it then.
// `way` is that of the light at the end, `width` that of a pixel on the glass, and `fine` that of one so far away without glass. The steps of Newton begin where the glass itself was. False when they do not find it.
bool glass_before(vec3 way, vec3 old_seen, float width, float fine, out vec3 first) {
    vec4 x = vec4(screen_before[0].x, screen_before[1].x, screen_before[2].x, screen_before[3].x);
    vec4 y = vec4(screen_before[0].y, screen_before[1].y, screen_before[2].y, screen_before[3].y);
    vec4 w = vec4(screen_before[0].w, screen_before[1].w, screen_before[2].w, screen_before[3].w);
    first = vec3(0.0);
    float size = dot(w.xyz, cross(x.xyz, y.xyz));
    if (size == 0.0) return false;
    vec3 eye = -(w.w * cross(x.xyz, y.xyz) + x.w * cross(y.xyz, w.xyz) + y.w * cross(w.xyz, x.xyz)) / size;
    vec3 middle = turns[0].place - eye;
    vec3 right = normalize(cross(middle, abs(middle.y) < 0.9 * length(middle) ? vec3(0,1,0) : vec3(1,0,0))), top = normalize(cross(right, middle));
    vec3 side = normalize(cross(way, abs(way.y) < 0.9 ? vec3(0,1,0) : vec3(1,0,0))), up = cross(side, way);
    vec2 at = vec2(0.0), miss, one, other;
    vec3 unused;
    for (int i = 0; i < 3; ++i) {
        vec3 to = middle + right * at.x + top * at.y;
        if (!follow_turns(eye, normalize(to), old_seen, side, up, first, miss)) return false;
        if (!follow_turns(eye, normalize(to + right * width), old_seen, side, up, unused, one)) return false;
        if (!follow_turns(eye, normalize(to + top * width), old_seen, side, up, unused, other)) return false;
        one -= miss;
        other -= miss;
        // The shortest step that brings the ray there. Near its focus glass shows one small place in all its pixels, which slides over the thing behind it. There the light beside the place has to do, and the step stays short.
        float a = one.x * one.x + other.x * other.x + 0.001 * fine * fine, b = one.x * one.y + other.x * other.y, c = one.y * one.y + other.y * other.y + 0.001 * fine * fine;
        vec2 left = vec2(b * miss.y - c * miss.x, b * miss.x - a * miss.y) / (a * c - b * b);
        vec2 go = vec2(dot(one, left), dot(other, left));
        if (i == 2) {
            // At the rim, where a pixel is more than a tenth of a radian wide behind the glass, nothing stays long enough to follow it.
            vec3 last = old_seen - turns[turned - 1].place;
            if (max(dot(one, one), dot(other, other)) > 0.01 * dot(last, last)) return false;
            return dot(go, go) < 0.25 || (dot(miss, miss) < 9.0 * fine * fine && max(dot(one, one), dot(other, other)) < fine * fine);
        }
        at += go * width;
    }
    return false;
}

// The light of all glints that this pixel shows.
vec3 sharp = vec3(0.0);

// Takes what a smooth mirror shows in the place of the mirror, for the filter. It looks without the blur of the mirror, so that a pixel at an edge does not change what it shows.
// It goes on through clear things, also those that bend the light, and over up to three mirrors.
// `energy`: how much of the light of the first thing comes to the eye. The glints on a second and a third mirror count here too.
void look_beyond(vec3 way, Hit hit, vec3 point, vec3 face, bool inside, Surface here, float spread, float width, vec3 energy) {
    Mirror mirrors[3];
    float fars[3];
    int count = 0;
    // The last mirror, or the first clear thing, and the straight line from there.
    vec3 from = point, old_from = place_before(COPIES + COPY * hit.copy, hit, point), along = way;
    vec3 normal = vec3(0.0, 0.0, 1.0), colour = vec3(1.0), old_seen = vec3(0.0);
    float far = 1e4, name = 1000000.0, kinds = 0.0, steady = 1.0, pixel_width = width;
    // `known`: all turns are in the list, so a bent way can be followed.
    bool bent = false, known = true, only_mirrors = true;
    turned = 0;
    for (int i = 0; i < 9; ++i) {
        int at = COPIES + COPY * hit.copy, kind = int(rows[at+9].w);
        float rough = clamp(here.rough * here.rough, 0.001, 1.0), bias = max(0.0003, 0.000002 * length(point));
        vec3 origin = point - face * bias;
        bool thin = (kind & THIN) != 0 || rows[at+11].w > 0.0;
        only_mirrors = only_mirrors && !thin && (kind & GLASSY) == 0 && here.metal > 0.5 && rough < 0.006;
        if (only_mirrors && i < 3) {
            Coat coat = coat_of(at, here.paint * (1.0 - here.metal), base_of(here), max(rough, 0.01 + spread), face, bias);
            if (i > 0) sharp += energy * glints_at(point + face * bias, here.normal, -way, coat);
            energy *= engine_shine_of(coat.base, sqrt(rough), max(-dot(here.normal, way), 0.0001));
            spread += rough;
        }
        if (thin && (here.alpha < 0.01 || (inside && (kind & BOTH) == 0))) {}
        else if (thin && here.alpha < 0.4) kinds = fract(kinds + rows[at+9].z * 0.61803399);
        else if (thin && here.alpha < 0.99) return;
        else if ((kind & GLASSY) != 0 && here.alpha < 1.0) {
            float index = abs(rows[at+9].y);
            index = inside ? index : 1.0 / index;
            vec3 through = refract(way, here.normal, index);
            // It follows the brighter one of the two ways.
            bool back = dot(through, through) < 0.5 || reflection(abs(rows[at+9].y), -dot(way, here.normal)) > 0.5;
            known = known && add_turn(at, hit, point, here, back ? 0.0 : index);
            if (back) {
                way = reflect(way, here.normal);
                origin = point + face * bias;
                bent = true;
            } else {
                way = through;
                colour *= mix(vec3(1.0), here.paint, here.alpha);
            }
            kinds = fract(kinds + rows[at+9].z * 0.61803399);
        } else if (here.metal > 0.5 && rough < 0.06) {
            if (rough >= 0.006) return;
            bent = bent || dot(way, along) < 0.9995;
            if (count == 3 && !bent) return;
            known = known && add_turn(at, hit, point, here, 0.0);
            if (!bent) {
                old_from = place_before(at, hit, point) + from + along * dot(point - from, along) - point;
                if (count > 0) fars[count - 1] = dot(point - from, along);
                mirrors[count] = a_mirror(at, hit, along, here.normal, old_from);
                ++count;
            }
            if (i > 0) colour *= engine_shine_of(base_of(here), sqrt(rough), max(-dot(here.normal, way), 0.0001));
            kinds = fract(kinds + rows[at+9].z * 0.61803399);
            way = reflect(way, here.normal);
            from = point;
            along = way;
            origin = point + face * bias;
        } else {
            if (i == 0) return;
            bent = bent || dot(way, along) < 0.9995;
            vec3 matt = here.paint * (1.0 - here.metal), shine = engine_shine_of(base_of(here), sqrt(rough), max(-dot(here.normal, way), 0.0001));
            float bright = dot(shine, vec3(0.2126, 0.7152, 0.0722));
            steady = mix(0.1, 1.0, max(smoothstep(0.1, 0.35, rough), 1.0 - 10.0 * bright / max(bright + dot(matt, vec3(0.2126, 0.7152, 0.0722)), 0.0001)));
            colour *= max(((kind & UNLIT) != 0 ? here.paint : matt + shine) + here.glow, vec3(0.01));
            normal = here.normal;
            far = dot(point - from, along);
            name = rows[at+9].z;
            // A pane of glass shows a thing a little beside its place.
            old_seen = place_before(at, hit, point);
            if (!bent) old_seen += from + along * far - point;
            break;
        }
        if (i == 8) return;
        hit = cast_ray(origin, way, 1e20, SEEN);
        if (hit.copy < 0) {
            bent = bent || dot(way, along) < 0.9995;
            old_seen = bent ? point + way * far : old_from + along * far;
            width += spread * far;
            break;
        }
        if (only_mirrors) energy *= exp(-medium(origin, way, hit.distance).y);
        point = origin + way * hit.distance;
        width += spread * hit.distance;
        here = hit_surface(hit, way, width, face, inside);
        wetted(COPIES + COPY * hit.copy, point, distance(point, screen_world[3].xyz), here);
    }
    if (bent) {
        vec3 first;
        if (!known || !glass_before(way, old_seen, pixel_width, width, first)) return;
        old_seen = first;
    } else for (int i = count - 1; i >= 0; --i) {
        old_seen = image_before(mirrors[i], far, old_seen);
        if (i > 0) far = fars[i - 1] + distance(old_seen, mirrors[i].old_place);
    }
    vec4 before = screen_before * vec4(old_seen, 1.0);
    if (before.w <= 0.0) return;
    guide.xyz = vec3(folded(normal), -1.0 - floor(kinds * 16.0) / 16.0 - name);
    // The lamps shine on the mirror itself too, and lie at another depth than what it shows, so no old picture counts without a look at those round it.
    drift = vec4(gl_FragCoord.xy - (before.xy / before.w * 0.5 + 0.5) * screen_size.xy, 0.0, min(steady, 0.25));
    surface.rgb *= colour;
}

// Metal that is rougher than this (the square of `roughness`) shows nothing that is worth a ray to follow it.
const float BLURRED = 0.25;

// A rougher metal shows things without sharp edges, so it keeps its own name, and only its light follows the thing in the middle of what it shows.
void follow_shine(int at, Hit hit, vec3 way, vec3 normal, vec3 point, vec3 face) {
    vec3 along = reflect(way, normal), start = point + face * max(0.0003, 0.000002 * length(point)), old_place = place_before(at, hit, point);
    float far = 0.0;
    Hit seen = Hit(-1, 0, 0.0, vec2(0.0));
    for (int i = 0; i < 4; ++i) {
        seen = cast_ray(start, along, 1e20, SEEN);
        if (seen.copy < 0 || cover(seen) >= 0.01) break;
        far += seen.distance + 0.0003;
        start += along * (seen.distance + 0.0003);
    }
    vec3 old_seen = old_place + along * 1e4;
    if (seen.copy >= 0) {
        far += seen.distance;
        old_seen = place_before(COPIES + COPY * seen.copy, seen, start + along * seen.distance);
    } else far = 1e4;
    vec4 before = screen_before * vec4(image_before(a_mirror(at, hit, way, normal, old_place), far, old_seen), 1.0);
    if (before.w <= 0.0) return;
    drift = vec4(gl_FragCoord.xy - (before.xy / before.w * 0.5 + 0.5) * screen_size.xy, 0.0, max(drift.w, 0.25));
}

// On rougher metal and glass (the square of `roughness`) a lamp is no glint.
const float SMOOTH_COAT = 0.07;

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    float frames = rows[0].w;
    seed = (uint(pixel.x) + 1u) * 73856093u ^ (uint(pixel.y) + 1u) * 19349663u ^ (uint(frames) + 1u) * 83492791u;
    vec2 uv = gl_FragCoord.xy / screen_size.xy;
    vec3 near = screen_place(uv, 1.0);
    bool perspective = screen_occlusion.z < 0.5;
    vec3 view_ray = perspective ? normalize(near) : vec3(0.0, 0.0, -1.0);
    vec3 way = mat3(screen_world) * view_ray;
    vec3 origin = (screen_world * vec4(near, 1.0)).xyz;
    float limit = (rows[7].y - rows[7].x) / -view_ray.z;
    // The width of the ray, and how much wider it gets with each metre.
    vec3 beside = screen_place(uv + vec2(0.0, 1.0 / screen_size.y), 1.0);
    float width = length(beside - near), spread = perspective ? length(normalize(beside) - view_ray) : 0.0;
    vec3 energy = vec3(1.0), result = vec3(0.0);
    bool background = true, met = false;
    float narrow = spread;
    // How much of the light behind the fog before the first thing comes through.
    float clearness = 1.0;
    int focused = int(rows[10 + 3 * int(rows[0].z)].w);
    int holes = 0;
    // The first choice between two ways: even over the neighbours and over the pictures, so it needs few of them.
    float choice = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))) + mod(frames, 1024.0) * 0.61803399);
    bool only_mirrors = true;
    guide = vec4(0.0);
    drift = vec4(0.0);
    surface = vec4(1.0);
    for (int bounce = 0; bounce < 6; ++bounce) {
        Hit hit = cast_ray(origin, way, limit, SEEN);
        vec2 span = medium(origin, way, hit.distance);
        if (span.y > 0.0) {
            vec4 fog = rows[8 + 3 * int(rows[0].z)];
            float through = exp(-span.y);
            float depth = -log(1.0 - random_value() * (1.0 - through));
            vec3 sample_at = origin + way * (span.x + depth / fog.w);
            result += energy * (1.0 - through) * direct_light(sample_at, way, -way, a_coat(fog.rgb, vec3(0.0), -1.0));
            if (focused > 0 && bounce == 0) result += energy * (1.0 - through) * fog.rgb * caustic(focused, sample_at, way, true) / 12.5663706;
            energy *= through;
            if (!met) clearness *= through;
        }
        if (hit.copy < 0) {
#ifdef AIR
            // The clouds before the eye have a picture of their own, unless the eye has no perspective.
            bool apart = !met && rows[AIR_ROWS].w > 0.5;
            float free = apart || rows[4].w < 2.5 ? 1.0 : 1.0 - sky_of_air(way).a;
            if (spread < narrow * 4.0 + 0.001) result += energy * free * heavenly(way, narrow);
            if (!met) result += energy * free * disc(way);
            if (apart) { result += energy * engine_air_sky(way); break; }
#endif
            if (background || rows[4].w > 0.0) result += energy * sky(way, spread < 0.05, background);
#ifndef AIR
            if (!met) result += energy * disc(way);
#endif
            break;
        }
        limit = 1e20;
        int at = COPIES + COPY * hit.copy;
        vec3 point = origin + hit.distance * way;
        vec3 face;
        bool inside;
        width += spread * hit.distance;
        Surface here = hit_surface(hit, way, width, face, inside);
        float water = wetted(at, point, distance(point, screen_world[3].xyz), here);
        vec3 normal = here.normal;
        int kind = int(rows[at+9].w);
        bool thin = (kind & THIN) != 0 || rows[at+11].w > 0.0;
        float bias = max(0.0003, 0.000002 * length(point));
        if (thin && (here.alpha < 0.01 || (inside && (kind & BOTH) == 0))) {
            origin = point - face * bias;
            if (++holes < 32) --bounce;
            continue;
        }
        float rough = clamp(here.rough * here.rough, 0.001, 1.0);
        float to_eye = max(-dot(normal, way), 0.0001);
        // After a rough surface a small shine would be met by few rays, so it gets wider.
        Coat coat = coat_of(at, here.paint * (1.0 - here.metal), base_of(here), clamp(max(rough, 0.01 + spread), 0.0, 1.0), face, bias);
        vec3 shine = engine_shine_of(coat.base, sqrt(rough), to_eye);
        // How often a ray follows the shine and not the matt part.
        float bright = dot(shine, vec3(0.2126, 0.7152, 0.0722)), matt = dot(coat.matt, vec3(0.2126, 0.7152, 0.0722));
        float part = bright / max(bright + matt, 0.0001);
        bool clear = (thin && here.alpha < 0.99) || (kind & GLASSY) != 0, glass = (kind & GLASSY) != 0 && here.alpha < 1.0;
        if (!met) {
            met = true;
#ifdef AIR
            // The light of this air comes after the filter, see `resolve_rays.glsl`: here it would stand between the light and the colour of the surface.
            vec3 air_light, air_through;
            engine_air_before(way, length(point - (screen_world * vec4(near, 1.0)).xyz), air_light, air_through);
            energy *= air_through;
#endif
            float far = perspective ? rows[7].x - dot(point - (screen_world * vec4(near, 1.0)).xyz, way) * view_ray.z : dot(point - (screen_world * vec4(near, 1.0)).xyz, way);
            // What blurs over some pixels may be smoothed over some pixels, so such metal is no mirror for the filter.
            guide = vec4(folded(normal), rows[at+9].z, clear || (here.metal > 0.5 && rough < max(0.006, 3.0 * narrow)) ? -far : far);
            vec3 old_place = place_before(at, hit, point);
            vec4 before = screen_before * vec4(old_place, 1.0);
            if (before.w > 0.0) drift = vec4(gl_FragCoord.xy - (before.xy / before.w * 0.5 + 0.5) * screen_size.xy, perspective ? before.w : far, mix(0.1, 1.0, max(smoothstep(0.1, 0.35, rough), 1.0 - 10.0 * part)));
            // The rings in a puddle turn its shine in each picture.
            if (water > 0.0 && rows[RAIN].y > 0.0) drift.w = min(drift.w, 0.1);
            if (!clear) surface.rgb = max(((kind & UNLIT) != 0 ? here.paint : coat.matt + shine) + here.glow, vec3(0.01));
            surface.a = clearness;
            if (clear || (!thin && here.metal > 0.5 && rough < 0.006)) look_beyond(way, hit, point, face, inside, here, spread, width, energy);
            else if (!thin && here.metal > 0.5 && rough < BLURRED && rows[7].w <= 0.0 && !(water > 0.0 && rows[RAIN].y > 0.0)) follow_shine(at, hit, way, normal, point, face);
        }
#ifdef AIR
        else if (background) {
            vec3 air_light, air_through;
            engine_air_before(way, hit.distance, air_light, air_through);
            result += energy * air_light;
            energy *= air_through;
        }
#endif
        only_mirrors = only_mirrors && !thin && !clear && here.metal > 0.5 && rough < 0.006;
        // `look_beyond` has the glints on a second and a third mirror.
        bool beyond = only_mirrors && bounce > 0 && bounce < 3;
        bool smooth_ = bounce == 0 && coat.rough < SMOOTH_COAT && (clear || here.metal > 0.5);
        if (smooth_ && !inside) {
            Coat top = coat;
            if (glass) { top.matt = vec3(0.0); top.base = vec3(reflection(abs(rows[at+9].y), 1.0)); }
            // Chance says whether a ray goes through a thin thing, but a glint on it is there in each picture.
            sharp += energy * (thin && clear ? here.alpha : 1.0) * glints_at(point + face * bias, normal, -way, top);
        }
        if (thin) {
            bool through = choice >= here.alpha;
            choice = random_value();
            if (through) { origin = point - face * bias; continue; }
        }
        // The light of a panel or a tube comes from its lamp, so only the eye and a sharp mirror see its glass.
        bool counted = (kind & LAMP) != 0 && !(background && spread < narrow + 0.02);
        if ((kind & UNLIT) != 0) { if (!counted) result += energy * (here.paint + here.glow); break; }
        if (!counted) result += energy * here.glow;
        origin = point + face * bias;
        vec3 eye = -way;
        float index = abs(rows[at+9].y);
        if (glass) { coat.matt = vec3(0.0); coat.base = vec3(reflection(index, 1.0)); }
        if (focused > 0 && !glass && matt > 0.0) {
            result += energy * coat.matt * (1.0 - coat.base) * caustic(focused, point, normal, false);
            focused = 0;
        }
        if (!glass || !inside) {
            result += energy * (rows[3].rgb * coat.matt * here.open + direct_light(origin, normal, eye, coat, beyond || (smooth_ && !inside)));
        }
        if (glass) {
            vec3 transmitted = refract(way, normal, inside ? index : 1.0 / index);
            float fresnel = reflection(index, -dot(way, normal));
            if (dot(transmitted, transmitted) < 0.5 || choice < fresnel) {
                way = reflect(way, normal);
            } else {
                way = transmitted;
                origin = point - face * bias;
                energy *= mix(vec3(1.0), here.paint, here.alpha);
            }
            choice = random_value();
        } else {
            if (matt > 0.0001) part = clamp(part, 0.1, 0.9); else part = 1.0;
            bool follow = choice < part;
            choice = random_value();
            if (follow) {
                // The smoothest mirror is exact, so no ray strays past the edge of what it shows.
                way = rough > 0.001 ? mirrored(normal, eye, rough) : reflect(way, normal);
                float to_light = dot(normal, way);
                if (to_light <= 0.0) break;
                energy *= shine_from(coat.base, dot(eye, normalize(eye + way))) * freed(to_light, to_eye, rough) / part;
                spread += rough;
            } else {
                background = false;
                spread = max(spread, 0.5);
                way = hemisphere(normal);
                energy *= coat.matt * (1.0 - shine) / (1.0 - part);
                if (coat.through.a <= 0.0 && coat.through.rgb != vec3(0.0)) {
                    float share = clamp(dot(coat.through.rgb, vec3(0.2126, 0.7152, 0.0722)), 0.05, 0.9);
                    bool crosses = random_value() < share;
                    energy *= crosses ? coat.through.rgb / share : (1.0 - coat.through.rgb) / (1.0 - share);
                    if (crosses) {
                        way = hemisphere(-normal);
                        face = -face;
                        origin = point + face * bias;
                    }
                }
            }
            if (max(energy.r, max(energy.g, energy.b)) < 0.0001) break;
            way -= 2.0 * min(dot(way, face), 0.0) * face;
        }
        if (bounce >= 2) {
            float survive = clamp(max(energy.r, max(energy.g, energy.b)), 0.15, 0.95);
            if (random_value() > survive) break;
            energy /= survive;
        }
    }
    light = vec4(min(result / surface.rgb, vec3(65000.0)), 0.0);
    float all_ = sharp.r + sharp.g + sharp.b;
    if (all_ <= 0.0) return;
    // The shares of red and green as the bits of a number of 16 bits, which the card keeps as they are.
    ivec2 share = ivec2(sharp.rg / all_ * 174.0 + 0.5);
    light.a = min(all_, 65000.0);
    drift.z = -unpackHalf2x16(uint(1024 + share.r * 175 + share.g)).x;
}
#endif
#endif
