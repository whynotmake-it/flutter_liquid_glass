---
title: Leaf dots
---

# Leaf dots

A page control whose dots are buds, with the current page's bud open into a green leaf.

*Recording: Photos of walks turn under a finger while the open leaf in the row below moves from bud to bud. Then the finger slides along the buds themselves and the photos follow.*

This is the shortest look in the gallery: one path, drawn once for each page. The bud and the leaf
are the same shape. The open one is larger, turned by 36 degrees and green.

There is no widget for a dot here, and no row to lay out. `RawGlassPageControl` hands its builder a
pose, with a box for each indicator where iOS's motion puts it, and `LeafDots` paints into those
boxes. The core keeps what is hard to rebuild: a finger that rests on the dots and then scrubs along
them, the haptic at each page, the arrow keys, and the 44 point target around a row 26 points tall.
A tap turns one page, toward the side of the open leaf it lands on, as on iOS. It never jumps to the
bud under the finger.

```dart
RawGlassPageControl(
  count: walks.length,
  page: page,
  semanticLabel: 'Walk',
  onChanged: turnTo,
  builder: (context, details) => LeafDots(details: details, color: green),
)
```

`LeafDots` isn't in the package. Copy it from the file at the end of this page.
`GlassPageControlStyle` takes the same builder, for an app that wants leaves in its theme.

## Worth taking

**Draw from the pose.** The painter repaints on `details.pose`, and everything it needs comes in
that one value. Where the control runs right to left or down a side, the boxes already stand there:

```dart
final open = index == pose.page ? 1.0 : pose.fills[index];
canvas.translate(box.center.dx, box.center.dy);
```

**One number opens the leaf.** Turn, size and color all follow `open`. The stock dots swap in one
frame, and so does the leaf. Give the control a `progress` and the page you left fades through
`fills`; the same line then closes its leaf slowly.

```dart
canvas
  ..rotate(math.pi / 5 * open)
  ..scale(bud * (1 + open * 1.1));
```

**Keep the path.** It is a static of unit size. The canvas moves and scales it, so no frame builds a
new one.

`example/lib/looks/leaf_dots.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// The dots of a page control as buds, the current page's open into a leaf.
///
/// Drawn from the pose `RawGlassPageControl` hands its builder: where each
/// indicator stands and how far it is filled.
class const LeafDots({
  required final GlassPageControlDetails details,
  required final Color color,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _LeafPainter(details, color));
}

class _LeafPainter(final GlassPageControlDetails details, final Color color)
    extends CustomPainter {
  this : super(repaint: details.pose);

  static final _leaf = Path()
    ..moveTo(0, 1)
    ..cubicTo(-1.1, 0.3, -0.7, -0.6, 0, -1.2)
    ..cubicTo(0.7, -0.6, 1.1, 0.3, 0, 1)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final pose = details.pose.value;
    for (final (index, box) in pose.indicators.indexed) {
      final open = index == pose.page ? 1.0 : pose.fills[index];
      final paint = Paint()
        ..color = Color.lerp(const Color(0x80FFFFFF), color, open)!;
      final bud = box.shortestSide * 0.42;
      canvas
        ..save()
        ..translate(box.center.dx, box.center.dy)
        ..rotate(math.pi / 5 * open)
        ..scale(bud * (1 + open * 1.1))
        ..drawPath(_leaf, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_LeafPainter oldDelegate) =>
      details.pose != oldDelegate.details.pose || color != oldDelegate.color;
}
```

See also: [Page control](widgets/page-control), [Raw controls](widgets/raw), [Breathing
leaves](gallery/breathing-leaves).
