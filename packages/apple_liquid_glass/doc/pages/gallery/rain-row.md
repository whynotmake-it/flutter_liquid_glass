---
title: Rain row
---

# Rain row

A list row that fills with water for as long as a finger holds it, and drains when the finger leaves.

*Recording: A finger holds the first row of a list. Blue water rises behind its text with a wave on top, stands full while the finger stays, and runs out as it lifts.*

A stock row turns gray under a finger. This one answers with a level: a short press fills it part of
the way, and a hold fills it to the top.

It replaces the smallest thing it can: the body of the row, through `GlassListStyle.builder`. The
title, the detail, the accessories, the edit controls and the separator arrive laid out in one widget,
`GlassListRowBodyDetails.content`, and `RainRow` paints under it. The builder sits in the style, so
one line gives a whole section the water, or a whole app if you put it in the theme:

```dart
GlassListSection(
  style: GlassListSection.styleFrom(
    builder: (context, details) => RainRow(details: details, water: water),
  ),
  children: rows,
)
```

## Worth taking

**Set a target, let the spring own the way there.** The level is a `MotionValue`. When the pressed
state changes, its target becomes 1 or 0. Let go halfway and the water turns around from where it
stands, at the speed it had:

```dart
withSpring(Spring.smooth, () => level.target = held ? 1 : 0);
```

**The level moves the wave too.** The surface is a sine whose phase is the level itself, so it
travels sideways while the water rises and stands still when the row does. No second animation runs,
and a dry row paints nothing:

```dart
final filled = level.value.clamp(0.0, 1.0);
if (filled == 0) return;
final y = top + math.sin(x / 34 + filled * 9) * swell;
```

**The painter repaints, the row does not rebuild.** `level` is the painter's `repaint`, which leaves
the text above it as it was.

`example/lib/looks/rain_row.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A list row that fills with water while a finger holds it and drains as it
/// leaves.
///
/// A `GlassListStyle.builder` hands it the row's [details]; its text, its
/// accessories and its separator stay the list's own.
class const RainRow({
  required final GlassListRowBodyDetails details,
  required final Color water,
  super.key,
}) extends StatefulWidget {
  @override
  State<RainRow> createState() => _RainRowState();
}

class _RainRowState() extends State<RainRow> {
  final _level = MotionValue<double>(0);

  @override
  void didUpdateWidget(RainRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final held = widget.details.states.contains(WidgetState.pressed);
    if (held == (_level.target == 1)) return;
    withSpring(Spring.smooth, () => _level.target = held ? 1 : 0);
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _WaterPainter(_level, widget.water),
    child: widget.details.content,
  );
}

class _WaterPainter(final MotionValue<double> level, final Color water)
    extends CustomPainter {
  this : super(repaint: level);

  @override
  void paint(Canvas canvas, Size size) {
    final filled = level.value.clamp(0.0, 1.0);
    if (filled == 0) return;
    const swell = 5.0;
    final top = size.height - (size.height + 2 * swell) * filled + swell;
    final surface = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width + 8; x += 8) {
      surface.lineTo(
        x,
        math.max(0, top + math.sin(x / 34 + filled * 9) * swell),
      );
    }
    surface
      ..lineTo(size.width + 8, size.height)
      ..close();
    canvas
      ..clipRect(Offset.zero & size)
      ..drawPath(surface, Paint()..color = water);
  }

  @override
  bool shouldRepaint(_WaterPainter oldDelegate) =>
      level != oldDelegate.level || water != oldDelegate.water;
}
```

See also: [List](widgets/list), [Values that move](motion/values),
[Seed packets](gallery/seed-packets), a list with no part of the stock row left.
