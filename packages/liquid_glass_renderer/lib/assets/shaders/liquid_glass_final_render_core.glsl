// Copyright 2025, Tim Lehmann for whynotmake.it

// Refraction is evaluated in global filter coordinates: the affine mapping and
// everything that holds a position stay highp, as mediump turns the coordinate
// subtraction into visible shimmer on large layers. The rest is mediump, which
// fits the shader in the 32 registers a Mali GPU runs at full occupancy.
precision mediump float;

#include <flutter/runtime_effect.glsl>
#include "shader_constants.glsl"
#include "contour.glsl"
#include "rim_light.glsl"
#include "render.glsl"
#if FROST_BAND
#include "frost.glsl"
#endif

uniform highp vec2 uSize;

// The floats Dart writes, four to a vec4: impellerc gives every uniform
// declaration its own Metal buffer, bound per draw, where Vulkan binds one
// struct.
#include "final_lanes.glsl"
#include "copy_levels.glsl"
#if FROST_BAND
#include "band.glsl"
#endif
#define uRefractionFitsShape (uRefractionFits > 0.5)

// The scroll edge's fade over what the glass reads, premultiplied: none
// without a band, and none apart where the glass draws all of the band under
// itself.
#if FROST_BAND && !BAND_UNDER
#define backdropFade uBandFade
#else
const vec4 backdropFade = vec4(0.0);
#endif

#if COMPUTED_SHAPE
#include "shape_geometry.glsl"
#endif
#if GLOW_SLOTS > 0
#include "glass_glow.glsl"
#endif

// The fitted/default CA range is below the pixel response of the backdrop
// sampler: the pinned three-scene scan found no score or decoded-image gain
// through |CA| = .01. Bound the fast path by the maximum displacement,
// rather than by CA alone, so a large-refraction surface does not silently lose
// visible dispersion. The threshold is a conservative quarter-pixel total
// red-to-blue spread (an eighth pixel on either side of green).
const float kDispersionSubpixelThreshold = 0.25;

uniform sampler2D uBackgroundTexture;
#if !COMPUTED_SHAPE
uniform sampler2D uAtlas;
uniform sampler2D uAtlasTable;
#endif
#if KIND != KIND_SINGLE
uniform sampler2D uLookTint;
#endif
#if KIND == KIND_MATERIAL
uniform sampler2D uLookResponse;
uniform sampler2D uLookWeights;
#endif

layout(location = 0) out vec4 fragColor;

// How many fragments of the draw a texel of the copy it reads spans along
// each side (CopyTexels): one for a copy at the screen's pixels or an image
// the draw stretches, more for a copy in the corner of a layer.
highp float fragmentsPerTexel() {
    return max(uBackdropReduced, 1.0);
}

bool readsOwnTexel() {
    return uBackdropReduced == 0.0;
}

#if FROST_BAND
// How far the band's mask has eased in at the fragment row [row].
float bandEased(highp float row) {
    return frostEase(clamp(
        (row - uBandFadeGone) / (uBandFadeWhole - uBandFadeGone),
        0.0,
        1.0
    ));
}

// What the band draws over [color], what lies at [copyUV] blurred by its
// frost of [sigma] copy pixels where its mask is at [mask], eased in by
// [eased]: its fill mixed in, its saturation, brightness and presence, then
// its fade, premultiplied. Its hairline aside ([bandLined]).
vec4 bandOver(
    vec4 color,
    highp vec2 copyUV,
    float eased,
    float mask,
    highp float sigma
) {
    if (uBandFillAt.x > 0.0 && color.a > 0.0) {
        color.rgb = bandFillMix(
            color.rgb / color.a,
            levelFillAt(uBackgroundTexture, copyUV, uBandFillAt),
            mask,
            uBandFill
        ) * color.a;
    }
    vec3 rgb = color.rgb;
    float luminance = dot(rgb, LUMA_WEIGHTS);
    rgb = clamp(mix(vec3(luminance), rgb, uBandSaturation) + uBandLighten * color.a, 0.0, 1.0);
    vec4 filtered = vec4(rgb, color.a) * uBandPresence *
        bandCover(mask, sigma, uBandFadesOut);
    vec4 fade = uBandFade * mix(uBandFadeFloor, 1.0, eased);
    return fade + filtered * (1.0 - fade.a);
}

// [over] under the band's hairline where the fragment row [row] crosses it.
vec4 bandLined(highp float row, vec4 over) {
    if (row >= uBandHairlineRows.x && row < uBandHairlineRows.y) {
        vec4 line = vec4(uBandHairlineColor * uBandHairlineAlpha, uBandHairlineAlpha) * uBandPresence;
        return line + over * (1.0 - line.a);
    }
    return over;
}

