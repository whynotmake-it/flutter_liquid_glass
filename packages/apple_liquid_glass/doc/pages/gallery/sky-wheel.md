---
title: Sky wheel
---

# Sky wheel

An hour picker where every row wears the sky of its hour, under a lens of clear glass.

*Recording: A wheel of hours turns from seven in the morning to nine and back. Each row is a strip of sky, orange at dawn and blue by day, and a clear lens bends the row that rests in the middle.*

Set an alarm on this wheel and you can see how dark it will be. Each row starts in the color of its
own hour and ends in the color of the next, so the column is one long day cut into strips.

A `GlassPicker` keeps its rows 32 points apart and marks the chosen one with a band. These rows stand
54 points apart and the mark is glass, so the look is built on `RawGlassWheel`. The core puts any row
you give it on iOS's cylinder, lets it glide and brings it to rest. It also ticks at each hour and
calls `onChanged` once, when the wheel has stopped. The wheel runs on past midnight, since `looping`
is on unless you turn it off.

`SkyWheel` isn't in the package. Copy it from the file at the end of this page.

## Worth taking

**Split a gradient across the rows.** The row knows only its hour. Asking for the sky at `hour` and
at `hour + 1` makes each strip end in the color the next one begins with:

```dart
LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [skyAt(hour.toDouble()), skyAt(hour + 1)],
)
```

**Name the rows.** While `rowsKey` stays equal, a rebuild of the page or a new value builds no row
again. These rows never change, so any constant will do:

```dart
rowsKey: 'sky',
```

**Let the lens stick out.** `selectionBuilder` draws over the chosen row, in a box of the row's
size. An `OverflowBox` makes the glass larger than that box, so its rim lands on the neighbors and
has something to bend:

```dart
selectionBuilder: (context, details) => const IgnorePointer(
  child: OverflowBox(
    maxWidth: 204,
    maxHeight: 64,
    child: GlassSurface(glass: Glass.clear(), child: SizedBox.expand()),
  ),
),
```

`example/lib/looks/sky_wheel.dart`

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// An hour of the day on a wheel: each row wears the sky of its hour, and a
/// lens of clear glass lies over the chosen one.
///
/// Drawn on `RawGlassWheel`, whose core turns, glides and lands the rows;
/// the lens is its selection builder.
class const SkyWheel({
  required final int hour,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  final double height = 216,
  super.key,
}) extends StatelessWidget {
  static const _skies = [
    (0.0, Color(0xFF10163A)),
    (5.0, Color(0xFF3A3470)),
    (7.0, Color(0xFFF08A6A)),
    (10.0, Color(0xFF58B4F5)),
    (16.0, Color(0xFF2F93F5)),
    (19.0, Color(0xFFF07A50)),
    (21.0, Color(0xFF4A3A80)),
    (24.0, Color(0xFF10163A)),
  ];

  static Color _skyAt(double hour) {
    for (var i = 1; i < _skies.length; i++) {
      final (to, next) = _skies[i];
      if (hour > to) continue;
      final (from, sky) = _skies[i - 1];
      return Color.lerp(sky, next, (hour - from) / (to - from))!;
    }
    return _skies.last.$2;
  }

  static String _name(int hour) => '${'$hour'.padLeft(2, '0')}:00';

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 190,
    height: height,
    child: RawGlassWheel(
      count: 24,
      value: hour,
      cylinder: GlassPickerCylinder(height: height, row: 54),
      semanticLabel: semanticLabel,
      rowLabel: _name,
      rowsKey: 'sky',
      onChanged: onChanged,
      rowBuilder: (context, hour) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_skyAt(hour.toDouble()), _skyAt(hour + 1)],
            ),
            borderRadius: BorderRadius.circular(21),
          ),
          child: Center(
            child: Text(
              _name(hour),
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                color: Color(0xFFFFFFFF),
                fontSize: 21,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
      selectionBuilder: (context, details) => const IgnorePointer(
        child: OverflowBox(
          maxWidth: 204,
          maxHeight: 64,
          child: GlassSurface(
            glass: Glass.clear(),
            child: SizedBox.expand(),
          ),
        ),
      ),
    ),
  );
}
```

See also: [Picker](widgets/picker), [Date and time pickers](widgets/date-picker), [Day
track](gallery/day-track), [Moon calendar](gallery/moon-day).
