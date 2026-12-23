---
title: Refraction and lenses
words: lens, dispersion, chromatic aberration
names: LiquidGlassBentContent, LiquidGlassContentBend, LiquidGlassLens, liquidGlassLensOf
---

# Refraction and lenses

What the edge of the glass does to the page under it, value by value, and how to bend the content on top the same way.

*Recording: A finger drags a rounded slab of clear glass across rows of large words. The words stay straight in its middle and curl over at its edge.*

```dart
Widget build(BuildContext context) => const LiquidGlassLayer(
  settings: LiquidGlassSettings.custom(
    colorModel: LiquidGlassColorModel.ios27Clear(),
    refractionHeight: 46,
    refractionAmount: 60,
  ),
  child: LiquidGlass(
    shape: LiquidRoundedSuperellipse(radius: 64),
    child: SizedBox(width: 310, height: 196),
  ),
);
```

Glass here is a flat plate with a rounded bevel along its edge. Through the flat part you see the
page in place. The bevel is what bends it, and two numbers of `LiquidGlassSettings.custom` say how.

## Shape the bevel

- `refractionHeight` is how wide the bevel is, measured inward from the outline.
- `refractionAmount` is how far inside the glass the outermost pixel looks. The shift falls to
  nothing across the bevel along a quarter circle, so the bevel meets the flat part without a
  crease.

*Live glass on the page: Clear glass over ruled paper with sliders for the width of its bevel and the depth of its bend*

Drag the glass. Along its edge the page shows mirrored. The larger the amount is next to the height, the wider that band: with 20 and 60, as on iOS 27, it is the outer two thirds of the bevel.

An amount of 0 turns refraction off. The defaults, 20 and 60, are the ones iOS 27 glass measures.

### Small glass

A bevel of 20 points would fill a 30-point button, so the bevel shrinks with the shorter side of the
shape. `refractionFitsShape` picks the limits:

| | `true`, as regular glass | `false`, as clear glass |
| --- | --- | --- |
| The bevel is at most | 1/4 of the shorter side | 0.36 of it |
| The edge looks at most | 1/2 of it deep, the center line | 0.65 of it deep |

With `true` the glass also leans: past 64 points across, the page near its corners bends partly toward
the middle of the shape instead of straight in from the edge.

Under Reduce Transparency no bevel bends the page, that of custom glass included.

In a `LiquidGlassBlendGroup` the smallest shape sizes the bevel of all of them. See
[Blending](renderer/blending).

## Add a lens

A `LiquidGlassLens` holds what glass does beyond its bevel. Every value of it is 0 by default. Pass
it as `lens` of `LiquidGlassSettings.custom`.

### Show more of the page

`shrink` draws everything under the glass smaller, about the middle of the layer's glass: 0.08 shows
the page at 92 %. `pull` does it only near the edge, which reads up to that many pixels outside the
glass, falling to nothing `pullDepth` further in. The middle keeps its place and size.

*Live glass on the page: A round lens over ruled paper with sliders for its shrink, its pull and the depth of the pull*

`shrink` stops at 0.75 and has no negative side. Enlarging what the glass read would only show its
pixels. A magnifier draws the page a second time, larger, and puts the glass over it: the
[example loupe](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/example/lib/loupe/liquid_glass_loupe.dart)
is one file to copy.

All glass of a layer shrinks and pulls about one middle, and `pull` takes it for one capsule: on a
rounded box the corners get the whole pull. Give a lens that should work about its own middle a layer
of its own.

### Part the colors

Two values split white into colors, in two places:

- `dispersion` works in the bevel. Red bends by `1 + dispersion / 2` of the shift and blue by
  `1 - dispersion / 2`, so a negative value bends blue more, as real glass does.
- `aberration` works on everything the lens shows down to `aberrationDepth` from its edge, with or
  without a bevel. Red is read up to that many pixels one way and blue as far the other way. At the
  upper left and lower right corner red comes from further out, at the other two from further in.
  Along the top, the bottom and the sides the colors part along the edge.

*Live glass on the page: Glass over large words whose edge splits into red and blue, with sliders for dispersion, aberration and its depth*

iOS 27 glass has no dispersion. The selection lens and the loupe have aberration, and it lies the same
way in a right-to-left layout. Glass with either costs more to draw.

## Read the lens of iOS glass

`liquidGlassLensOf` gives the `LiquidGlassLens` that some settings draw at a given shorter side. For
custom glass that is its own `lens`. For the lifted lenses it is what iOS 27 draws at that lift and
size, and for the loupe what it draws that far open, whatever the size. Regular and clear glass return
`LiquidGlassLens.none`.

```dart
final lens = liquidGlassLensOf(
  const LiquidGlassSettings.ios27Lens(lift: 1),
  shortSide: 64,
);
```

## Bend what lies on the glass

Glass refracts what is under it. Its child is painted on top and stays straight. A lens that slides
over the labels of a control needs those labels sharp and bent, so you paint them above the glass
and bend them yourself with `LiquidGlassBentContent`.

*Recording: A lens slides along a bar with the words Day, Week, Month and Year. The words curl and part into colors as its edge passes over them.*

