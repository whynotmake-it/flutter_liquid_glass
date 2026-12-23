---
title: Breathing leaves
---

# Breathing leaves

An activity indicator of three leaves that swell one after another, inside a button that is thinking.

*Recording: A dark green button asks to name a flower. Tapped, its label gives way to three pale leaves that swell in turn, and then to the answer, Ranunculus.*

The leaves move in steps, twenty a second. iOS's spinner goes through sixteen images in 0.8 seconds,
and these leaves take the same ones, so on a 120 Hz screen they repaint as rarely as the spinner
does.

They replace the spokes through `GlassActivityIndicatorStyle.builder`. Since the style is a value, a
theme can put them into every indicator of an app at once, the one in a loading `GlassButton`
included. Build that theme once, outside `build`, since a new closure reads as a new style. Starting,
stopping and the words for a screen reader stay with `GlassActivityIndicator`.

```dart
GlassActivityIndicator(
  size: GlassActivityIndicatorSize.large,
  semanticLabel: 'Looking for its name',
  style: GlassActivityIndicatorStyle(
    builder: (context, details) =>
        BreathingLeaves(details: details, colors: leaves),
  ),
)
```

`BreathingLeaves` isn't in the package. Copy it from the file at the end of this page.

## Worth taking

**Turn a step into a breath.** `details.image` counts from 0 to 15. Divided by the number of images
it is a turn, and each leaf reads the same turn a third later than the one before. A cosine makes it
swell and sink with no seam where the count starts over. `ActivityMotion` comes from
`package:apple_liquid_glass/motion_laws.dart`:

```dart
final turn = image.value / ActivityMotion.images;
final phase = turn - index / colors.length;
final breath = 0.5 + 0.5 * math.cos(phase * 2 * math.pi);
```

**Hold the place.** A stopped indicator reports `details.shown` as `false`. The leaves are gone,
their box stays, and the row around them does not jump:

```dart
SizedBox(
  width: height * 1.7,
  height: height,
  child: details.shown ? leavesPaint : null,
)
```

**Any number of leaves.** The step between them, their tilt and their delay all come from
`colors.length`. Pass five colors and five leaves share the width.

`example/lib/looks/breathing_leaves.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Three leaves that swell one after another while a task runs.
///
/// A `GlassActivityIndicatorStyle.builder` hands it the indicator's
/// [details], whose image turns as iOS's spokes do.
class const BreathingLeaves({
  required final GlassActivityIndicatorDetails details,
  required final List<Color> colors,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final height = details.size.extent;
    return SizedBox(
      width: height * 1.7,
      height: height,
      child: details.shown
          ? CustomPaint(painter: _LeavesPainter(details.image, colors))
          : null,
    );
  }
}

class _LeavesPainter(
  final ValueListenable<int> image,
  final List<Color> colors,
) extends CustomPainter {
  this : super(repaint: image);

  static final _leaf = Path()
    ..moveTo(0, 1)
    ..cubicTo(-1, 0.4, -0.8, -0.5, 0, -1)
    ..cubicTo(0.8, -0.5, 1, 0.4, 0, 1)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / colors.length;
    final turn = image.value / ActivityMotion.images;
    for (final (index, color) in colors.indexed) {
      final phase = turn - index / colors.length;
      final breath = 0.5 + 0.5 * math.cos(phase * 2 * math.pi);
      canvas
        ..save()
        ..translate(step * (index + 0.5), size.height / 2)
        ..rotate((index - (colors.length - 1) / 2) * 0.42)
        ..scale(size.height * (0.27 + 0.2 * breath))
        ..drawPath(
          _leaf,
          Paint()..color = color.withValues(alpha: 0.4 + 0.6 * breath),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_LeavesPainter oldDelegate) =>
      image != oldDelegate.image || colors != oldDelegate.colors;
}
```

See also: [Progress and activity](widgets/progress), [Theme](guide/theme), [Leaf
dots](gallery/leaf-dots), [Sprout refresh](gallery/sprout-refresh).
