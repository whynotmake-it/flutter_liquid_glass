#ifndef BAND_GLSL
#define BAND_GLSL

// After copy_levels.glsl: how much of a scroll edge's frost covers what lies
// under it where its mask is at [mask] and its blur at [sigma] copy pixels.
// All of it, but for a band that fades out: that one gives way to what lies
// under it below kBandFadeMask, and where the copy alone blurs more than
// [sigma], by the share of the copy's variance the blur asks.
float bandCover(float mask, highp float sigma, float fadesOut) {
    if (fadesOut < 0.5) return 1.0;
    highp float held = levelVariance(0.0);
    return min(
        clamp(mask / kBandFadeMask, 0.0, 1.0),
        clamp(sigma * sigma / held, 0.0, 1.0)
    );
}

// The unpremultiplied [c] with a scroll edge's [fill] mixed in where its mask
// is at [mask], as iOS 27's: each channel moves toward the fill by
// [amounts].x where the fill is lighter and by .y where it is darker, then
// the fill covers .z of the result; all three fall with the mask where .w is
// 1 and hold where it is 0. The fill level weighs only what the copy holds,
// so it is divided by its own alpha.
vec3 bandFillMix(vec3 c, vec4 fill, float mask, vec4 amounts) {
    float g = mix(1.0, mask, amounts.w);
    vec3 f = fill.a > 0.0 ? fill.rgb / fill.a : c;
    vec3 toFill = f - c;
    vec3 moved = c + toFill * g * mix(
        vec3(amounts.y),
        vec3(amounts.x),
        step(0.0, toFill)
    );
    return mix(moved, f, amounts.z * g);
}

#endif
