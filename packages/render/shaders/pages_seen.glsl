#ifdef PAGES
// The shadow of the sun in pages, see `pages.blood`. Behind `engine_half.z` stand:
// how many levels, how many pages lie side by side, the first row of pixels, the level where the search for wide shadows ends;
// the rows across, down and towards the sun; the metres of the finest pixel, how many levels coarser all are, how far shadows go;
// one part of the shadow picture for each pixel; for each level its corner, how many pages a metre has, and the metres of a pixel.
// Then for each level 32 x 32 numbers: the page and 1, or 0, and in the high half which neighbours are missing.
const int PAGE_ROWS = 20;
const float PAGE = 256.0, PAGE_RIM = 4.0, PAGE_INNER = 248.0;

uvec4 engine_page_row(int row) { return engine_crowd[engine_half.z + uint(row)]; }
vec4 engine_page_floats(int row) { return uintBitsToFloat(engine_page_row(row)); }

// Where a page lies: `from` in pixels, `corner` of its level in metres, and how much a place near an edge without a neighbour takes from a coarser one.
struct EnginePage { vec2 from; vec2 corner; float metres; float edge; int level; };

EnginePage engine_page(int level, vec2 at) {
    uvec4 head = engine_page_row(0);
    for (int k = level; k < int(head.x); k++) {
        vec4 grid = engine_page_floats(6 + k);
        vec2 place = (at - grid.xy) * grid.z;
        ivec2 one = ivec2(floor(place));
        if (one.x < 0 || one.y < 0 || one.x > 31 || one.y > 31) continue;
        int i = k * 1024 + one.y * 32 + one.x;
        uint found = engine_page_row(PAGE_ROWS + i / 4)[i % 4];
        if (found == 0u) continue;
        uint page = (found & 65535u) - 1u;
        vec2 inside = place - vec2(one);
        float edge = 0.0;
        if ((found & 65536u) != 0u) edge = max(edge, 1.0 - inside.x * 4.0);
        if ((found & 131072u) != 0u) edge = max(edge, inside.x * 4.0 - 3.0);
        if ((found & 262144u) != 0u) edge = max(edge, 1.0 - inside.y * 4.0);
        if ((found & 524288u) != 0u) edge = max(edge, inside.y * 4.0 - 3.0);
        return EnginePage(vec2(page % head.y, page / head.y) * PAGE + vec2(0.0, head.z) + PAGE_RIM - vec2(one) * PAGE_INNER, grid.xy, grid.w, clamp(edge, 0.0, 1.0), k);
    }
    return EnginePage(vec2(0.0), vec2(0.0), 1.0, 0.0, -1);
}

vec2 engine_page_at(EnginePage page, vec2 at) { return (page.from + (at - page.corner) / page.metres) * engine_page_floats(5).xy; }

vec3 engine_page_place(vec3 world) {
    vec4 one = vec4(world, 1.0);
    return vec3(dot(engine_page_floats(1), one), dot(engine_page_floats(2), one), dot(engine_page_floats(3), one));
}

// The level whose pixels are as fine as those of the picture so far away.
float engine_page_level(float away) {
    vec4 ways = engine_page_floats(4);
    float pixel = abs(away) * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
    return clamp(log2(max(pixel, 1e-6) / ways.x) + ways.y, 0.0, float(engine_page_row(0).x) - 1.0);
}

float engine_paged_in_air(vec3 world) {
    vec3 at = engine_page_place(world);
    if (at.z >= 1.0 || at.z <= 0.0) return 1.0;
    EnginePage page = engine_page(int(engine_page_level(distance(world, INV_VIEW_MATRIX[3].xyz))), at.xy);
    return page.level < 0 ? 1.0 : engine_compared(engine_shadow_map, engine_page_at(page, at.xy), at.z);
}
#endif
