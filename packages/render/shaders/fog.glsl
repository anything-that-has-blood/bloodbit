vec2 engine_fog_span(vec3 eye, vec3 way, float far) {
    vec3 extent = engine_fog_extent.xyz;
    if (any(lessThanEqual(extent, vec3(0.0)))) return vec2(0.0, far);
    vec3 delta = engine_fog_centre.xyz - eye;
    vec3 ray = mix(way, vec3(0.0000001), lessThan(abs(way), vec3(0.0000001)));
    vec3 a = (delta - extent) / ray, b = (delta + extent) / ray;
    vec3 lo = min(a, b), hi = max(a, b);
    float start = clamp(max(lo.x, max(lo.y, lo.z)), 0.0, far);
    return vec2(start, max(0.0, min(far, min(hi.x, min(hi.y, hi.z))) - start));
}
float engine_fog_amount(float height, vec3 way, float far) {
    if (engine_fog_shape.w > 0.0) return clamp(engine_fog.w, 0.0, 1.0) * pow(smoothstep(engine_fog_centre.w, max(engine_fog_shape.w, engine_fog_centre.w + 0.001), far), engine_fog_extent.w);
    float metres = far;
    float thinner = engine_fog_shape.y;
    if (thinner > 0.0) {
        float rise = way.y * thinner;
        metres = exp(-clamp((height - engine_fog_shape.x) * thinner, -20.0, 60.0)) * (abs(rise * far) < 0.001 ? far : (1.0 - exp(-clamp(rise * far, -20.0, 60.0))) / rise);
    }
    return 1.0 - exp(-engine_fog.w * metres);
}

// How much fog lies before the sky, and before all that stands in it.
float engine_fog_of_sky(vec3 way) {
    float eye = INV_VIEW_MATRIX[3].y;
    if (all(greaterThan(engine_fog_extent.xyz, vec3(0.0)))) {
        vec2 span = engine_fog_span(INV_VIEW_MATRIX[3].xyz, way, 2000.0);
        return engine_fog_amount(eye + way.y * span.x, way, span.y);
    }
    return engine_fog_amount(eye, vec3(way.x, 0.0, way.z), engine_fog_shape.w > 0.0 ? 1e6 : 2000.0) * exp(-max(way.y, 0.0) * 9.0);
}
