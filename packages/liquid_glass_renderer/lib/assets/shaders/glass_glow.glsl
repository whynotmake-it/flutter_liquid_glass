// The touch glows of the lit shapes (see LiquidGlassGlow) over the glass's
// color, under the content painted after the layer, as a glow's picture
// draws them over glass (glass_glow.dart): the wash, faded by the shape's
// visibility, adds to every channel; the spot multiplies them by a color
// dodge of white at `v (1 - 1 / m)`, which is `m / (m - v (m - 1))` for the
// spot's `m = 1 + gain exp(-r^2 / (2 sigma^2))` and visibility v; white
// clamps them. Each slot lights its shape's outline, one after another in
// paint order: the shape's box with quarter ellipses of its corner radii as
// corners, their distance taken to first order, which needs no square root
// and keeps the variants in their registers.
//
// Device pixels stay highp even though the rest of the shader is mediump. On a
// 16-bit mediump, as on a Mali-G615, dot(r, r) overflows 256 px from the finger:
// the spot stops there with a hard edge, and once it has faded and the falloff
// is 0, 0 * infinity makes the whole lit surface past that line white.

vec3 glowSlotOf(
    vec3 color,
    highp vec2 p,
    highp vec4 spot,
    highp vec4 fence,
    float wash,
    float visibility,
    highp vec2 corners
) {
    highp vec2 q = abs(p - fence.xy) - fence.zw;
    vec2 u = max(q + corners, 0.0) / corners;
    float bend = (dot(u, u) - 1.0) * 0.5 * min(corners.x, corners.y);
    float cover = clamp(0.5 - max(max(q.x, q.y), bend), 0.0, 1.0);
    highp vec2 r = p - spot.xy;
    highp float m = 1.0 + spot.w * exp2(-spot.z * dot(r, r));
    float multiplier = m / (m - visibility * (m - 1.0));
    vec3 lit = min((color + vec3(wash)) * multiplier, vec3(1.0));
    return mix(color, lit, cover);
}

#define GLOW_SLOT(slot) glowSlotOf( \
    color, p, glowSpot(slot), glowFence(slot), glowWash(slot), \
    glowVisibility(slot), glowCorners(slot))

vec3 glowOf(vec3 color) {
    if (uGlowCount < 1.0) {
        return color;
    }
    // The matte coordinate is derived again, so no register holds it across
    // the shading.
    highp vec2 fragCoord = FlutterFragCoord().xy - uBackdropOrigin;
    highp vec2 p = vec2(
        dot(uFilterToMatteBasis.xy, fragCoord),
        dot(uFilterToMatteBasis.zw, fragCoord)
    ) + uFilterToMatteOffset;
    // Each slot is written out with constant indices: the D3D compiler behind
    // ANGLE on Windows crashes on a loop over them.
    color = GLOW_SLOT(0);
    #if GLOW_SLOTS > 1
    if (uGlowCount >= 2.0) {
        color = GLOW_SLOT(1);
    }
    #endif
    #if GLOW_SLOTS > 2
    if (uGlowCount >= 3.0) {
        color = GLOW_SLOT(2);
    }
    #endif
    #if GLOW_SLOTS > 3
    if (uGlowCount >= 4.0) {
        color = GLOW_SLOT(3);
    }
    #endif
    #if GLOW_SLOTS > 4
    #error glowOf writes out at most 4 slots
    #endif
    return color;
}
