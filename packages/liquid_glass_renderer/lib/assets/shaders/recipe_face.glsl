#ifndef RECIPE_FACE_GLSL
#define RECIPE_FACE_GLSL

// What the recipe model draws inside the glass, for the final shader: the
// face, the bleed, the tint, the rim highlight, the ring shadow and the dark
// specular, each a function of its lanes (final_lanes.glsl) and of where in
// the glass a pixel lies. Included where a variant shades recipes, after
// recipe_edges.glsl.

// A lane of the glass's recipe: slot 0's, or the slots' blended by the
// weights of the recipes, which sum to one.
#if COLOR_MODELS == COLOR_MODELS_RECIPE
#define RECIPE(lane) lane(0)
#else
vec3 gRecipeWeights = vec3(1.0, 0.0, 0.0);
#define RECIPE(lane) ( \
    gRecipeWeights.x * lane(0) + \
    gRecipeWeights.y * lane(1) + \
    gRecipeWeights.z * lane(2))
#endif

// Levels black..white of the luma and a gain on the chroma, on
// sRGB-encoded values.
vec3 levels(vec3 c, vec3 blackWhiteSaturation) {
    float luma = dot(c, LUMA_WEIGHTS);
    return vec3(mix(blackWhiteSaturation.x, blackWhiteSaturation.y, luma)) +
        (c - luma) * blackWhiteSaturation.z;
}

// The recipe's face over what the glass shows: the luma rolls off toward
// the brightest the face lets it get, with a lift of chroma where it does,
// then the face's levels, then its fill.
vec3 recipeFaceOf(vec3 c) {
    vec3 face = RECIPE(recipeFace);
    float luma = dot(c, LUMA_WEIGHTS);
    float kept = clamp(1.0 - luma * RECIPE(recipeFaceRollOff), 0.0, 1.0);
    vec3 shown = vec3(mix(face.x, face.y, kept * luma)) +
        (c - luma) * (kept * (1.0 + kFaceChromaLift * (1.0 - kept)) * face.z);
    vec4 fill = RECIPE(recipeFaceFill);
    return shown * (1.0 - fill.a) + fill.rgb;
}

// The recipe's bleed over [face], from the [backdrop] the face shows.
vec3 recipeBleedOf(vec3 face, vec3 backdrop, float backdropLuminance) {
    #if COLOR_MODELS == COLOR_MODELS_RECIPE
    float opacity = recipeBleedOpacity(0);
    vec4 bleed = vec4(recipeBleed(0), 1.0) * abs(opacity);
    float onBright = max(-opacity, 0.0);
    #else
    vec4 bleed = vec4(0.0);
    float onBright = 0.0;
    for (int slot = 0; slot < COLOR_MODEL_SLOTS; slot++) {
        float opacity = recipeBleedOpacity(slot);
        bleed += gRecipeWeights[slot] * vec4(recipeBleed(slot), 1.0) *
            abs(opacity);
        onBright += gRecipeWeights[slot] * max(-opacity, 0.0);
    }
    #endif
    return applyBleed(face, backdrop, backdropLuminance, bleed, onBright);
}

// The brightest a recipe lets a channel of its tint or rim highlight get.
const float kRecipeHeadroom = 1.2;

// [c] scaled so its brightest channel is at most [kRecipeHeadroom].
vec3 withinRecipeHeadroom(vec3 c) {
    float most = max(max(c.r, c.g), c.b);
    return c * (most > kRecipeHeadroom ? kRecipeHeadroom / most : 1.0);
}

// The recipe's tint over the face [c]: each channel runs between the
// tint's tones over black and over white as the face's luma (or the
// channel) does, within the recipe's headroom, over the face by the tint's
// opacity.
vec3 recipeTintOf(vec3 c, vec4 tint) {
    vec4 ramp = RECIPE(recipeTintRamp);
    vec3 low = max(vec3(RECIPE(recipeTintFloor)), ramp.x * tint.rgb + ramp.y);
    vec3 high = ramp.z * tint.rgb + ramp.w;
    vec3 by = mix(c, vec3(dot(c, LUMA_WEIGHTS)), RECIPE(recipeTintLumaWeight));
    vec3 tinted = low + (high - low) * by;
    return mix(c, withinRecipeHeadroom(tinted), tint.a);
}

// The rim highlight over the face [c] at [depth] device pixels inside the
// edge, whose outward normal is [normal]: a line and a diffuse glow lit
// from above and below that brighten the face.
vec3 recipeHighlightOf(vec3 c, float depth, vec2 normal) {
    float mask = rimHighlight(
        depth,
        normal,
        1.0,
        RECIPE(recipeHighlightWidth),
        RECIPE(recipeHighlightDiffuseWidth),
        RECIPE(recipeHighlightSpread),
        RECIPE(recipeHighlightDiffuseBias),
        RECIPE(recipeHighlightCurvature)
    ) * RECIPE(recipeHighlightOpacity);
    if (mask <= 0.0) return c;
    return mix(c, withinRecipeHeadroom(levels(c, RECIPE(recipeBrighten))), mask);
}

// How dark the ring shadow is at [depth] device pixels inside the edge of
// glass [halfSide] device pixels from its middle.
float recipeRingOf(float depth, vec2 normal, float halfSide) {
    return ringShadowAcross(
        depth,
        normal,
        halfSide,
        RECIPE(recipeRingOpacity),
        RECIPE(recipeRingOffset),
        RECIPE(recipeRingStroke),
        RECIPE(recipeRingInverseRadius)
    );
}

// How strongly the dark specular darkens at [depth] device pixels inside
// the edge, negative outside.
float recipeSpecularOf(float depth, vec2 normal) {
    return darkSpecular(
        depth - RECIPE(recipeSpecularInset),
        normal,
        1.0,
        RECIPE(recipeSpecularWidth),
        RECIPE(recipeSpecularSpread),
        RECIPE(recipeSpecularBias)
    );
}

#endif
