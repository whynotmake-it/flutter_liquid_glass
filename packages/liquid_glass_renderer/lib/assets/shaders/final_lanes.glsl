// Generated from lib/src/painting/shader_constants.dart by
// test/shader_constants_test.dart: do not edit.

#ifndef FINAL_LANES_GLSL
#define FINAL_LANES_GLSL

uniform highp vec4 uGeometry[2];
#define uGeometryOffset uGeometry[0].xy
#define uGeometrySize uGeometry[0].zw
#define uMaterialCenter uGeometry[1].xy
float uRefractionHeight = uGeometry[1].z;
float uRefractionFits = uGeometry[1].w;

uniform vec4 uFace[6];
#define uTint uFace[0]
float uRefractionAmount = uFace[1].x;
float uDispersion = uFace[1].y;
float uGlintStrength = uFace[1].z;
float uBackdropScale = uFace[1].w;
float uSaturation = uFace[2].x;
#define uContourStrength uFace[2].y
float uRimReach = uFace[2].z;
float uGlintWidth = uFace[2].w;
float uContourWidth = uFace[3].x;
float uContourDirectionality = uFace[3].y;
float uVibrancy = uFace[3].z;
float uBevelShadowStrength = uFace[3].w;
float uBevelShadowDepth = uFace[4].x;
float uBevelShadowOffset = uFace[4].y;
#define uColorModelCode uFace[4].z
#define uVisibility uFace[4].w
float uBlurFade = uFace[5].x;
float uTransmissionGamma = uFace[5].y;
float uReadDepth = uFace[5].z;
float uOutsideReach = uFace[5].w;

uniform highp vec4 uMapping[3];
#define uFilterToMatteBasis uMapping[0]
#define uBackdropBounds uMapping[1]
#define uFilterToMatteOffset uMapping[2].xy
#define uBackdropOrigin uMapping[2].zw

uniform vec4 uRecipes[COLOR_MODEL_SLOTS * 10];
#define recipeFace(slot) uRecipes[(slot) * 10].xyz
#define recipeFaceRollOff(slot) uRecipes[(slot) * 10].w
#define recipeFaceFill(slot) uRecipes[(slot) * 10 + 1]
#define recipeBleed(slot) uRecipes[(slot) * 10 + 2].xyz
#define recipeBleedOpacity(slot) uRecipes[(slot) * 10 + 2].w
#define recipeTintRamp(slot) uRecipes[(slot) * 10 + 3]
#define recipeBrighten(slot) uRecipes[(slot) * 10 + 4].xyz
#define recipeHighlightOpacity(slot) uRecipes[(slot) * 10 + 4].w
#define recipeHighlightWidth(slot) uRecipes[(slot) * 10 + 5].x
#define recipeHighlightDiffuseWidth(slot) uRecipes[(slot) * 10 + 5].y
#define recipeHighlightCurvature(slot) uRecipes[(slot) * 10 + 5].z
#define recipeTintLumaWeight(slot) uRecipes[(slot) * 10 + 5].w
#define recipeHighlightSpread(slot) uRecipes[(slot) * 10 + 6].xy
#define recipeHighlightDiffuseBias(slot) uRecipes[(slot) * 10 + 6].z
#define recipeTintFloor(slot) uRecipes[(slot) * 10 + 6].w
#define recipeSpecularBias(slot) uRecipes[(slot) * 10 + 7].x
#define recipeSpecularWidth(slot) uRecipes[(slot) * 10 + 7].y
#define recipeSpecularColorBias(slot) uRecipes[(slot) * 10 + 7].z
#define recipeSpecularSpread(slot) uRecipes[(slot) * 10 + 7].w
#define recipeRingOpacity(slot) uRecipes[(slot) * 10 + 8].x
#define recipeRingOffset(slot) uRecipes[(slot) * 10 + 8].y
#define recipeRingStroke(slot) uRecipes[(slot) * 10 + 8].z
#define recipeRingInverseRadius(slot) uRecipes[(slot) * 10 + 8].w
#define recipeSpecularInset(slot) uRecipes[(slot) * 10 + 9].x

uniform highp vec4 uEffects[3];
#define uSolidBackdrop uEffects[0]
#define uBackdropPull uEffects[1]
#define uBackdropAberration uEffects[2].xy
#define uBackdropReduced uEffects[2].z
#define uGlowCount uEffects[2].w

#if GLOW_SLOTS > 0
uniform highp vec4 uGlows[GLOW_SLOTS * 3];
#define glowSpot(slot) uGlows[(slot) * 3]
#define glowFence(slot) uGlows[(slot) * 3 + 1]
#define glowWash(slot) uGlows[(slot) * 3 + 2].x
#define glowVisibility(slot) uGlows[(slot) * 3 + 2].y
#define glowCorners(slot) uGlows[(slot) * 3 + 2].zw
#endif

#include "copy_lanes.glsl"

#if FROST_BAND
uniform highp vec4 uBand[9];
#define uBandRect uBand[0]
#define uBandSigma uBand[1].x
#define uBandFadeWhole uBand[1].y
#define uBandFadeGone uBand[1].z
#define uBandLighten uBand[1].w
#define uBandFade uBand[2]
#define uBandHairlineRows uBand[3].xy
#define uBandHairlineAlpha uBand[3].z
#define uBandPresence uBand[3].w
#define uBandSaturation uBand[4].x
#define uBandHairlineColor uBand[4].yzw
#define uBandFrostFloor uBand[5].x
#define uBandFadeFloor uBand[5].y
#define uBandTaper vec4(uBand[5].z, uBand[5].w, uBand[6].x, uBand[6].y)
#define uBandFadesOut uBand[6].z
#define uBandFill vec4(uBand[6].w, uBand[7].x, uBand[7].y, uBand[7].z)
#define uBandFillAt vec3(uBand[7].w, uBand[8].x, uBand[8].y)
#endif

#if !COMPUTED_SHAPE
uniform highp vec4 uAtlasPlace;
#define uAtlasTableOrigin uAtlasPlace.xy
#define uAtlasTextureSize uAtlasPlace.zw
#endif

#endif