vec4 bandColor(highp vec2 fragment) {
    vec2 inside = clamp(
        min(fragment + 0.5, uBandRect.zw) - max(fragment - 0.5, uBandRect.xy),
        0.0,
        1.0
    );
    float coverage = inside.x * inside.y;
    if (coverage <= 0.0) return vec4(0.0);
    highp vec2 invSize = 1.0 / uSize;
    highp float copyScale = 1.0 / fragmentsPerTexel();
    highp vec2 halfTexel = invSize * 0.5;
    highp vec2 copyUV = fragment * invSize * copyScale;
    vec4 color = texture(
        uBackgroundTexture,
        clamp(copyUV, halfTexel * copyScale, vec2(1.0) - halfTexel)
    );
    // The mask and the fade fall on one ease, with no slope at either end,
    // each down to its floor; the mask narrows the blur by the band's taper
    // and, for a soft band, its fill too.
    float eased = bandEased(fragment.y);
    float mask = mix(uBandFrostFloor, 1.0, eased);
    highp float sigma = uBandSigma * frostTaper(mask, uBandTaper) / uLevelShare;
    if (uLevelCoarsest > 0.0) {
        color = levelBlur(uBackgroundTexture, color, copyUV, sigma);
    }
    return bandLined(
        fragment.y,
        bandOver(color, copyUV, eased, mask, sigma)
    ) * coverage;
}

#if BAND_UNDER
// What glass that draws the band under itself shows of what lies at
// [copyUV], which the copy holds as [sharp]: the band drawn over it, as the
// band's filter draws over what lies under it, and where [fills] moved
// toward the glass's fill level with the band drawn over that too.
//
// NEAR: the band over the glass's fill level stands for the fill of what
// the band draws, at the row the glass reads: they part where the band's
// fill moves a channel one way and the other inside the fill's reach, and
// where its mask and fade fall across that reach.
vec4 underBand(vec4 sharp, highp vec2 copyUV, bool fills) {
    highp vec2 fragment = copyUV * uSize * fragmentsPerTexel();
    float eased = bandEased(fragment.y);
    float mask = mix(uBandFrostFloor, 1.0, eased);
    highp float sigma = uBandSigma * frostTaper(mask, uBandTaper) / uLevelShare;
    vec4 frosted = sharp;
    if (uLevelCoarsest > 0.0) {
        frosted = levelBlur(uBackgroundTexture, sharp, copyUV, sigma);
    }
    vec4 band = bandLined(
        fragment.y,
        bandOver(frosted, copyUV, eased, mask, sigma)
    );
    vec4 under = band + sharp * (1.0 - band.a);
    if (fills) {
        vec4 fill = levelFill(uBackgroundTexture, copyUV);
        vec4 filled = bandOver(fill, copyUV, eased, mask, sigma);
        under.rgb = fillMix(under.rgb, filled.rgb + fill.rgb * (1.0 - filled.a));
    }
    return under;
}
#endif

// What the band draws at [fragment] where the glass's edge leaves part of
// it: the copy faded, or all of the band where the glass draws it under
// itself.
vec4 bandRim(highp vec2 fragment) {
    highp vec2 uv = fragment / uSize / fragmentsPerTexel();
    vec4 color = texture(uBackgroundTexture, uv);
    #if BAND_UNDER
    return underBand(color, uv, false);
    #else
    vec4 fade = uBandFade;
    return fade + color * (1.0 - fade.a);
    #endif
}
// A band's color is drawn after the glass, where the glass draws none:
// drawn at each of the glass's exits, its blur from the levels is inlined
// twice, and the two take the band variant past 32 work registers on a
// Mali-G78.
#define GLASS_MAIN bool drawGlass()
#define EMPTY_EXIT return false
#define DRAWN_EXIT return true
#else
#define GLASS_MAIN void main()
#define EMPTY_EXIT fragColor = vec4(0.0); return
#define DRAWN_EXIT return
#endif

// The face under a bleed (see BleedRecipe): pulled toward levels of the
// backdrop by the fourth power of its own luminance, or of what it lacks to
// white, or of a blend of the two where recipes of both kinds merge
// (onBright is the part of bleed.w that takes the bright parts). The veil
// is the backdrop the face shows, where iOS reads a wide blur of what lies
// outside the glass.
vec3 applyBleed(
    vec3 face,
    vec3 backdrop,
    float backdropLuminance,
    vec4 bleed,
    float onBright
) {
    if (bleed.w < 1e-4) {
        return face;
    }
    vec3 matrix = bleed.xyz / bleed.w;
    float weight = clamp(dot(face, LUMA_WEIGHTS), 0.0, 1.0);
    weight = mix(1.0 - weight, weight, onBright / bleed.w);
    weight *= weight;
    return mix(
        face,
        vec3(mix(matrix.x, matrix.y, backdropLuminance)) +
            (backdrop - backdropLuminance) * matrix.z,
        weight * weight * bleed.w
    );
}

#if COLOR_MODELS != COLOR_MODELS_DIRECT
#include "recipe_edges.glsl"
#include "recipe_face.glsl"
#endif

float contourIntegral(float t) {
    return contourIntegral(t, uContourWidth);
}

// Border coverage of the pixel, split at the silhouette: x lies outside the
// material and is composited over the backdrop, y lies inside it.
vec2 contourCoverage(float signedEdgeDistance) {
    if (uContourWidth <= 0.0) {
        return vec2(0.0);
    }
    float outward = -signedEdgeDistance;
    float lower = outward - 0.5;
    float upper = outward + 0.5;
    return vec2(
        contourIntegral(max(upper, 0.0)) - contourIntegral(max(lower, 0.0)),
        contourIntegral(min(upper, 0.0)) - contourIntegral(min(lower, 0.0))
    );
}

