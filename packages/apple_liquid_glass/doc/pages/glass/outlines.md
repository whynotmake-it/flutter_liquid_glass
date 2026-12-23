---
title: Outlines
words: custom shape, ClipPath, border radius, squircle
names: GlassOutline, GlassPathBorder
---

# Outlines

The edge of a piece of glass. Capsules, corners that sit inside other corners, and any path you can draw, for glass that isn't a rounded box.

*Recording: A cloud of clear glass with a temperature on it hangs beside a painted sun. A finger pulls it across the sun, which bends at the cloud's edge, and the temperature falls. Let go, it drifts back.*

```dart
Path _cloud(Size size) => Path()
  ..addRRect(
    RRect.fromLTRBR(0, 56, size.width, size.height, const Radius.circular(32)),
  )
  ..addOval(Rect.fromCircle(center: const Offset(82, 54), radius: 52))
  ..addOval(Rect.fromCircle(center: const Offset(144, 64), radius: 38));

class const Cloud({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassSurface(
    outline: const GlassPathBorder(_cloud),
    glass: const Glass.clear(),
    child: SizedBox(width: 210, height: 120, child: child),
  );
}
```

That cloud is a rounded rectangle and two circles in one `Path`. Where contours overlap they make a
single body, so no rim runs across the middle, and the light and the bend follow the outer edge.

Glass takes its edge from one of two places: a `shape` for everything round-cornered, or an
`outline` for everything else.

## Start with a shape

*Recording: Five pieces of glass over a rocky coast: a capsule, a rounded box, one with wide top corners and tight bottom ones, one with circular corners and an oval.*

```dart
_sample('Capsule', LiquidRoundedSuperellipse.capsule),
_sample('Radius 24', const LiquidRoundedSuperellipse(radius: 24)),
_sample(
  '36 over 12',
  const LiquidRoundedSuperellipse.vertical(top: 36, bottom: 12),
),
_sample('Circular 24', const LiquidRoundedRectangle(radius: 24)),
_sample('Oval', const LiquidOval()),
```

`LiquidRoundedSuperellipse.capsule` is the default and what buttons and bars wear. The corners of a
superellipse run into the sides without a visible start, which is the iOS corner.
`LiquidRoundedRectangle` has plain circular ones. A radius larger than the box allows is cut down to
half its short side.

A shape costs the renderer the least, fuses with its neighbors and changes size every frame if you
like. Use one whenever it will do.

## Fit one corner inside another

*Recording: Two glass trays, each holding a blue tile. On the left the gap between tile and tray is even all the way around. On the right the tile has the tray's own radius, and the gap swells at the corners.*

```dart
class const Tray({
  required final double inner,
  required final String label,
  super.key,
}) extends StatelessWidget {
  static const radius = 34.0;
  static const padding = 10.0;

  @override
  Widget build(BuildContext context) => GlassSurface(
    role: GlassRole.panel,
    shape: const LiquidRoundedSuperellipse(radius: radius),
    child: Padding(
      padding: const EdgeInsets.all(padding),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: const Color(0xFF3478F6),
          shape: LiquidRoundedSuperellipse(radius: inner),
        ),
        child: SizedBox(width: 148, height: 96, child: _Tile(label)),
      ),
    ),
  );
}
```

Two rounded corners look right together when they share a center. Take the radius of the outer one
and subtract the padding between them. The right tray above repeats the outer radius instead, and
its gap swells in every corner.

Below zero, stop: a radius of 0 is as sharp as it gets. When the padding is larger than the radius,
a small radius of your own reads better than a square corner.

## Use any border

`GlassSurface.outline` takes a `ShapeBorder`, so everything Flutter can draw as one works,
`StarBorder` and `BeveledRectangleBorder` included:

```dart
const GlassSurface(
  outline: StarBorder(points: 5, pointRounding: 0.4),
  child: SizedBox.square(dimension: 120),
)
```

The child is cut to the outline. Where the border has a `side`, glass ignores it.

`outline` belongs to a surface that holds still. `GlassSurface.interactive` and `GlassPressMotion`
stretch a `shape` and have no way to stretch an outline, so an outlined button shows its press in
another way: it dims, or a `MotionTransition` scales it whole.

