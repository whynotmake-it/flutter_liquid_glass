---
title: Outlines of any form
names: LiquidGlassBody, LiquidGlassField
---

# Outlines of any form

Glass in the shape of any path, with holes and corners, and outlines you compute yourself for glass that changes form every frame.

*Recording: A finger drags a map pin of glass, a drop with a round hole in it, over a photo of a city.*

```dart
class const Pin({super.key}) extends StatelessWidget {
  static final _shoulder = math.acos(92 / 160);

  static final _outline = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(100, 268)
    ..arcTo(
      Rect.fromCircle(center: const Offset(100, 108), radius: 92),
      math.pi / 2 + _shoulder,
      2 * math.pi - 2 * _shoulder,
      false,
    )
    ..close()
    ..addOval(Rect.fromCircle(center: const Offset(100, 108), radius: 34));

  static final _field = LiquidGlassField.fromPath(_outline);

  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    field: _field,
    child: const LiquidGlass(
      shape: LiquidRoundedRectangle(radius: 0),
      child: SizedBox(width: 200, height: 276),
    ),
  );
}
```

A `LiquidGlassField` describes one body of glass of any outline: for every point near it, how far the
edge is and which way it faces. Give it to `LiquidGlassLayer.field`, and the layer draws that body in
place of the outlines of its shapes.

## Draw a path

`LiquidGlassField.fromPath` computes the field of any `Path`:

*Recording: A star, a jagged seal, a ring and a heart of glass over a rocky coast.*

```dart
static final _star = _spikes(points: 5, inner: 0.52);
static final _seal = _spikes(points: 14, inner: 0.86);

static final _ring = Path()
  ..fillType = PathFillType.evenOdd
  ..addOval(const Rect.fromLTWH(8, 8, 164, 164))
  ..addOval(const Rect.fromLTWH(56, 56, 68, 68));

static final _heart = Path()
  ..moveTo(90, 166)
  ..cubicTo(-46, 84, 34, -30, 90, 44)
  ..cubicTo(146, -30, 226, 84, 90, 166)
  ..close();
```

- **Contours.** The fill type of the path decides what is inside. With `PathFillType.evenOdd` a
  second contour is a hole. Contours that overlap in the default fill make one body, with no edge
  where they cross.
- **Open contours** are closed, as when you fill them.
- **A path that encloses nothing**, such as an empty one or a single line, throws an `ArgumentError`.

The path is in the coordinates of the layer. Start it at the layer's top left corner and let the
widgets around the layer place it.

## Give the body a shape

The layer still needs a `LiquidGlass`. It takes no part in the outline, but gives the body its tint
and the box it is drawn in, which has to contain the body. A plain rectangle does:

```dart
const LiquidGlass(
  shape: LiquidRoundedRectangle(radius: 0),
  child: SizedBox.square(dimension: 180),
)
```

The child is clipped to this rectangle and not to the path. Clip content that reaches the edge with
a `ClipPath` of your own.

Several shapes under one field color their parts of the body, at most 16 of them. The first that
casts a shadow casts the shadow of the whole body. A layer draws one field, so a second body takes a
second layer.

## Set the thickness

The bend of glass depends on how thick the body is across. `fromPath` measures the largest circle
that fits inside and takes its diameter, everywhere in the body. `thickness` sets another one:

*Recording: Four glass flowers over ruled paper. The thicker the glass, the wider the band along its edge that bends the lines.*

The same flower with four thicknesses. Left null, it is the diameter of the largest circle inside, here about 100.

```dart
static final _fields = [
  for (final thickness in const [15.0, 35.0, 60.0, null])
    LiquidGlassField.fromPath(_flower, thickness: thickness),
];
```

Lower it for a body that is thick in one place and thin in most, such as a speech bubble with a tail.

## Compute it once

`fromPath` takes about 6 ms in a debug build for a rounded body of 300 by 200, and the first field of
an app about 20. Keep the result in a `static final` or in your `State`, and compute it again only
when the path changes.

`step` is the distance between two samples, 2 pixels by default. A larger step costs less and rounds
sharp corners more. Moving the layer costs nothing here, since the field moves with it.

## Change the outline every frame

For glass that changes form as it moves, fill the field yourself. If you can write down the distance
to your edge, a coarse grid is enough, because the shader interpolates between the samples:

*Recording: A blob of glass over flowers turns slowly, its three bulges running around its edge.*

```dart
static LiquidGlassField _blob(double phase) {
  const center = Offset(130, 130);
  const step = 4.0;
  const nodes = 66;
  double radius(double angle) => 100 + 16 * math.sin(3 * angle + phase);
  double distance(Offset at) => at.distance - radius(at.direction);

  final samples = Float32List(nodes * nodes * 4);
  for (var node = 0; node < nodes * nodes; node++) {
    final at = Offset((node % nodes) * step, (node ~/ nodes) * step) - center;
    samples
      ..[node * 4] = distance(at)
      ..[node * 4 + 1] =
          (distance(at.translate(1, 0)) - distance(at.translate(-1, 0))) / 2
      ..[node * 4 + 2] =
          (distance(at.translate(0, 1)) - distance(at.translate(0, -1))) / 2
      ..[node * 4 + 3] = 100;
  }
  return LiquidGlassField(
    samples: samples,
    columns: nodes,
    rows: nodes,
    origin: Offset.zero,
    step: step,
    edge: Path()
      ..addPolygon([
        for (var angle = 0.0; angle < 2 * math.pi; angle += math.pi / 90)
          center + Offset.fromDirection(angle, radius(angle)),
      ], true),
  );
}
```

