---
title: How fake glass is drawn
---

# How fake glass is drawn

On the web no shader of yours may see what lies behind a widget. How much of the glass can be drawn anyway, with a blur, twenty numbers and some paint.

[The glass shader](inside/shader) starts from the pixels behind it. It bends them, recolors them and
adds light on top. In a browser that first step is missing: Flutter's web engine has no way to hand your
shader what lies behind a widget, and on Skia it has none either. An app without Flutter GPU can't draw the
shapes the shader reads. And on some phones all of it works, but so slowly that the library leaves it out
unless you ask for it.

Glass still has to look like glass there, so there is a second way to draw it, out of parts every Flutter
engine has. The code calls it fake glass, and it gets closer than the name suggests. When you see it and
how to choose it is on [its own page](renderer/fake-glass).

*Recording: Two panes of glass over large type. The left one bends the letters at its rim, the right one only blurs them. Their color, rim and shadow look alike.*

Full glass on the left, fake glass on the right. Look at the letters where they cross the rim.

```dart
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

class const FullAndFake({super.key}) extends StatelessWidget {
  static const _pane = LiquidGlassLayer(
    child: LiquidGlass(
      shape: LiquidRoundedSuperellipse(radius: 40),
      child: SizedBox(width: 250, height: 150),
    ),
  );

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      _pane,
      LiquidGlassTheme.merge(
        fallback: LiquidGlassFallback.always,
        child: _pane,
      ),
    ],
  );
}
```

## A filter and some paint

What such an engine still offers is `BackdropFilter` with a few fixed operations, and two of them are of
use here: a blur and a color matrix. The blur treats every spot alike, and the matrix changes a pixel
without knowing where it is. To bend, a filter has to fetch pixels from farther away near the rim than in
the middle, and neither of them can. But most of what makes glass isn't bending. It is a soft picture, in
a narrower range of brightness, with a lit edge.

The glass is split along that line. Everything that depends on the pixels behind goes into the filter.
Everything that depends only on the shape is painted over it.

*Recording: Three panes over a photo of a coast. The first only blurs it, the second is also brighter and richer in color, the third has a rim of light and a dark contour.*

From left to right: the blur, the color matrix, the painted edge. All three are fake glass with a look of their own.

```dart
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

class const FakeGlassInSteps({super.key}) extends StatelessWidget {
  static const _blur = LiquidGlassSettings.custom(
    blur: 5,
    colorModel: LiquidGlassColorModel.direct(
      saturation: 1,
      transmissionGamma: 1,
      glintStrength: 0,
      contourStrength: 0,
      bevelShadowStrength: 0,
    ),
  );
  static const _color = LiquidGlassSettings.custom(
    blur: 5,
    colorModel: LiquidGlassColorModel.direct(
      saturation: 1.6,
      transmissionGamma: 0.5,
      glintStrength: 0,
      contourStrength: 0,
      bevelShadowStrength: 0,
    ),
  );
  static const _edge = LiquidGlassSettings.custom(
    blur: 5,
    colorModel: LiquidGlassColorModel.direct(
      saturation: 1.6,
      transmissionGamma: 0.5,
    ),
  );

  @override
  Widget build(BuildContext context) => LiquidGlassTheme.merge(
    fallback: LiquidGlassFallback.always,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: [
        for (final settings in const [_blur, _color, _edge])
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: Image(
                    image: Photo.coast.image,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.35, 0.1),
                  ),
                ),
                LiquidGlassLayer(
                  settings: settings,
                  child: const LiquidGlass(
                    shape: LiquidRoundedSuperellipse(radius: 40),
                    child: SizedBox(width: 190, height: 170),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## One blur

The blur of iOS 27 glass isn't the same all over a pane. It changes from the rim inward, and a second, much
wider one lies over it, [the haze](inside/look), which takes over as the system's Liquid Glass slider
goes up. Full glass draws both.

A `BackdropFilter` has one blur for its whole area. So fake glass gets a single one, fitted to stand in
for the two at the pane's size and the slider's place. On a large pane you can find the difference: its
rim is as soft as its middle, where in full glass it stays sharper.

## Twenty numbers for a face

A color matrix has four rows of five numbers. Each channel that comes out is a weighted sum of the
channels that went in, plus a constant. It can shift colors, wash them out or make them richer. It can't
do anything that bends, since a weighted sum draws a straight line.

The face of iOS 27 glass is a curve: it lifts the blacks and rolls off toward white. The matrix gets the
straight line that runs closest to that curve.

Light glass loses almost nothing. Its face is nearly straight to begin with. A test holds the matrix to
colors measured on iOS, seven of them behind a light panel, and allows 8 of 255 levels, 5 for greys.

Dark glass pays more. On a large pane its curve turns over at the top, so white behind the glass comes out
a little darker than light grey does. No line can do that. The error is largest where the pane lies over
black or over white, and with the slider in the middle it reaches 25 levels: visible side by side, and
hard to name with one pane on the screen.

Fitting has one more use. The curve is worked out for the whole face at once, with all its tints and the
extra saturation in it, and only the finished matrix is applied. If each of them were a filter of its own,
rich colors would hit the end of the scale after the first one and stay clipped.

## Light it can't measure

The edge needs no backdrop, so it can be the real thing. The ring of shadow, the contour and the
highlight come from the same shader files full glass includes, as functions of two values above all: how
deep a pixel lies inside the shape and which way the edge faces there.

One term doesn't fit. In full glass, the highlight brightens the face it lies on, and by how much depends
on how bright that face already is. Here the face belongs to a filter, and the paint can't see it. It
takes the face as it is over a mid grey, and adds the light that would be right for that.

Adding has to be meant literally. Painted the normal way, a translucent white covers some of what is
below. Light doesn't cover anything. So the edge is painted in two layers, one for all that covers and
darkens, and one for the light, in a blend mode that only adds.

## Distance without a texture

Where shapes fuse, full glass reads its distances from [an atlas](inside/shape) drawn with Flutter GPU.
There is no Flutter GPU on the web, so the paint's shader works the distance out itself, for one shape, at
each pixel.

For a rounded superellipse the exact answer is slow to find, and not needed. The shader takes an estimate
that is good near the outline, where every sharp line of the edge is drawn. Deeper than 6 points it
changes to the distance of a plain rounded rectangle. The two differ by half a point or so there, up to a
point in very round corners. What still reads it are the soft inner shadow and the last of the
highlight's glow, and both hide that well. Between 4 and 6 points one fades into the other, so no seam
shows.

It's a pattern worth stealing: ask who reads a value where, and be exact only there.

## Two panes, one picture

A `BackdropFilter` shows what was painted before it, and that includes other filters. Put two fake panes
over each other, and the second blurs and recolors the first one's result. Where they overlap, the face
is applied twice, and you see a lens of another color.

Shapes in one layer mustn't do that. In full glass they are one piece. So all the filters of a layer look
at one picture, taken before the first of them. Most layers need a single filter anyway, clipped to the
outline of all the shapes together. A shape gets one of its own when it fades, or when its size gives it
another face.

That outline is the shapes laid over each other and nothing more. In full glass, the shapes of
a `LiquidGlassBlendGroup` [grow a neck](renderer/blending) toward each other. Fake ones stay apart until
they touch, and then each still paints its whole rim. If a neck has to show everywhere, give the layer
[an outline of your own](renderer/outlines), which fake glass draws as one body too.

Sharing the picture also saves a read. That matters, because fake glass isn't cheaper where it counts: it
reads and blurs what lies behind it, and [that is the expensive part](inside/composer) of full glass as
well. What it saves is the atlas and the last shader. If you're after battery life, a plain colored
surface does more.