// From the draw's uv to the uv of the texture it samples. A copy in a
// layer's corner fills only part of that texture; mirrorIntoBackdrop keeps
// every read on the copy.
highp vec2 mirrorBackgroundUV(highp vec2 uv, highp vec2 inverseTextureSize) {
    // Image-filter sampler edge behavior differs between Impeller backends.
    // Preserve every coordinate inside the input texture exactly, and mirror
    // only displaced samples that genuinely leave it. This avoids GLES decal
    // black without clamping Metal samples into stretched edge pixels.
    highp vec2 inTexture = uv / fragmentsPerTexel();
    highp vec2 mirrored =
        vec2(1.0) - abs(mod(inTexture, vec2(2.0)) - vec2(1.0));
    highp vec2 halfTexel = inverseTextureSize * 0.5;
    return clamp(mirrored, halfTexel, vec2(1.0) - halfTexel);
}

highp vec2 filterDeltaFromMatteDelta(highp vec2 matteDelta, highp vec4 basis) {
    highp float determinant = basis.x * basis.w - basis.y * basis.z;
    if (abs(determinant) < 1e-6) {
        return vec2(0.0);
    }
    return vec2(
        basis.w * matteDelta.x - basis.y * matteDelta.y,
        -basis.z * matteDelta.x + basis.x * matteDelta.y
    ) / determinant;
}

highp vec2 mirrorIntoBackdrop(highp vec2 sourceOffset, highp vec2 matteCoord) {
    highp vec2 sampleMatte = matteCoord + vec2(
        dot(uFilterToMatteBasis.xy, sourceOffset),
        dot(uFilterToMatteBasis.zw, sourceOffset)
    );
    // Keep bilinear footprints off the uncaptured side of the edge.
    float margin = 0.5;
    highp vec2 lo = uBackdropBounds.xy + margin;
    highp vec2 hi = uBackdropBounds.zw - margin;
    if (all(greaterThanEqual(sampleMatte, lo)) &&
        all(lessThanEqual(sampleMatte, hi))) {
        return sourceOffset;
    }
    highp vec2 extent = max(hi - lo, vec2(0.0));
    highp vec2 mirrored = lo + extent - abs(extent - abs(sampleMatte - lo));
    mirrored = clamp(mirrored, lo, max(hi, lo));
    return sourceOffset + filterDeltaFromMatteDelta(
        mirrored - sampleMatte,
        uFilterToMatteBasis
    );
}

// From the nearest point of the material's long center line to
// [fromCenter], a point given from the material's center, in the matte.
highp vec2 fromCenterLine(highp vec2 fromCenter) {
    highp vec2 line = uBackdropPull.z > 0.0 ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
    return fromCenter - line * clamp(
        dot(fromCenter, line),
        -abs(uBackdropPull.z),
        abs(uBackdropPull.z)
    );
}

vec3 applyGlint(
    vec3 baseColor,
    vec3 transmittedColor,
    float signedEdgeDistance,
    vec2 surfaceNormal
) {
    if (
        uGlintStrength < 0.01 &&
        uContourStrength < 0.01 &&
        uBevelShadowStrength < kLeastBevelShadowStrength
    ) {
        return baseColor;
    }

    float inwardDistance = max(signedEdgeDistance, 0.0);
    float outlineCoverage = contourCoverage(signedEdgeDistance).y /
        max(clamp(signedEdgeDistance + 0.5, 0.0, 1.0), 0.001);
    float profile = glintProfile(inwardDistance, uGlintWidth);

    if (
        outlineCoverage < 0.01 &&
        profile < 0.001 &&
        uBevelShadowStrength < kLeastBevelShadowStrength
    ) {
        return baseColor;
    }

    float glint = rimGlint(uGlintStrength, surfaceNormal, profile);
    float shadow = 0.0;
    if (uBevelShadowStrength >= kLeastBevelShadowStrength) {
        shadow = bevelShadow(
            inwardDistance,
            surfaceNormal,
            uBevelShadowDepth,
            uBevelShadowOffset,
            uBevelShadowStrength
        );
    }
    float edgeAbsorption = clamp(
        outlineCoverage *
            uContourStrength *
            contourDirection(surfaceNormal, uContourDirectionality),
        0.0,
        1.0
    );
    vec3 result = baseColor * (1.0 - edgeAbsorption);
    // The shadow absorbs only light that came through the glass: the wash
    // emits the same over any backdrop, so over black the face is unshaded.
    result = max(
        result - transmittedColor * (1.0 - edgeAbsorption) * shadow,
        vec3(0.0)
    );
    // The glint recolors the lit face rather than adding white: it pulls
    // luminance toward a target above SDR white and amplifies the face's own
    // chroma, so glass over color glints in that color.
    float resultLuminance = dot(result, LUMA_WEIGHTS);
    vec3 glintTarget = vec3(kGlintLuminance) +
        (result - vec3(resultLuminance)) * kGlintVibrancy;
    // Only the lower bound is clamped: amplified chroma must not produce
    // negative (out-of-gamut) channels, while the upper side keeps its
    // headroom above SDR white for extended-range surfaces.
    result = max(mix(result, glintTarget, glint), vec3(0.0));

    return result;
}


