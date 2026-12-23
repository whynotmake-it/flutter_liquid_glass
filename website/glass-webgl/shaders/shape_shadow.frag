#version 460 core

precision highp float;

#include <flutter/runtime_effect.glsl>
#include "shader_constants.glsl"
#include "shape_geometry.glsl"

uniform highp vec2 uCenter;
uniform highp vec4 uMaskRect;
uniform vec4 uColor;
uniform float uBody;
uniform sampler2D uMask;

out vec4 fragColor;

void main() {
    highp vec2 at = FlutterFragCoord().xy;
    float body = clamp(shapeTexel(at - uCenter, 4.0).x + 0.5, 0.0, 1.0);
    float shade = texture(uMask, (at - uMaskRect.xy) / uMaskRect.zw).r;
    fragColor = vec4(uColor.rgb, 1.0) * uColor.a * shade * (1.0 - body * uBody);
}
