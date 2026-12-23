#version 460 core

// A scroll edge's frost drawn from an unblurred copy and the levels beside
// it (copy_levels.glsl): each row's mask narrows the blur by the band's
// taper, the band's fill is mixed in, then the color matrix on
// unpremultiplied color. Drawn in the copy
// image's pixels, or as the image filter of a layer whose top-left corner
// holds the copy, so the fragment coordinate from uOrigin times uScale is
// where the copy holds the fragment.

#include <flutter/runtime_effect.glsl>
#include "shader_constants.glsl"
#include "frost.glsl"

// The copy's texture size in pixels; an image filter's engine sets it.
uniform highp vec2 uSize;

#include "band_frost_lanes.glsl"
#include "copy_lanes.glsl"
#include "copy_levels.glsl"
#include "band.glsl"

// Where the fragments uShown and uRows count start, in the fragments the
// engine counts.
uniform highp vec2 uOrigin;

uniform sampler2D uCopyTexture;

out vec4 fragColor;

void main() {
    highp vec2 fragment = FlutterFragCoord().xy - uOrigin;
    vec2 inside = clamp(
        min(fragment + 0.5, uShown.zw) - max(fragment - 0.5, uShown.xy),
        0.0,
        1.0
    );
    float coverage = inside.x * inside.y;
    if (coverage <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }
    float mask = frostDissolve(fragment.y, uRows.x, uRows.y, uRows.z);
    highp float sigma = uSigma * frostTaper(mask, uTaper);
    highp vec2 invSize = 1.0 / uSize;
    highp vec2 uv = fragment * uScale * invSize;
    // Half a pixel in from the band as well as from the copy: the copy may
    // hold a row past the band, which a read on its last row would weigh.
    highp vec2 low = max(uBounds.xy, uShown.xy * uScale + 0.5);
    highp vec2 high = min(uBounds.zw, uShown.zw * uScale - 0.5);
    vec4 color =
        texture(uCopyTexture, clamp(uv, low * invSize, high * invSize));
    if (uLevelCoarsest > 0.0) {
        color = levelBlur(uCopyTexture, color, uv, sigma);
    }
    coverage *= bandCover(mask, sigma, uFadesOut);
    vec3 rgb = color.a > 0.0 ? color.rgb / color.a : vec3(0.0);
    if (uFillAt.x > 0.0) {
        rgb = bandFillMix(rgb, levelFillAt(uCopyTexture, uv, uFillAt), mask, uFill);
    }
    vec4 filtered = clamp(
        mat4(uFromRed, uFromGreen, uFromBlue, uFromAlpha) * vec4(rgb, color.a) +
            uOffset,
        0.0,
        1.0
    );
    fragColor = vec4(filtered.rgb * filtered.a, filtered.a) * coverage;
}
