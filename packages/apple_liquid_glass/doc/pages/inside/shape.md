---
title: From a shape to a distance
---

# From a shape to a distance

Every effect at the edge of glass starts from one number per pixel. How the renderer works that number out, fuses shapes with it and avoids storing most of it.

A fragment shader runs once for every pixel, and all it is told is where that pixel lies. It has no
idea which button it is drawing or where the button ends. Yet the rim has to catch light, the
backdrop has to bend near it, and the outline has to come out smooth.

All three follow from one number: how far the pixel is from the nearest edge.

A function that gives this number for any point is a signed distance field. The word field matters:
the outline is only the place where it crosses zero, and the renderer uses the rest of it too.

## Two lines for a rounded rectangle

```glsl
vec2 q = abs(p) - b + r;
return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
```

`p` is the pixel measured from the middle of the shape, `b` half its size and `r` its corner radius.
The trick is to make the shape smaller before measuring it.

`abs` folds the shape onto one quarter, because all four are alike. In that quarter, a pixel beyond
the smaller rectangle's corner is as far from it as the length of `q`, and one beside a side is as far
as the larger part of `q`. Taking `r` off again gives the distance to the round outline. `min` and `max` pick
between the cases, and nothing branches.

## The corners of iOS have no formula

iOS doesn't use quarter circles. Its corners start to turn earlier and tighten gradually, and
`LiquidRoundedSuperellipse` draws them as Flutter does: two arcs of a superellipse joined by a
short piece of a circle.

There is no formula for the distance to a superellipse, so the shader searches for it. It takes the
eighth of the curve the pixel belongs to and halves it six times, each time keeping the half where
the nearest point lies, then measures to the short straight piece that is left.

Six rounds of powers and sines for every pixel are expensive, so most pixels skip them:

- Between the corners the curve is almost straight. Where its slope is under 0.02, the shader takes
  the gap straight across. That stays within a hundredth of a pixel of the true distance, up to 60 pixels
  to either side of the edge, and so does the search. It covers most of the outline of a bar or a sheet.
- The ends of a capsule are circles. There the answer is a length minus a radius.

`LiquidOval` needs a search as well, five steps of Newton's method, unless it is a circle. Shorter formulas
for an ellipse exist, but they divide by the distance to the middle, and glass drawn with them has a hole
the size of a pin there.

## What reads the number

The smooth outline is the simplest use. A pixel whose middle lies exactly on the edge is half
covered, and one pixel later it is covered whole, so coverage is the distance in pixels plus a half,
cut off at zero and one. No extra samples are taken.

The field also has a direction. From any pixel, the distance changes fastest along the line straight to the
edge. That is the way the surface tilts there, which decides where the backdrop bends to and which part of
the rim faces the light. You could get it by comparing a pixel with the next one, but a GPU does that for
blocks of 2 x 2 pixels, which leaves steps on a tight curve. The renderer works the direction out from the
shape instead. [Inside the shader](inside/shader) picks up from this point.

## Fusing two shapes

With distances, joining two shapes costs one instruction. A pixel's distance to both together is the
smaller of the two:

```glsl
return min(a, b);
```

That gives a crease where they meet. To make them flow together like drops, pull the distance down a
little wherever the two are nearly equal:

```glsl
float e = max(blend - abs(a - b), 0.0);
return min(a, b) - e * e * 0.25 / blend;
```

This is a well known way to join shapes, and for controls it is wrong. Look at what it does to two
capsules of one height while one slides out of the other.

Along the top, both capsules are equally far from the pixel, so the blend does its full work on two
edges that already are one line. The distances can't tell this case from a gap. The directions can:
the edges of a gap face each other, and the edges of a line face the same way. So the renderer blends
by the angle between the two surfaces:

```glsl
float cosine = dot(na, nb) / (length(na) * length(nb));
float blend = k * 0.5 * (1.0 - cosine);
```