## Draw your own path

*Recording: A boarding pass of orange glass with two half circles bitten out where the stub joins. A tap tears the stub off: it drops and tilts, still glass. Another tap puts it back.*

```dart
Path _pass(Size size) => Path()
  ..moveTo(_corner.x, 0)
  ..lineTo(size.width - _notch.x, 0)
  ..arcToPoint(Offset(size.width, _notch.y), radius: _notch, clockwise: false)
  ..lineTo(size.width, size.height - _notch.y)
  ..arcToPoint(
    Offset(size.width - _notch.x, size.height),
    radius: _notch,
    clockwise: false,
  )
  ..lineTo(_corner.x, size.height)
  ..arcToPoint(Offset(0, size.height - _corner.y), radius: _corner)
  ..lineTo(0, _corner.y)
  ..arcToPoint(Offset(_corner.x, 0), radius: _corner)
  ..close();

Path _stub(Size size) => _pass(size).transform(
  (Matrix4.translationValues(
    size.width,
    0,
    0,
  )..scaleByDouble(-1, 1, 1, 1)).storage,
);
```

`GlassPathBorder` takes a function from a size to a closed path. The pass draws one side of the
perforation, a corner cut inward by a small arc at the top and at the bottom, and the stub is the
same path mirrored. Side by side the arcs meet as half circles.

Three habits keep such a path easy to live with:

- **Measure from the size you are given.** The path is asked for again when the box changes, so one
  function fits every width.
- **Keep the function outside `build`.** Two borders are equal when their functions are, and a
  top-level or static function equals itself. A closure made in `build` is new each time, and the
  glass measures its edge all over again.
- **Leave corners a radius.** Light runs along the edge of glass, and a sharp point breaks it.

A path that crosses itself follows its `fillType`: with `PathFillType.evenOdd` an inner contour is a
hole.

## Move it, or change it

Moving an outlined body costs nothing extra. Put the surface in a `MotionTransition`, as the cloud
and the stub are, and the edge that was measured moves along.

A new edge has to be measured again: for liquid glass the package samples the distance to it across
the whole body. That is fine when a box changes size and too much for every frame of an animation.
If your body changes form as it moves, check whether a `shape` or two fused
[islands](glass/containers) can do it first.

If neither can, hand the edge over yourself. `GlassFrame.outline` takes a `GlassOutline`: a path in
the coordinates of the box, and a function for its `field`, the distances liquid glass is shaded
from. The renderer calls that function once, and only if it needs it. The path is where the body is
drawn, so leave `rect`, `scaleX` and `scaleY` out of such a frame: an assert stops you otherwise.

```dart
GlassOutline outlineOf(Path path) => GlassOutline(
  path,
  field: () => LiquidGlassField.fromPath(path, step: 4),
);

late final frame = MotionSelection(
  () => GlassFrame(outline: outlineOf(petal(bloom.value))),
);
```

`step` is the distance between samples, 2 points unless you say otherwise. A larger one measures
faster and rounds sharp corners more. A path that encloses nothing throws an `ArgumentError`, so keep
a body that shrinks away above zero. Without a `field` the body is drawn as flat glass. [Outlines of any form](renderer/outlines) covers fields in depth.

**An outline stands alone** Inside a `GlassContainer` or a `GlassGroup` an outlined surface is drawn flat, because the glass of
  a group is built out of shapes. Give it a place outside the group.

## Accessibility

An outline changes what is drawn and leaves the target alone. A finger can land anywhere in the box,
notches and corners included, so a small star is as easy to hit as the square around it.

## Reference

### GlassPathBorder

- `pathOf`: `Path Function(Size size)`. The closed edge in a box of the given size, its top left at the origin.

### GlassOutline

- `path`: `Path`. The edge of the body.
- `field`: `LiquidGlassField? Function()?`. The body's signed distance field, or null.

- GlassOutline: The outline of a glass body that no `LiquidShape` describes, such as a popover and its arrow as one shape.
- GlassPathBorder: A border whose edge is any path of its box's size: a hand-drawn outline where Flutter takes a [`ShapeBorder`](https://api.flutter.dev/flutter/painting/ShapeBorder-class.html), such as `GlassSurface.outline`.
