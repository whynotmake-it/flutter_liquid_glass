#version 460 core

// Cells of [uCell] fragments from the filter's top left, each the color at
// its middle.

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec4 uRect;
uniform float uCell;

uniform sampler2D uInput;

out vec4 fragColor;

void main() {
    vec2 at = FlutterFragCoord().xy - uRect.xy;
    vec2 middle = (floor(at / uCell) + 0.5) * uCell + uRect.xy;
    fragColor = texture(uInput, middle / uSize);
}