#if !COMPUTED_SHAPE
// Where the atlas holds matte pixel position [pixel], from the geometry
// buffer's corner: the table names the atlas texel of the tile's first pixel
// and how many texels a pixel spans (1, a fraction where the tile is coarse,
// 0 for a constant tile). A tile's strip carries a texel of apron on each
// side, so the filtered read never blends in another tile's texels.
highp vec2 atlasPoint(highp vec2 pixel) {
    highp vec2 tile = min(
        floor(pixel / ATLAS_TILE_SIZE),
        ceil(uGeometrySize / ATLAS_TILE_SIZE) - 1.0
    );
    highp vec3 entry = texture(
        uAtlasTable,
        (uAtlasTableOrigin + tile + 0.5) / uAtlasTextureSize
    ).xyz;
    return (entry.xy + (pixel - tile * ATLAS_TILE_SIZE) * entry.z) /
        uAtlasTextureSize;
}
#endif

// The surface direction (xy) and refraction strength (z) of a geometry
// texel, which stores the direction with its length set to the strength.
vec3 surfaceOf(vec4 geometry) {
    float strength = length(geometry.yz);
    return vec3(
        strength > 0.0001 ? geometry.yz / strength : vec2(0.0),
        strength
    );
}

// Whether a pixel [signedEdgeDistance] outside the glass draws: in the
// direct model's contour or a recipe's dark specular band.
bool drawsOutside(float signedEdgeDistance) {
    #if COLOR_MODELS != COLOR_MODELS_RECIPE
    if (contourCoverage(signedEdgeDistance).x * uContourStrength >= 0.01) {
        return true;
    }
    #endif
    #if COLOR_MODELS != COLOR_MODELS_DIRECT
    return -signedEdgeDistance < uOutsideReach + 0.5;
    #else
    return false;
    #endif
}

// The sigma, in device pixels, the glass blurs what it shows by at
// [depth] in a shape [halfSide] deep: the ramp from the deepest stop, at
// the shape's middle, through the others, linear between them.
highp float blurSigma(float depth, float halfSide) {
    vec3 deeper = vec3(halfSide, uBlurDepths.xy);
    vec3 shallower = uBlurDepths;
    vec3 along = clamp(
        (depth - shallower) / max(deeper - shallower, 1e-3),
        0.0,
        1.0
    );
    return uBlurSigmas.w + dot(uBlurSigmas.xyz - uBlurSigmas.yzw, along);
}

#if PLAIN_INTERIOR
// How deep a pixel needs no bevel and no rim light. Glass that carries
// anything else over its whole face never takes this path.
float plainInteriorDepth() {
    bool plain = abs(uBackdropScale - 1.0) <= 0.0001 &&
        uBackdropPull.x <= 0.0 &&
        max(uBlurSigmas.x, uBlurSigmas.y) <= 0.0 &&
        uTint.a < 0.001 &&
        uVisibility >= 1.0 &&
        uSolidBackdrop.a <= 0.5 &&
        backdropFade.a <= 0.0;
    return plain ? uReadDepth : 32000.0;
}
#endif

// How far the backdrop is shifted at this pixel, in px, toward the inside of
// the shape. The glass is flat in the middle with a rounded (quarter-circle)
// bevel at the edge, and the bevel gets narrower on smaller shapes
// (GlassShift's caps).
float displacementMagnitude(
    float inward,
    float halfMinor,
    float shortening
) {
    float refractionHeight = uRefractionHeight;
    float bevel;
    float amount;
    if (uRefractionFitsShape) {
        bevel = min(refractionHeight, kFittedBevel * halfMinor);
        amount = min(uRefractionAmount, kFittedShift * halfMinor);
    } else {
        bevel = min(refractionHeight, kClearBevel * halfMinor);
        amount = min(uRefractionAmount, kClearShift * halfMinor);
    }
    float bevelX = 1.0 - clamp(max(inward, 0.0) / max(bevel, 0.001), 0.0, 1.0);
    float magnitude = bevel > 0.001
        ? amount * (1.0 - sqrt(1.0 - bevelX * bevelX)) * shortening
        : 0.0;
    return clamp(magnitude, 0.0, uRefractionAmount);
}

// How far and which way the backdrop pull reads from [fromCenter], a point
// given from the material's center, in the matte: out of a capsule of the
// material, by a quarter circle as the bevel's.
highp vec2 pullOf(highp vec2 fromCenter) {
    highp vec2 fromLine = fromCenterLine(fromCenter);
    highp float reach = length(fromLine);
    if (uBackdropPull.x <= 0.0 || reach <= 0.001) {
        return vec2(0.0);
    }
    float pullX = clamp(
        1.0 - (uBackdropPull.w - reach) / uBackdropPull.y,
        0.0,
        1.0
    );
    return fromLine *
        (uBackdropPull.x * (1.0 - sqrt(1.0 - pullX * pullX)) / reach);
}

