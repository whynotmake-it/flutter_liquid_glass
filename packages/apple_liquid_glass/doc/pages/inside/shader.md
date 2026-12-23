---
title: Inside the shader
---

# Inside the shader

The path of one pixel through the glass shader. Where it looks, what it does to the color it finds, how the rim is lit, and what a phone's GPU allows.

One fragment shader draws a piece of real glass, all but the shadow it casts on the page. The GPU runs it
once for each pixel the glass covers, up to 120 times a second, and gives it a copy of what lies under the
glass, the settings, and the [distance to the edge](inside/shape).

This page follows a pixel through that shader. Each step adds one thing to the glass.
[Fake glass](inside/fake-glass) takes another way and runs none of this.

## Looking somewhere else

Glass doesn't add an image of its own. It shows the backdrop, only from a slightly different place.
So the first thing the shader works out is where to look.

The model is a flat pane with a rounded edge, a quarter circle in cross section. In the flat part
light goes straight through and nothing moves. Toward the edge the surface tilts, and the light
that reaches your eye there comes from farther inside.

```glsl
float x = 1.0 - clamp(inward / height, 0.0, 1.0);
float shift = amount * (1.0 - sqrt(1.0 - x * x));
```

`inward` is the distance to the edge, `height` is how deep the rounding reaches into the pane, and
`amount` is how far the outermost pixel looks.

The quarter circle is there for a reason. It leaves the flat part with no slope, so the bend fades in
with no line where it starts. And it ends upright, so the last points before the edge sweep over a
long piece of the backdrop. That fast sweep is what makes the edge look thick.

It also crosses the lines. Near the rim, a pixel farther out shows something farther in, which is a
mirror image. Native glass has the same thin reversed band. Move the pane over the grid and watch the
lines turn around right inside the edge.

*Live glass on the page: A pane over a grid. In its middle the grid is untouched, near its edge the lines bend and turn around*

Refraction alone, with no blur, color or light.

On a small button those 60 points would reach past the middle and out the other side. So both
numbers are capped by the size of the glass. In iOS 27 regular glass the rounding takes at most a
quarter of the shorter side and the shift at most half of it, so the outermost pixel never looks
farther than the center line. A button 44 points high gets 11 and 22 where a large panel gets 20
and 60. Glass of your own follows the same rule. With `refractionFitsShape: false` it takes the one of iOS
27 clear glass, at most 36 % of the shorter side for the rounding and 65 % for the shift.

The direction of the shift comes from the distance as well. Its slope points straight at the nearest
edge, so the shader walks the other way.

## Three colors, three places

Real glass bends each color of light by its own amount. To show that, the shader looks three times, a
little farther for red and a little nearer for blue, and takes one channel from each. A negative
`dispersion` swaps the two.

*Live glass on the page: Text under a pane has red and blue fringes near the edge*

Dispersion spreads the shift the bend already has, so the flat middle stays free of color.

Three reads cost more than one. If the colors of a pane part by a quarter of a pixel at most, nobody can
see it, and the shader reads once. It decides that for the whole pane, by the widest shift it can have. So
a pane that does part its colors reads three times in its flat middle too.

Plain panes of iOS 27 glass have no fringe at all. Two of its lenses do: the one that lifts from the
selection of a tab bar or a segmented control when you hold it, and the loupe over text. The thumbs of a
switch and a slider lift without one. The fringe of a lens is smoother than three reads can draw, so for
those the shader takes seven, spread along one line, with red ahead and blue behind.

## Blur it doesn't do

A blur averages many pixels. In the middle of an iOS 27 panel its sigma is 7.8 points, and on a screen
with 3 pixels to a point such a blur takes in thousands. A shader that read them all for each of its own
pixels would take the whole frame.

This one reads a few smaller copies of the backdrop instead, its levels. They are made before the glass is
drawn, each blurred more than the last. The shader picks the two that lie on either side of the blur it
wants and mixes them, weighted so that the mix spreads a point as wide as the blur would.

*Live glass on the page: The grid under the pane softens until its lines dissolve*

Since each pixel picks for itself, the blur may differ from place to place in one pane. A large panel
of iOS 27 glass is sharper near the rim and softer inside, with a smooth ramp between, and that takes no
more reads than an even blur. The haze of the glass slider is one more level, blurred so wide that one read
of it is enough.

All of this needs copies, so it needs [the composer](renderer/composer). Without it Flutter blurs the
backdrop first, by one width for the whole pane, and the shader reads the result.
[Reading what lies behind](inside/composer) shows where the copies come from.

## The face

So far the glass is clear. What makes it a surface you can put text on is a change of brightness.

Think of the difference between white and black behind the glass. Text over both is hard to read, so
the shader narrows the range. In light mode it lifts black to a mid grey and leaves white alone. In
dark mode it bends white down.