Each node of the grid holds four numbers in `samples`:

1. the distance to the edge in logical pixels, negative inside;
2. how fast that distance grows along x,
3. and along y;
4. half the thickness of the body there.

Keep to these rules:

- The grid covers the body with a margin of at least two nodes on every side.
- `edge` is the same outline as a `Path`. The layer casts the shadow and clips fake glass by it.
- A field is compared by the identity of its `samples` and `edge`. Make a new list for a new outline,
  and don't write into one the layer already has.
- Leave the two slopes as they are and don't scale them to a length of 1. Where they are shorter, as
  in the neck between two joined drops, the glass bends less, as it should.
- Corners of the built-in shapes turn their light on a slightly larger radius than their outline has.
  If you fuse rounded boxes into a field, scale the radius behind your slopes by
  `LiquidGlassField.opticalCornerScale` to match them.

Hand the field over in a `LiquidGlassLayerFrame`, as the demo does, and no widget rebuilds.

## Cast a shadow from an outline

The layer casts the shadows of its glass. If you paint a body on your own, for example a flat stand-in
for the glass, `LiquidGlassSilhouette` paints the same shadows for it. Make one from a shape in a rect
or from a path:

```dart
class BubblePainter(final Path bubble) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    LiquidGlassSilhouette.path(bubble)
      ..paintShadows(canvas, const [
        LiquidGlassShadow(
          color: Color(0x33000000),
          offset: Offset(0, 8),
          blurRadius: 24,
        ),
      ])
      ..fill(canvas, Paint()..color = const Color(0xCCFFFFFF));
  }

  @override
  bool shouldRepaint(BubblePainter oldDelegate) => bubble != oldDelegate.bubble;
}
```

`paintShadows` leaves the inside of the body clear, so a translucent fill does not show its own shadow.
A path casts without the shadow's spread. `visibility` fades the shadow along with the body.

## Follow a body that moves

A live shape can be drawn away from the box it was laid out in: moved by the `rect` of its frame, and
stretched by its scales. `LiquidGlassShapeFrame.bodyIn` returns the `LiquidGlassBody` for a box size,
so that what you paint over the glass lands on it:

*Recording: A finger stretches a glass capsule sideways. A blue outline follows its edge.*

```dart
class _Ring(final ValueNotifier<LiquidGlassShapeFrame> frame)
    extends CustomPainter {
  this : super(repaint: frame);

  @override
  void paint(Canvas canvas, Size size) {
    final body = frame.value.bodyIn(size);
    final outline = frame.value.shape.getOuterPath(body.bounds.inflate(6));
    final toBox = body.toBox;
    canvas.drawPath(
      toBox == null ? outline : outline.transform(toBox.storage),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF0A84FF),
    );
  }

  @override
  bool shouldRepaint(_Ring oldDelegate) => frame != oldDelegate.frame;
}
```

- `drawnRect` is where the glass is seen, scale included. `rect` is the same before the scale.
- `toBox` is the transform from the body's own coordinates to the box, for painting that should stretch
  with the glass, or null where they are the same. `bounds` is the body in those coordinates.
- `childToBox` is the transform its child is drawn with. The child keeps the size of the box and stays
  centered on the body, `childOffset` from its corner.

You can also make a `LiquidGlassBody` yourself, to lay something out as if glass were there.

## Reference

### LiquidGlassField.fromPath

- `path`: `Path`
- `step`: `double`, by default `2`. The distance between neighboring nodes, in logical pixels.
- `thickness`: `double?`

### LiquidGlassField

- `samples`: `Float32List`. Four values per node, row-major: at least `columns * rows * 4`.
- `columns`: `int`. The number of nodes along x.
- `rows`: `int`. The number of nodes along y.
- `origin`: `Offset`. The position of node (0, 0) in the layer's logical coordinates.
- `step`: `double`. The distance between neighboring nodes, in logical pixels.
- `edge`: `Path`. The body's edge, in the layer's logical coordinates like the nodes: the outline the samples measure, as a path.

### LiquidGlassBody

- `boxSize`: `Size`. The size of the box the glass was laid out in.
- `rect`: `Rect?`. The body before its scale, in the box's coordinates.
- `scaleX`: `double`, by default `1`. The body's horizontal scale about its center.
- `scaleY`: `double`, by default `1`. The body's vertical scale about its center.

- `boxSize`: `Size`. The size of the box the glass was laid out in.
- `rect`: `Rect`. The body before its scale, in the box's coordinates.
- `scaleX`: `double`. The body's horizontal scale about its center.
- `scaleY`: `double`. The body's vertical scale about its center.
- `size`: `Size`. The body's size in its own coordinates.
- `bounds`: `Rect`. The body in its own coordinates.
- `drawnRect`: `Rect`. Where the body is seen in the box: `rect` scaled about its center.
- `toBox`: `Matrix4?`. From the body's coordinates to the box's, or null where they are the same, so that a body drawn in place pushes no transform.
- `childOffset`: `Offset`. Where the child, laid out at the box's size, lies in the body's coordinates: centered on the body.
- `childToBox`: `Matrix4?`. From the coordinates the child was laid out in to the box's, or null where the child is drawn in place.

- LiquidGlassBody: Where glass draws its body in the box it was laid out in: `rect` scaled by `scaleX` and `scaleY` about its center.
- LiquidGlassField: The signed distance field of one glass body whose outline its owner has already fused, sampled on a square grid.