#if ABERRATION
// From [fromCenter] to what the glass shows there, in the matte, with the
// glass taken for a capsule of the material: its bevel, then the pull of
// the point the bevel reads, and nothing past the capsule's edge, where
// the backdrop shows as it is. What a read beside the fragment takes,
// which has the geometry of the fragment alone.
highp vec2 capsuleSourceOffset(highp vec2 fromCenter, float visibility) {
    highp vec2 fromLine = fromCenterLine(fromCenter);
    highp float reach = length(fromLine);
    highp float depth = uBackdropPull.w - reach;
    if (reach <= 0.001) {
        return vec2(0.0);
    }
    highp vec2 bevel = fromLine * (
        -displacementMagnitude(depth, uBackdropPull.w, 1.0) / reach
    );
    return (bevel + pullOf(fromCenter + bevel)) *
        (visibility * clamp(depth + 0.5, 0.0, 1.0));
}
#endif

// How much iOS's dark specular darkens [under], what lies under it
// (premultiplied), against a light face: `3 - 2 B` of its brightest
// channel, by its coverage, so nothing darkens over nothing. iOS darkens by
// `1 + bias K (3 - 2 B)` per channel; one alpha darkens every channel alike,
// and the brightest channel is exact over greys and lies between iOS and a
// plain `bias K` on every channel.
float specularDarkening(vec4 under) {
    return 3.0 * under.a - 2.0 * max(max(under.r, under.g), under.b);
}

#if COLOR_MODELS != COLOR_MODELS_DIRECT
// How the dark specular darkens the glass's fringe of [color], at
// [specular]: the mid tones of the glass most.
vec3 specularShade(vec3 color, float specular) {
    return 1.0 +
        RECIPE(recipeSpecularColorBias) * specular * (3.0 - 2.0 * color);
}
#endif

