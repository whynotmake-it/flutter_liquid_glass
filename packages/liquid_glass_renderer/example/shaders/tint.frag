#version 460 core

// What lies under the filter, multiplied by [uTint] stretched over the
// filter's rect.

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec4 uRect;

uniform sampler2D uInput;
uniform sampler2D uTint;

out vec4 fragColor;

void main() {
    vec2 at = FlutterFragCoord().xy;
    vec4 tint = texture(uTint, (at - uRect.xy) / (uRect.zw - uRect.xy));
    vec4 color = texture(uInput, at / uSize);
    fragColor = vec4(color.rgb * tint.rgb, color.a);
}
