---
title: Moon calendar
---

# Moon calendar

A date picker with the moon of each night over its day, for gardeners who sow by it.

*Recording: A glass calendar for June 2026 shows a small moon over every date, full on the first and the last day and dark in the middle of the month. Tapping a day moves the green tile and names its phase and the work it is good for.*

Thirty small moons, and no picture among them. Each is worked out from its date and drawn with two
curves.

A calendar is a lot to rebuild: pages that turn, a header that opens into wheels, arrow keys, what a
screen reader says about each day. `GlassDatePickerStyle.dayBuilder` leaves all of it in place and
asks for one cell. The days stand in a row as wide as they are drawn, so give the cell its
`day.size` and the columns stay under their weekdays:

```dart
GlassDatePickerStyle(
  accentColor: moss,
  dayBuilder: (context, day) => SizedBox.fromSize(
    size: day.size,
    child: MoonDay(day: day, accent: moss),
  ),
)
```

`MoonDay` isn't in the package. Copy it from the file at the end of this page.

## Worth taking

**Compute the moon.** Count the days since a new moon you know and divide by the length of a month.
The remainder is the phase, close enough for a picture 14 points wide:

```dart
double phaseOf(DateTime date) {
  final noon = DateTime.utc(date.year, date.month, date.day, 12);
  return noon.difference(newMoon).inMinutes / (24 * 60 * month) % 1;
}
```

**Draw one half, then mirror it.** The lit part is half a disc closed by half an ellipse, whose
width is the cosine of the phase. A waning moon is the same path with the canvas turned over:

```dart
final edge = radius * math.cos(2 * math.pi * phase);
canvas.scale(phase < 0.5 ? 1 : -1, 1);
```

**Take the states as fields.** The details say whether the day is `selected`, `today` or `enabled`,
and the cell is a `StatelessWidget` that reads them. No frame of a page turn builds a day. The month
is built again when one of those changes or when `dayBuilder` is a new function, so for a page that
rebuilds often keep the style in a field.

`example/lib/looks/moon_day.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A day of a calendar under its moon, for gardeners who sow by it.
///
/// A `GlassDatePickerStyle.dayBuilder` hands it each [day]; the calendar
/// keeps its paging, its keys and what a screen reader hears.
class const MoonDay({
  required final GlassDatePickerDayDetails day,
  required final Color accent,
  super.key,
}) extends StatelessWidget {
  static final _newMoon = DateTime.utc(2000, 1, 6, 18, 14);
  static const _month = 29.530588853;

  /// How far [date]'s moon has come from new to new, 0 to 1.
  static double phaseOf(DateTime date) {
    final noon = DateTime.utc(date.year, date.month, date.day, 12);
    return noon.difference(_newMoon).inMinutes / (24 * 60 * _month) % 1;
  }

  @override
  Widget build(BuildContext context) {
    final label = GlassDynamicColor.resolve(GlassColors.label, context);
    final ink = day.selected
        ? const Color(0xFFFFFFFF)
        : day.today
        ? accent
        : label;
    return Opacity(
      opacity: day.enabled ? 1 : 0.3,
      child: Center(
        child: SizedBox(
          width: 40,
          height: math.min(40, day.size.height),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: day.selected ? accent : null,
              borderRadius: const BorderRadius.all(Radius.circular(14)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 2,
              children: [
                CustomPaint(
                  size: const Size.square(14),
                  painter: _MoonPainter(
                    phaseOf(day.date),
                    day.selected ? ink : const Color(0xFFE9B949),
                    ink.withValues(alpha: 0.2),
                  ),
                ),
                Text(
                  '${day.date.day}',
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    color: ink,
                    fontSize: 13,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MoonPainter(
  final double phase,
  final Color lit,
  final Color dark,
) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2;
    final disc = Rect.fromCircle(center: Offset.zero, radius: radius);
    final edge = radius * math.cos(2 * math.pi * phase);
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..drawOval(disc, Paint()..color = dark)
      ..scale(phase < 0.5 ? 1 : -1, 1)
      ..drawPath(
        Path()
          ..addArc(disc, -math.pi / 2, math.pi)
          ..arcTo(
            Rect.fromCenter(
              center: Offset.zero,
              width: math.max(2 * edge.abs(), 0.01),
              height: 2 * radius,
            ),
            math.pi / 2,
            edge > 0 ? -math.pi : math.pi,
            false,
          )
          ..close(),
        Paint()..color = lit,
      );
  }

  @override
  bool shouldRepaint(_MoonPainter oldDelegate) =>
      phase != oldDelegate.phase ||
      lit != oldDelegate.lit ||
      dark != oldDelegate.dark;
}
```

See also: [Date and time pickers](widgets/date-picker), [Sky wheel](gallery/sky-wheel), [Seed
packets](gallery/seed-packets).
