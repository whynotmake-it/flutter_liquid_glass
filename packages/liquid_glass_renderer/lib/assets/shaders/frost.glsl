#include "shader_constants.glsl"

// Which way the fragment at [fragment] mirrors its taps along each axis.
vec2 frostMirror(vec2 fragment) {
    return step(0.5, fract(fragment * 0.5)) * 2.0 - 1.0;
}

#define FROST_TAP(x, y) \
    frost += texture(copy, clamp(uv + vec2(x, y) * reach, lo, hi));

// [invSize] carries [frostMirror]'s sign per axis. Each pixel of a 2 x 2 cell
// reads the taps mirrored its own way, four times as many positions over the
// cell, so a hard edge shows as a faint dither in place of faint copies.
vec4 frostEight(
    sampler2D copy,
    highp vec2 uv,
    float sigma,
    highp vec2 invSize,
    highp vec2 lo,
    highp vec2 hi
) {
    highp vec2 reach = sigma * invSize;
    vec4 frost = vec4(0.0);
    FROST_EIGHT_TAPS(FROST_TAP)
    return frost * 0.125;
}

vec4 frostSixteen(
    sampler2D copy,
    highp vec2 uv,
    float sigma,
    highp vec2 invSize,
    highp vec2 lo,
    highp vec2 hi
) {
    highp vec2 reach = sigma * invSize;
    vec4 frost = vec4(0.0);
    FROST_SIXTEEN_TAPS(FROST_TAP)
    return frost * 0.0625;
}

// How much of a frost shows a share [t] of the way from where it is gone
// (0) to where it is whole (1).
float frostEase(float t) {
    return t * t * t * (t * (t * kFrostEase.z + kFrostEase.y) + kFrostEase.x);
}

// How much of a frost shows at [row], between the row where it is whole
// and the row where it is down to [kept] of itself: every way a scroll
// edge is drawn dissolves its frost by this.
float frostDissolve(
    highp float row,
    highp float whole,
    highp float gone,
    float kept
) {
    return mix(kept, 1.0, frostEase(clamp((row - gone) / (whole - gone), 0.0, 1.0)));
}

// The share of a frost's sigma that [taper]'s stops keep where its mask is
// at [mask]: linear between the stops at 0, 0.25, 0.5 and 0.75, whole at 1
// (LiquidGlassFrostTaper.at).
float frostTaper(float mask, vec4 taper) {
    float at = clamp(mask, 0.0, 1.0) * 4.0;
    vec4 along = clamp(vec4(at) - vec4(0.0, 1.0, 2.0, 3.0), 0.0, 1.0);
    return taper.x + dot(vec4(taper.yzw, 1.0) - taper, along);
}
