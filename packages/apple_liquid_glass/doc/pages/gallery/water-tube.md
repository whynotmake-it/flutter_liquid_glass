---
title: Water tube
---

# Water tube

A progress view as a tube of clear glass that fills with water, whose front swells while it runs.

*Recording: Water runs along a glass tube over desert dunes in three pushes, its rounded front swelling as it goes, until the count below reads 240 of 240 liters. Then the tube drains.*

The front of the water bulges and sinks as it runs, then holds still where it stops. It runs at one
speed, a full tube a second, because `GlassProgressView` moves its bar that way and the water rides
on the same fraction. A change that lands while another still runs adds its own speed to it.

The builder in `GlassProgressViewStyle` is all it takes. The view still owns the value, the
percentage a screen reader hears, and the fade as the bar leaves zero or returns to it.
`WaterTube` draws a `GlassSurface` with `Glass.clear()` and paints inside it, since the default
glass would frost what is behind the empty end.

```dart
GlassProgressView(
  value: liters / 240,
  semanticLabel: 'Water in the trough',
  style: GlassProgressViewStyle(
    builder: (context, details) => WaterTube(details: details),
  ),
)
```

`WaterTube` isn't in the package. Copy it from the file at the end of this page.

## Worth taking

**Tie the bulge to the distance.** It is a sine of how far the water has come, in points. While the
bar moves the sine moves, and at rest there is no ticker to dispose of:

```dart
final swell = math.sin(filled / 9) * 2.5;
```

**Listen to two values with one painter.** The fraction moves the water and the opacity fades it.
The painter merges them, and the widget is built once:

```dart
class Water(final GlassProgressViewDetails details) extends CustomPainter {
  this
    : super(
        repaint: Listenable.merge([details.fraction, details.opacity]),
      );

  @override
  void paint(Canvas canvas, Size size) {}

  @override
  bool shouldRepaint(Water oldDelegate) => details != oldDelegate.details;
}
```

**Let the water uncover the bubbles.** Six circles sit at fixed places along the tube. Each is drawn
once the front has passed it, so they seem to arrive with the water.

`example/lib/looks/water_tube.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A progress view as a tube of glass that fills with water, whose front
/// swells as it runs.
///
/// A `GlassProgressViewStyle.builder` hands it the view's [details], whose
/// fraction moves as iOS's bar does.
class const WaterTube({
  required final GlassProgressViewDetails details,
  final double height = 26,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: height,
    child: GlassSurface(
      glass: const Glass.clear(),
      child: CustomPaint(painter: _WaterPainter(details)),
    ),
  );
}

class _WaterPainter(final GlassProgressViewDetails details)
    extends CustomPainter {
  this
    : super(
        repaint: Listenable.merge([details.fraction, details.opacity]),
      );

  static const _bubbles = [0.12, 0.31, 0.44, 0.63, 0.78, 0.92];

  @override
  void paint(Canvas canvas, Size size) {
    final opacity = details.opacity.value.clamp(0.0, 1.0);
    final filled = details.fraction.value.clamp(0.0, 1.0) * size.width;
    if (opacity == 0 || filled < 0.5) return;
    if (details.direction == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final bounds = Offset.zero & size;
    final swell = math.sin(filled / 9) * 2.5;
    final front = math.min(size.height / 2, filled / 2);
    final water = Path()
      ..lineTo(filled - front, 0)
      ..quadraticBezierTo(
        filled + front / 2 + swell,
        size.height / 2,
        filled - front,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..clipRSuperellipse(
        RSuperellipse.fromRectAndRadius(
          bounds,
          Radius.circular(size.height / 2),
        ),
      )
      ..drawPath(
        water,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF5CC8FF).withValues(alpha: opacity),
              const Color(0xFF0A78E0).withValues(alpha: opacity),
            ],
          ).createShader(bounds),
      );
    final bubble = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.5 * opacity);
    for (final (index, at) in _bubbles.indexed) {
      final x = at * size.width;
      if (x > filled - front) break;
      canvas.drawCircle(
        Offset(x, size.height * (index.isEven ? 0.34 : 0.62)),
        index.isEven ? 1.6 : 2.4,
        bubble,
      );
    }
  }

  @override
  bool shouldRepaint(_WaterPainter oldDelegate) =>
      details != oldDelegate.details;
}
```

See also: [Progress and activity](widgets/progress), [GlassSurface](glass/surface), [Water
button](gallery/water-button).
