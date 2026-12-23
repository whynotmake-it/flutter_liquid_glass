#version 460 core

precision highp float;

#include <flutter/runtime_effect.glsl>
#include "shader_constants.glsl"
#include "shape_geometry.glsl"

uniform highp vec2 uCenter;
uniform highp float uScale;

out vec4 fragColor;

void main() {
    highp vec2 at = (FlutterFragCoord().xy - uCenter) * uScale;
    fragColor = vec4(clamp(shapeTexel(at, 4.0).x / uScale + 0.5, 0.0, 1.0));
}