Edges in line give zero, edges face to face give the whole `k`, which is the `blend` of the
`LiquidGlassBlendGroup`. Measured on an iPhone with iOS 27, the necks between pieces of native glass
follow the same law.

*Live glass on the page: A capsule and a round drop of clear glass over a photo, joined by a neck*

Real glass in a blend group. Drag one piece to the other. There is one field for both, so the refraction and the rim follow the neck.

## Sixteen by sixteen

A fused group is too much work for the shader that also bends, blurs and lights the glass: each pixel
would measure every shape near it, with a direction for each. The answer changes only when a shape
changes or moves against the others. So the renderer draws it once, in a pass of its own, into a texture
the glass then reads. Each texel holds the distance, the direction and half the shorter side of the
smallest shape in the group, which the shader needs to know how deep the bend may go.

A texel for every pixel would be a waste. Along a straight edge the distance grows evenly, so one for every
4 x 4 pixels is enough, and the GPU fills in the rest as it reads between them. Version `1.0.0-dev.2` stored
all glass that way. That still left two problems. At the seam of two shapes or in a tight corner the
distance has a fold, and a coarse texel rounds it off. And a sheet of glass over an iPhone drew every texel
inside it whenever its shape changed, though what matters is a ring along the edge.

So the renderer cuts the area into tiles of 16 x 16 pixels and decides for each what it holds:

- **Outside the glass** nothing is drawn, and all tiles share one constant.
- **Near the edge** a tile holds a texel for every 4 x 4 pixels (2 x 2 on a screen with fewer than 2 pixels
  to a point), or one for each pixel where the distance has a fold.
- **Deep inside** no effect of the edge reaches, and tiles share a constant again. Only a blur that grows
  toward the middle, as in a large panel of iOS 27 glass, still asks how deep a pixel lies there. One texel
  for the whole tile answers that.

A small table says where each tile of the glass lives in the texture, the atlas. The shader looks its tile
up, then reads the texel. A sheet of 402 x 812 points on an iPhone 16 Pro has 2.9 million pixels. By the
renderer's own count, its tiles take about 95 thousand texels, 3 % of that.

Two details make this work in practice:

- **Deciding must be cheaper than drawing.** The tiles are sorted on the CPU from bounds of the
  shapes, never from their exact outlines. A tile counts as constant only when every pixel in it is
  certain to be.
- **Motion must not start over.** While shapes drift, the tiles are chosen up to 3 pixels wider than
  needed and kept as long as they hold, so only the drawing runs again. A group that moves as one, like a
  bar that slides away, doesn't even draw: only its place on the screen changes.

## When there is nothing to store

A single button skips all of this. With one shape there is one distance to work out, and the shader
that draws the glass does it on the spot. Under a finger a button changes its size on every frame, so
an atlas would mean one more GPU pass on every frame, for a shape described by a few numbers.

What decides is the glass, never whether it moves. Both ways agree closely, but not to the last bit,
and glass that switched when a finger touched it would flicker by a hair at that moment.

Regular glass of iOS 27 is the exception once its shorter side passes 64 points. Its surface leans toward
the middle near the corners, which takes a few more values per pixel, and on the Mali GPU of a Pixel 6a the
shader has [no register left](inside/shader#thirty-two-registers) to hold them. Such glass uses an atlas,
even alone.

## See it in your app

In a debug build, `debugPaintLiquidGlassGeometry` from `package:liquid_glass_renderer/rendering.dart` draws
the texture in place of the glass: the tiles as the GPU holds them, packed side by side. Red is the
distance, green and blue are the direction. Glass whose shader works its distance out has no texture, so a
single button shows nothing.

A layer takes any number of shapes, but at most 16 of them can fuse or lie side by side in one spot. Past
that the renderer leaves shapes out there, and a debug build says so in the log. For an outline that is no
shape of the library, `LiquidGlassField.fromPath` measures the distances of any closed `Path`,
and the glass treats that field like any other. [Outlines of any form](renderer/outlines) shows how.