```glsl
float kept = clamp(1.0 - luma * rollOff, 0.0, 1.0);
vec3 shown = vec3(mix(black, white, kept * luma))
    + (color - luma) * kept * (1.0 + 0.3 * (1.0 - kept)) * saturation;
```

Brightness and color are handled apart. `luma` is how bright the pixel is, `color - luma` is what is
left of it: its color. If the range were narrowed on the red, green and blue directly, the colors
would wash out with it. This way a panel over a poppy field gets light enough for black text and stays
red. Saturation is even raised a little, by 1.2 in light glass and 1.3 in dark. `rollOff` is 0 in light
glass. In dark glass it bends white down, and takes color along with the light it takes.

White goes to 1.03, a little past what the screen can show. So a page that is nearly white turns fully
white under the glass, and the pane reads as bright as paper.

## Light at the rim

Two lights shine on the glass, one from straight above and one from below. Each lights the part of the
rim that faces it, so the top and bottom edges of a button are bright and its left and right ends are
not. The shader knows which way the edge faces from the slope of the distance.

The light itself is a line one point wide with a soft glow that reaches 8 points in. It doesn't paint
white. It takes the color already there and raises it, so the rim of glass over a red page is a bright
red. The raised color may go up to 1.2 times white before it is mixed in, so a light at part of its
strength can still reach full white.

Two darker touches give the edge depth. In regular glass a faint ring of shadow lies inside the outline,
moved down by 8 points, so it shows below the top edge and barely at the bottom. And a dark line half a point
wide hugs the outside of the glass, strongest at the left and right ends, where the light doesn't reach.

You can set the light yourself with the direct color model, which has no recipe behind it.

*Live glass on the page: A clear pane over a photo with a bright line along its top and bottom edge*

The glint brightens the rim, the contour darkens a hairline around the glass, and the bevel shadow shades its inner side.

## Tint

A tint could be a colored layer on top, and that is what flat design does. On glass it looks like
paint. The shader treats the tint as colored glass instead: each pixel gets a tone of the tint, a darker
one where the face under it is dark and a lighter one where it is bright. What lies under the button stays
visible in the shades of one color. The light of the rim goes on after it.

*Live glass on the page: A tinted capsule over flowers whose shapes still show in its color*

The last steps are small. Glass that is fading in or out lets the backdrop through, by its `visibility`,
and the result is multiplied by how much of the pixel the outline covers.

## Most pixels skip most of it

Nearly all of this happens near the rim. In the middle of a panel there is no bend, no light and no
shadow, and on a sheet that is most of the pixels. So the shader asks early how deep the pixel lies,
and past the reach of each step it leaves the step out.

A bar that draws its scroll edge along goes one better. Glass that low doesn't blur its middle, so the
shader reads the backdrop's own pixel there and the haze, works out the face and stops.

## Thirty-two registers

A phone's GPU runs thousands of pixels at once, and they share its registers, the small memory each
calculation keeps its numbers in. On the Mali GPUs in the Pixel 6 to the Pixel 9 there is a cliff: a shader
that needs more than 32 of them runs half as many pixels at the same time.

One shader with every feature falls off it. So the renderer compiles ten variants of the same source, each
with only what some kind of glass needs, and picks one for each draw. These are five of them:

| What the glass is | Registers on a Mali-G78 |
| --- | --- |
| Differently tinted shapes in one iOS 27 look | 32 |
| Differently tinted shapes in the direct model | 32 |
| One look for all shapes | 53 |
| Shapes with different looks | 59 |
| A single shape, its distance worked out in the shader | 64 |

A single shape takes 64 and earns it back: it skips a whole pass that would have drawn its distances
first. The numbers come from Arm's offline compiler and are checked in with the code. A test compares the
two on a machine that has the compiler, so a change that adds a register shows up in review.

Precision is the other budget. A Mali calculates two 16-bit numbers in the time of one with 32 bits. That is
plenty for a color, and too little for a position: past 2048, a 16-bit number can't tell one pixel from the
next, and a phone's screen is taller than that. The shader keeps positions and the shape in 32 bits and
nearly everything else in 16.

## The question mark that lied

On a Pixel 8 and a Pixel 9 Pro, version `1.0.0-dev.1` drew a filled rectangle around every piece of
glass. Under Metal and under OpenGL the same shader was right.

At that time a texel held the distance as a number from 0 to 1, and one line turned it back:

```glsl
return centered >= 0.0
    ? magnitude * inwardRange
    : -magnitude * exteriorRange;
```

On those Mali GPUs under Vulkan, this returned 0 for an empty texel, where the answer is the full range
below zero. A distance of 0 means the pixel lies on the edge, and a pixel on the edge is half covered.
So the whole box around the glass was drawn as edge.

The contributor who found it changed the choice into arithmetic, and that came out right on all three:

```glsl
return magnitude * mix(-exteriorRange, inwardRange, step(0.0, centered));
```

If you write shaders for Android and an area that should be empty comes out half covered, look for a
question mark.
