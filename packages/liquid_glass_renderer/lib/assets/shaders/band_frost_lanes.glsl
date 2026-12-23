// Generated from lib/src/painting/shader_constants.dart by
// test/shader_constants_test.dart: do not edit.

#ifndef BAND_FROST_LANES_GLSL
#define BAND_FROST_LANES_GLSL

uniform highp vec4 uBandFrost[12];
#define uFromRed uBandFrost[0]
#define uFromGreen uBandFrost[1]
#define uFromBlue uBandFrost[2]
#define uFromAlpha uBandFrost[3]
#define uOffset uBandFrost[4]
#define uBounds uBandFrost[5]
#define uShown uBandFrost[6]
#define uTaper uBandFrost[7]
#define uRows uBandFrost[8].xyz
#define uFadesOut uBandFrost[8].w
#define uScale uBandFrost[9].x
#define uSigma uBandFrost[9].y
#define uFill vec4(uBandFrost[9].z, uBandFrost[9].w, uBandFrost[10].x, uBandFrost[10].y)
#define uFillAt vec3(uBandFrost[10].z, uBandFrost[10].w, uBandFrost[11].x)

#endif
