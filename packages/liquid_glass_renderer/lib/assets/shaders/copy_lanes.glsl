// Generated from lib/src/painting/shader_constants.dart by
// test/shader_constants_test.dart: do not edit.

#ifndef COPY_LANES_GLSL
#define COPY_LANES_GLSL

uniform highp vec4 uCopy[6];
#define uLevelTexels uCopy[0].x
#define uLevelGrid uCopy[0].yz
#define uLevelCopyAt vec2(uCopy[0].w, uCopy[1].x)
#define uLevelRow uCopy[1].y
#define uLevelBlurAt uCopy[1].z
#define uLevelWidth uCopy[1].w
#define uLevelShare uCopy[2].x
#define uLevelFinest uCopy[2].y
#define uLevelCoarsest uCopy[2].z
#define uBlurSigmas vec4(uCopy[2].w, uCopy[3].x, uCopy[3].y, uCopy[3].z)
#define uBlurDepths vec3(uCopy[3].w, uCopy[4].x, uCopy[4].y)
#define uFillInverseStride uCopy[4].z
#define uFillMix vec3(uCopy[4].w, uCopy[5].x, uCopy[5].y)
#define uFillOffset uCopy[5].zw

#endif
