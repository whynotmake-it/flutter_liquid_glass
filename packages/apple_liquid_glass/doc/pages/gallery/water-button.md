---
title: Water button
---

# Water button

A glass button that holds water up to a level you set, and ripples only while the level moves.

*Recording: Each tap on the button pours in a third of its height. The surface ripples as it climbs and lies flat once it stops. A tap on the full button drains it.*

The water lies flat until its level moves, and a flat level asks for no frames. The ripple is the
speed of the water: a spring that rushes to the new level makes waves, and they die as it settles.

The look is built from parts. `GlassButtonStyle.builder` replaces the body of a `GlassButton` and
leaves the button itself alone, so it still lifts, leans and glows under a finger as iOS does. The
label is the stock `GlassButtonLabel`, painted over the water with its usual font and padding.

```dart
GlassButton(
  onPressed: () => withSpring(Spring.bouncy, () => tank.target = 1),
  style: GlassButtonStyle(
    builder: (context, details) => WaterBody(details: details, level: tank),
  ),
  child: const Text('Water the bed'),
)
```

`WaterBody` isn't in the package. Copy it from the file at the end of this page. A builder draws the
whole body, so the colors, the padding and the control size of the style no longer count, and
`WaterBody` takes a `controlSize` of its own.

## Worth taking

**Read the speed, too.** A `MotionValue` knows its velocity. The painter turns it into the height of
the ripple, with a cap for a fast spring, so there is no second animation to start and stop:

```dart
final ripple = math.min(level.velocity.abs() * 5, size.height * 0.12);
```

**Give the painter the value.** `super(repaint: level)` repaints the water on each frame of the
spring. The button and its label are not built again.

**Let the glass clip.** `GlassSurface.live` clips its child to the shape it draws, and takes that
shape from the button's own frame. The painter fills a plain box with a wavy top, and the water
follows the capsule even while a finger stretches it:

```dart
GlassSurface.live(
  frame: details.body,
  states: details.statesListenable,
  child: water,
)
```

`example/lib/looks/water_button.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A glass button's body as a tank: water stands in it as high as [level],
/// ripples while it rises, and the button's stock label floats over it.
///
/// A `GlassButtonStyle.builder` hands it the button's [details], so the lift,
/// the lean and the glow stay iOS's.
class const WaterBody({
  required final GlassButtonDetails details,

  /// How full the tank is, 0 to 1.
  required final MotionValue<double> level,
  final GlassControlSize controlSize = GlassControlSize.medium,
  final bool loading = false,
  super.key,
}) extends StatelessWidget {
  static const water = Color(0xFF1E9BF0);

  @override
  Widget build(BuildContext context) => GlassSurface.live(
    frame: details.body,
    states: details.statesListenable,
    child: CustomPaint(
      painter: _WaterPainter(level),
      child: GlassButtonLabel(
        controlSize: controlSize,
        loading: loading,
        foregroundColor: GlassDynamicColor.resolve(GlassColors.label, context),
        child: details.label,
      ),
    ),
  );
}

class _WaterPainter(final MotionValue<double> level) extends CustomPainter {
  this : super(repaint: level);

  @override
  void paint(Canvas canvas, Size size) {
    final full = level.value;
    if (full <= 0.001) return;
    final top = size.height * (1 - full);
    final ripple = math.min(level.velocity.abs() * 5, size.height * 0.12);
    final edge = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width + 4; x += 4) {
      edge.lineTo(x, top + ripple * math.sin(x / 13 + full * 22));
    }
    edge
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      edge,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            WaterBody.water.withValues(alpha: 0.45),
            WaterBody.water.withValues(alpha: 0.85),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_WaterPainter oldDelegate) => level != oldDelegate.level;
}
```

See also: [Button](widgets/button), [MotionValue](motion/values), [Water
tube](gallery/water-tube), [Rain row](gallery/rain-row).