```dart
class _RenderBentUnder(
  final ValueListenable<Rect> lens,
  final LiquidGlassSettings glass,
  final double devicePixelRatio,
) extends RenderProxyBox {
  final _bent = LiquidGlassBentContent();

  @override
  void paint(PaintingContext context, Offset offset) {
    final capsule = RRect.fromRectAndRadius(
      lens.value,
      Radius.circular(lens.value.shortestSide / 2),
    );
    context.pushClipPath(
      needsCompositing,
      offset,
      Offset.zero & size,
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(capsule),
      super.paint,
    );
    _bent.paint(
      context,
      offset,
      rect: lens.value.shift(offset),
      radius: capsule.blRadiusX,
      bends: const [LiquidGlassContentBend(amount: 20, depth: 32)],
      parting: liquidGlassLensOf(glass, shortSide: lens.value.shortestSide),
      devicePixelRatio: devicePixelRatio,
      content: super.paint,
    );
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    lens.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    lens.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _bent.dispose();
    super.dispose();
  }
}
```

`LiquidGlassBentContent` is not a widget. A render object keeps one per lens, calls `paint` with its
own painting as `content`, and disposes it at the end. It is in `rendering.dart`:

```dart
import 'package:liquid_glass_renderer/rendering.dart';
```

`paint` draws the content into a picture the size of the lens, then draws that picture bent and
clipped to the lens. What lies outside is yours to paint, as the first half of the method above
does.

- `rect` and `radius` are the lens, in the coordinates you paint in. Give a superellipse as `clip`.
- `bends` is a list of `LiquidGlassContentBend`, the one nearest to the eye first. Each moves the
  content by `amount` at the edge, falling along a quarter circle to nothing `depth` further in.
- `parting` is a lens whose `aberration` also parts the colors of the content, so words on the glass
  match the page under it. The colors part once `precacheLiquidGlass` has loaded, and only through
  two bends at most.

With no bends and no parting the content is painted as it is. Otherwise each paint costs one
offscreen pass the size of the lens.

`LiquidGlassContentBend.shownDepth` answers where the content you see comes from: how deep from the
edge lies what shows at a given depth. `LiquidGlassContentBend.shownDepthThrough` does the same for a
list of bends. Use them to place something by the bent content, such as a hit test.

## Reference

### LiquidGlassLens

- `pull`: `double`, by default `0`. How far outside itself the glass reads what lies under it at its edge: the edge pulls its surroundings in, so the glass shows more of what is around it, as a lifted iOS lens does.
- `pullDepth`: `double`, by default `0`. How deep `pull` reaches from the edge; 0 pulls nothing.
- `shrink`: `double`, by default `0`. How much smaller the glass shows all of what lies under it, about the middle of its layer's glass: 0 keeps its size, 0.08 shows it at 92 %.
- `aberration`: `double`, by default `0`. How far the glass parts the colours of what it shows: red reads up to this far one way and blue up to this far the other, so a bright line under the glass shows with a red side and a blue side, and dimmer, as under a lifted iOS lens.
- `aberrationDepth`: `double`, by default `0`. How deep `aberration` reaches from the edge; 0 parts nothing.
- `dispersion`: `double`, by default `0`. How far the bend at the edge separates the colours: red bends `1 + dispersion / 2` and blue `1 - dispersion / 2` times the edge's bend. Negative values bend blue more, as real glass does; iOS 27 glass disperses none, its loupe included, whose colours part by `aberration`. Glass that disperses costs more to draw.

### LiquidGlassContentBend

- `amount`: `double`. How far from its place the rim shows the content, in logical pixels.
- `depth`: `double`. How deep from the rim the bend reaches, in logical pixels.

### LiquidGlassBentContent.paint

- `context`: `PaintingContext`
- `offset`: `Offset`
- `rect`: `Rect`
- `radius`: `double`
- `bends`: `List<LiquidGlassContentBend>`
- `devicePixelRatio`: `double`
- `content`: `PaintingContextCallback`
- `clip`: `Path?`
- `parting`: `LiquidGlassLens?`

### liquidGlassLensOf

- `settings`: `LiquidGlassSettings`
- `shortSide`: `double`

- LiquidGlassBentContent: Paints content over a glass shape the way the shape shows it at its rim: every point shows what lies deeper under the rim by the shape's bends, its colors parted the way the glass parts what lies under it, and from where both end everything shows in place.
- LiquidGlassContentBend: One way a glass shape moves what is drawn over it away from its rim: by `amount` at the rim, falling along a quarter circle to nothing `depth` deep, as a lifted iOS lens does with what it selects.
- LiquidGlassLens: What a lens does to what lies under it beyond the rest of its glass's settings: a lifted thumb or selection, or a loupe.
- liquidGlassLensOf: The lens glass of `settings` draws where its shorter side is `shortSide` logical pixels: custom glass's own, and a lifted lens's (`LiquidGlassSettings.ios27Lens`) at that size and lift, which parts colors at its rim, and the loupe's (`LiquidGlassSettings.ios27Loupe`) as far open; other glass has none.
