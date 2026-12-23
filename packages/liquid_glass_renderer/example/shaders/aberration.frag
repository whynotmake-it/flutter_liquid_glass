#version 460 core

// Red read [uShift] fragments to the left, blue as far to the right: what
// a fragment reads depends only on where it lies against its neighbours.

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec4 uRect;
uniform float uShift;

uniform sampler2D uInput;

out vec4 fragColor;

void main() {
    vec2 at = FlutterFragCoord().xy;
    vec2 shift = vec2(uShift, 0.0);
    vec4 middle = texture(uInput, at / uSize);
    float red = texture(uInput, (at - shift) / uSize).r;
    float blue = texture(uInput, (at + shift) / uSize).b;
    fragColor = vec4(red, middle.g, blue, middle.a);
}