GLASS_MAIN {
    highp vec2 fragCoord = FlutterFragCoord().xy - uBackdropOrigin;
    highp vec2 screenUV = fragCoord / uSize;

    highp vec2 matteCoord = vec2(
        dot(uFilterToMatteBasis.xy, fragCoord),
        dot(uFilterToMatteBasis.zw, fragCoord)
    ) + uFilterToMatteOffset;
    highp vec2 geometryUV = (matteCoord - uGeometryOffset) / uGeometrySize;

    if (
        any(lessThan(geometryUV, vec2(0.0))) ||
        any(greaterThan(geometryUV, vec2(1.0)))
    ) {
        EMPTY_EXIT;
    }

    #if COMPUTED_SHAPE
    vec4 geometryTexel = shapeTexel(matteCoord - uGeometryOffset, uReadDepth);
    #else
    highp vec2 atlasUV = atlasPoint(matteCoord - uGeometryOffset);
    vec4 geometryTexel = texture(uAtlas, atlasUV);
    #endif
    #if PLAIN_INTERIOR
    if (geometryTexel.x > plainInteriorDepth()) {
        vec3 backdrop;
        #ifndef IMPELLER_TARGET_OPENGLES
        if (readsOwnTexel()) {
            backdrop = texelFetch(
                uBackgroundTexture,
                ivec2(floor(fragCoord)),
                0
            ).rgb;
        } else
        #endif
        {
            highp vec2 halfTexel = 0.5 / uSize;
            backdrop = texture(
                uBackgroundTexture,
                clamp(
                    screenUV,
                    halfTexel,
                    vec2(fragmentsPerTexel()) - halfTexel
                ) / fragmentsPerTexel()
            ).rgb;
        }
        if (uFillInverseStride > 0.0) {
            backdrop = fillMix(
                backdrop,
                levelFill(
                    uBackgroundTexture,
                    screenUV / fragmentsPerTexel()
                ).rgb
            );
        }
        vec3 plainColor = clamp(
            recipeBleedOf(
                recipeFaceOf(backdrop),
                backdrop,
                dot(backdrop, LUMA_WEIGHTS)
            ),
            0.0,
            1.0
        );
        #if GLOW_SLOTS > 0
        plainColor = glowOf(plainColor);
        #endif
        fragColor = vec4(plainColor, 1.0);
        DRAWN_EXIT;
    }
    #endif
    vec4 materialTint = uTint;
    float appearanceVisibility = clamp(uVisibility, 0.0, 1.0);
    vec4 colorModelWeights = colorModelWeightsOf(uColorModelCode);
    #if KIND != KIND_SINGLE
    {
        vec4 tint = texture(uLookTint, atlasUV);
        materialTint = vec4(
            tint.a > 0.0001 ? tint.rgb / tint.a : vec3(0.0),
            tint.a
        );
    }
    #endif
    #if KIND == KIND_MATERIAL
    {
        vec4 response = texture(uLookResponse, atlasUV);
        uSaturation = response.x;
        uTransmissionGamma = response.y;
        uVibrancy = response.z;
        appearanceVisibility = clamp(response.w, 0.0, 1.0);
        colorModelWeights = texture(uLookWeights, atlasUV);
    }
    #endif
    // Weight of the material over the refracted backdrop. Frosted glass
    // renders the material in full and its alpha fades it with the frost;
    // opaque unfrosted glass fades it here. Either way it fades linearly,
    // never twice.
    float materialVisibility = mix(appearanceVisibility, 1.0, uBlurFade);

    // Positive inside. It is a smooth value rather than a rounded byte, so
    // the antialiased edge below stays one pixel wide.
    float signedEdgeDistance = geometryTexel.x;
    // Box-filtered coverage of one physical pixel, as Core Animation
    // rasterizes the silhouette: a pixel-aligned edge stays hard, so the
    // glint's first row is not diluted by a wider feather.
    float materialAlpha = clamp(signedEdgeDistance + 0.5, 0.0, 1.0);
    if (materialAlpha < 0.01 && !drawsOutside(signedEdgeDistance)) {
        EMPTY_EXIT;
    }
    // The surface direction is only computed where something uses it: the
    // bevel, for refraction, and the rim lighting near the edge.
    vec2 surfaceNormal = vec2(0.0);
    bool hasSurfaceNormal = false;
    // The bevel's shift as the fragments of the draw read it; the geometry
    // gives it in the matte, which differs where a coarser copy holds the
    // glass or the glass is transformed.
    vec2 displacement = vec2(0.0);
    // The bevel is never wider than the refraction height, so deeper pixels
    // have no refraction and skip this. A pixel the material does not cover
    // reads what lies under it, unshifted, for the dark specular.
    if (materialAlpha > 0.0 && signedEdgeDistance < uRefractionHeight) {
        vec3 surface = surfaceOf(geometryTexel);
        float magnitude = displacementMagnitude(
            signedEdgeDistance,
            geometryTexel.w,
            surface.z
        );
        if (magnitude > 0.0) {
            surfaceNormal = surface.xy;
            hasSurfaceNormal = true;
            displacement = filterDeltaFromMatteDelta(
                surfaceNormal * (-magnitude) * appearanceVisibility,
                uFilterToMatteBasis
            );
        }
    }

    highp vec2 invUSize = 1.0 / uSize;
    highp vec2 backdropScaleOffset = vec2(0.0);
    if (materialAlpha > 0.0 && abs(uBackdropScale - 1.0) > 0.0001) {
        // backdropShrink is one lens over the whole face, uniform up to the
        // silhouette, about the material center. The bevel displacement adds
        // on top of it. It never enlarges: magnifiers re-render their content
        // instead (see the example's loupe).
        highp vec2 filterDeltaFromAnchor = filterDeltaFromMatteDelta(
            matteCoord - uMaterialCenter,
            uFilterToMatteBasis
        );
        float magnification = uBackdropScale;
        backdropScaleOffset =
            filterDeltaFromAnchor *
            (1.0 / magnification - 1.0) *
            appearanceVisibility;
    }
    if (materialAlpha > 0.0 && uBackdropPull.x > 0.0) {
        // The bevel lies over the pulled backdrop, so the pull is the one
        // of the point the bevel reads.
        backdropScaleOffset += filterDeltaFromMatteDelta(
            pullOf(
                matteCoord + vec2(
                    dot(uFilterToMatteBasis.xy, displacement),
                    dot(uFilterToMatteBasis.zw, displacement)
                ) - uMaterialCenter
            ),
            uFilterToMatteBasis
        ) * appearanceVisibility;
    }
    vec4 refractColor;
    highp vec2 copyUV = vec2(0.0);
    if (uSolidBackdrop.a > 0.5) {
        // Refracting, frosting or splitting a uniform color returns it.
        refractColor = vec4(uSolidBackdrop.rgb, 1.0);
    } else if (
        abs(uDispersion) * uRefractionAmount <=
        kDispersionSubpixelThreshold
    ) {
        // Skip two texture reads only when the maximum channel separation is
        // subpixel. The uniform predicate stays coherent across the layer and
        // the displacement bound keeps this optimization valid for either CA
        // sign.
        highp vec2 sourceOffset = backdropScaleOffset + displacement;
        highp vec2 refractedUV;
        if (
            sourceOffset.x == 0.0 &&
            sourceOffset.y == 0.0 &&
            readsOwnTexel()
        ) {
            // Undisplaced glass fetches its own texel, bypassing the sampler,
            // so it reproduces the backdrop exactly even when the sampler is
            // bilinear (whose fixed-point sub-texel weights are never exactly
            // zero at texel centres).
            refractedUV = (floor(fragCoord) + 0.5) * invUSize;
            #ifdef IMPELLER_TARGET_OPENGLES
            // The GLES runtime stages also emit GLSL ES 1.00, which has no
            // texelFetch. The texel centre is exact under nearest sampling;
            // bilinear can differ by a few LSB at hard edges.
            refractColor = texture(uBackgroundTexture, refractedUV);
            #else
            refractColor = texelFetch(
                uBackgroundTexture,
                ivec2(floor(fragCoord)),
                0
            );
            #endif
        } else {
            refractedUV = screenUV +
                mirrorIntoBackdrop(sourceOffset, matteCoord) * invUSize;
            refractColor = texture(
                uBackgroundTexture,
                mirrorBackgroundUV(refractedUV, invUSize)
            );
        }
        copyUV = mirrorBackgroundUV(refractedUV, invUSize);
        #if BLUR
        highp float sigma = blurSigma(
            signedEdgeDistance,
            geometryTexel.w
        ) / uLevelShare;
        if (sigma > 0.0 && uLevelCoarsest > 0.0) {
            refractColor = levelBlur(
                uBackgroundTexture,
                refractColor,
                copyUV,
                sigma
            );
        }
        #endif
    } else {
        float dispersionStrength = uDispersion * kDispersionSpread;
        vec2 redOffset = displacement * (1.0 + dispersionStrength);
        vec2 blueOffset = displacement * (1.0 - dispersionStrength);
        
        highp vec2 redUV = mirrorBackgroundUV(
            screenUV + mirrorIntoBackdrop(
                backdropScaleOffset + redOffset,
                matteCoord
            ) * invUSize,
            invUSize
        );
        highp vec2 greenUV = mirrorBackgroundUV(
            screenUV + mirrorIntoBackdrop(
                backdropScaleOffset + displacement,
                matteCoord
            ) * invUSize,
            invUSize
        );
        highp vec2 blueUV = mirrorBackgroundUV(
            screenUV + mirrorIntoBackdrop(
                backdropScaleOffset + blueOffset,
                matteCoord
            ) * invUSize,
            invUSize
        );
        
        float red = texture(uBackgroundTexture, redUV).r;
        vec4 greenSample = texture(uBackgroundTexture, greenUV);
        float blue = texture(uBackgroundTexture, blueUV).b;
        
        refractColor = vec4(red, greenSample.g, blue, greenSample.a);
        copyUV = greenUV;
    }
    #if BAND_UNDER
    if (uSolidBackdrop.a <= 0.5) {
        refractColor = underBand(
            refractColor,
            copyUV,
            materialAlpha > 0.0 && uFillInverseStride > 0.0
        );
    }
    #else
    if (
        materialAlpha > 0.0 &&
        uFillInverseStride > 0.0 &&
        uSolidBackdrop.a <= 0.5
    ) {
        refractColor.rgb = fillMix(
            refractColor.rgb,
            levelFill(uBackgroundTexture, copyUV).rgb
        );
    }
    #endif
    #if ABERRATION
    if (
        materialAlpha > 0.0 &&
        uBackdropAberration.x > 0.0 &&
        uSolidBackdrop.a <= 0.5
    ) {
        // Seven reads of the glass a third of the amount apart along the
        // parting's way: red takes the three ahead, blue the three behind
        // and green the five in the middle, each weighted toward its far
        // end, and the parted color lies over the glass by the depth.
        highp vec2 fromCenter = matteCoord - uMaterialCenter;
        highp vec2 fromLine = fromCenterLine(fromCenter);
        highp float reach = length(fromLine);
        float parted = clamp(
            1.0 - (uBackdropPull.w - reach) / uBackdropAberration.y,
            0.0,
            1.0
        ) * appearanceVisibility;
        if (parted > 0.0 && reach > 0.001) {
            // The way is the edge's outward normal mirrored: out of the
            // glass up left and down right, into it up right and down left,
            // and nearly along the edge at the top, bottom and sides.
            highp vec2 third = vec2(
                dot(fromLine, kPartingMirror.xy),
                dot(fromLine, kPartingMirror.yz)
            ) * (uBackdropAberration.x / (3.0 * reach));
            vec3 taps[6];
            for (int i = 0; i < 6; i++) {
                highp vec2 beside = third * float(i < 3 ? i - 3 : i - 2);
                highp vec2 source = capsuleSourceOffset(
                    fromCenter + beside,
                    appearanceVisibility
                );
                taps[i] = texture(
                    uBackgroundTexture,
                    mirrorBackgroundUV(
                        screenUV + mirrorIntoBackdrop(
                            filterDeltaFromMatteDelta(
                                beside + source,
                                uFilterToMatteBasis
                            ),
                            matteCoord
                        ) * invUSize,
                        invUSize
                    )
                ).rgb;
            }
            refractColor.rgb = mix(
                refractColor.rgb,
                vec3(
                    dot(vec3(taps[3].r, taps[4].r, taps[5].r), kPartingSide),
                    dot(
                        vec3(
                            refractColor.g,
                            taps[2].g + taps[3].g,
                            taps[1].g + taps[4].g
                        ),
                        kPartingMiddle
                    ),
                    dot(vec3(taps[2].b, taps[1].b, taps[0].b), kPartingSide)
                ),
                parted
            );
        }
    }
    #endif
    if (backdropFade.a > 0.0) {
        refractColor.rgb =
            refractColor.rgb * (1.0 - backdropFade.a) + backdropFade.rgb;
    }
    
    #if COLOR_MODELS == COLOR_MODELS_RECIPE
    float directWeight = 0.0;
    #elif COLOR_MODELS == COLOR_MODELS_DIRECT
    float directWeight = 1.0;
    #else
    float directWeight = colorModelWeights.x;
    #endif
    bool nearEdge = signedEdgeDistance < uRimReach;
    if (nearEdge && !hasSurfaceNormal) {
        surfaceNormal = surfaceOf(geometryTexel).xy;
    }
    vec3 litColor = vec3(0.0);
    float externalContourAlpha = 0.0;
    #if COLOR_MODELS != COLOR_MODELS_RECIPE
    if (directWeight > 0.0) {
        vec3 transmittedColor = pow(
            max(refractColor.rgb, vec3(0.0)),
            vec3(max(uTransmissionGamma, 0.01))
        ) * (1.0 - materialTint.a);
        vec3 baseColor = applySaturation(
            materialTint.rgb * materialTint.a + transmittedColor,
            uSaturation
        );
        if (uVibrancy > 0.0) {
            float chroma = max(max(baseColor.r, baseColor.g), baseColor.b) -
                min(min(baseColor.r, baseColor.g), baseColor.b);
            baseColor = clamp(
                baseColor + vec3(chroma * max(uVibrancy, 0.0)),
                0.0,
                1.0
            );
        }
        litColor = baseColor;
        if (nearEdge) {
            litColor = applyGlint(
                baseColor,
                transmittedColor,
                signedEdgeDistance,
                surfaceNormal
            );
            externalContourAlpha =
                contourCoverage(signedEdgeDistance).x *
                uContourStrength *
                contourDirection(surfaceNormal, uContourDirectionality) *
                appearanceVisibility *
                directWeight;
        }
    }
    #endif
    float specular = 0.0;
    #if COLOR_MODELS != COLOR_MODELS_DIRECT
    if (directWeight < 1.0) {
        #if COLOR_MODELS == COLOR_MODELS_ALL
        gRecipeWeights = colorModelWeights.yzw / (1.0 - directWeight);
        #endif
        // The glass's face and its bleed, clamped, then its ring shadow,
        // the tint and the rim highlight over it, as iOS composites them.
        vec3 face = recipeBleedOf(
            recipeFaceOf(refractColor.rgb),
            refractColor.rgb,
            dot(refractColor.rgb, LUMA_WEIGHTS)
        );
        face = clamp(face, 0.0, 1.0);
        if (nearEdge) {
            face *= 1.0 - recipeRingOf(
                signedEdgeDistance,
                surfaceNormal,
                geometryTexel.w
            );
        }
        if (materialTint.a >= 0.001) {
            face = recipeTintOf(face, materialTint);
        }
        // The ring reaches deepest; the highlight lies within its widest
        // band and the half pixel outside.
        if (nearEdge && signedEdgeDistance > -0.5 &&
            signedEdgeDistance < max(
                RECIPE(recipeHighlightWidth),
                RECIPE(recipeHighlightDiffuseWidth)
            ) + 0.5) {
            face = recipeHighlightOf(face, signedEdgeDistance, surfaceNormal);
        }
        if (nearEdge &&
            signedEdgeDistance < RECIPE(recipeSpecularInset) + 0.5) {
            specular = recipeSpecularOf(signedEdgeDistance, surfaceNormal) *
                appearanceVisibility *
                (1.0 - directWeight);
        }
        litColor = mix(face, litColor, directWeight);
    }
    #endif
    // The lit material cross-fades to the refracted backdrop, whose
    // refraction scales with visibility. Fading the output rather than each
    // parameter keeps coupled factors linear and monotonic.
    vec3 finalColor = mix(refractColor.rgb, litColor, materialVisibility);
    // The direct model's contour outside the material lies outside the
    // alpha fade, so it always scales with visibility.
    float fadeAlpha = mix(1.0, appearanceVisibility, uBlurFade);
    float visibleMaterialAlpha = materialAlpha * fadeAlpha;
    float alpha = visibleMaterialAlpha + externalContourAlpha;
    #if COLOR_MODELS != COLOR_MODELS_DIRECT
    if (specular > 0.0) {
        // Outside the material the dark specular darkens what lies there,
        // which a pixel the material does not cover reads unshifted, unfilled
        // and unparted.
        alpha += (1.0 - alpha) * specular * -RECIPE(recipeSpecularColorBias) *
            specularDarkening(refractColor);
    }
    #endif
    #if GLOW_SLOTS > 0
    // A glow lights the glass as it is drawn, its dark specular included.
    #if COLOR_MODELS != COLOR_MODELS_DIRECT
    if (specular > 0.0) {
        finalColor *= specularShade(finalColor, specular);
    }
    #endif
    vec3 premultipliedColor = glowOf(finalColor) * visibleMaterialAlpha;
    #else
    vec3 premultipliedColor = finalColor * visibleMaterialAlpha;
    #if COLOR_MODELS != COLOR_MODELS_DIRECT
    if (specular > 0.0) {
        premultipliedColor *= specularShade(finalColor, specular);
    }
    #endif
    #endif

    fragColor = vec4(premultipliedColor, alpha);
#if FROST_BAND
    if (alpha < 0.999) fragColor += bandRim(FlutterFragCoord().xy - uBackdropOrigin) * (1.0 - alpha);
#endif
    DRAWN_EXIT;
}

#if FROST_BAND
void main() {
    if (!drawGlass()) {
        fragColor = bandColor(FlutterFragCoord().xy - uBackdropOrigin);
    }
}
#endif
