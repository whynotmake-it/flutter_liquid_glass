---
title: Sky track
---

# Sky track

A switch whose track is a sky, stars while it is off, the sun up while it is on, and dusk in between.

*Recording: A finger drags the thumb of a switch slowly across. The stars on its track fade, the sky goes through a violet dusk, and the sun rises on a blue day.*

Switch it on and the day breaks: the stars go out, the sky passes through dusk, the sun comes up.
The track has no animation of its own. It runs on the spring that turns a stock track green, so it
sets off when the switch changes sides and plays to the end wherever your finger stops. In a drag
that is about 25 points in. Night falls faster than day breaks, as the green on iOS does.

Of the stock switch only the track is gone. `GlassSwitchStyle.builder` stacks `SkyTrack` where a
`GlassSwitchTrack` would be and puts iOS's own `GlassSwitchThumb` back on top. Lifted, that thumb is
a lens, and it bends the stars it passes over.

```dart
GlassSwitchStyle(
  builder: (context, details) => Stack(
    children: [
      Positioned.fill(child: SkyTrack(details: details)),
      Positioned.fill(child: GlassSwitchThumb(details: details)),
    ],
  ),
)
```

`SkyTrack` isn't in the package. Copy it from the file at the end of this page.

## Worth taking

**Write the picture as a function of progress.** The painter repaints on `details.progress` and
works out everything from that one number. The stars fade faster than the sky brightens because
their opacity is squared:

```dart
final stars = math.pow(1 - t, 2).toDouble();
final sun = Offset(high * 0.62, high * (1.5 - t));
```

For a sky that follows the finger, work the number out from `details.thumb`, the frame of the thumb,
as [Day track](gallery/day-track) does from its lens.

**Measure in track heights.** Each star is kept as a share of the height, so the same sky fits a
switch of any size.

**Mirror the canvas once.** In a right-to-left language the thumb travels the other way. Two calls
at the top turn the whole sky with it, and nothing below them has to know:

```dart
if (mirrored) {
  canvas
    ..translate(size.width, 0)
    ..scale(-1, 1);
}
```

`example/lib/looks/sky_track.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/raw.dart';
import 'package:flutter/widgets.dart';

/// A switch's track as a sky: stars at night while it is off, the sun up
/// while it is on, and dusk between them as the thumb travels.
///
/// It stands where a `GlassSwitchTrack` would in a switch's builder, under
/// iOS's own `GlassSwitchThumb`, which bends the sky it is lifted over.
class const SkyTrack({
  required final GlassSwitchDetails details,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SkyPainter(
      details.progress,
      mirrored: Directionality.of(context) == TextDirection.rtl,
    ),
    child: const SizedBox.expand(),
  );
}

class _SkyPainter(
  final MotionSelection<double> progress, {
  required final bool mirrored,
}) extends CustomPainter {
  this : super(repaint: progress);

  static const _night = (Color(0xFF0B1030), Color(0xFF35407E));
  static const _dusk = (Color(0xFF5C3F8F), Color(0xFFFF9E6B));
  static const _day = (Color(0xFF2F93F5), Color(0xFFA9DBFF));

  // Each star, as (across, down, radius) of the track's height.
  static const _stars = [
    (1.28, 0.34, 0.036),
    (1.50, 0.66, 0.028),
    (1.66, 0.27, 0.030),
    (1.86, 0.52, 0.042),
    (2.03, 0.25, 0.024),
    (1.74, 0.76, 0.022),
  ];

  static (Color, Color) _sky(double t) {
    final (from, to, part) = t < 0.5
        ? (_night, _dusk, t * 2)
        : (_dusk, _day, t * 2 - 1);
    return (
      Color.lerp(from.$1, to.$1, part)!,
      Color.lerp(from.$2, to.$2, part)!,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value.clamp(0.0, 1.0);
    final rect = Offset.zero & size;
    final high = size.height;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(rect, Radius.circular(high / 2)));
    if (mirrored) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final (zenith, horizon) = _sky(t);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [zenith, horizon],
        ).createShader(rect),
    );
    final star = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(
        alpha: math.pow(1 - t, 2).toDouble(),
      );
    for (final (across, down, radius) in _stars) {
      canvas.drawCircle(
        Offset(across * high, down * high - t * high * 0.4),
        radius * high,
        star,
      );
    }
    final sun = Offset(high * 0.62, high * (1.5 - t));
    canvas
      ..drawCircle(
        sun,
        high * 0.62,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0x99FFF1B8), Color(0x00FFF1B8)],
          ).createShader(Rect.fromCircle(center: sun, radius: high * 0.62)),
      )
      ..drawCircle(sun, high * 0.24, Paint()..color = const Color(0xFFFFE680))
      ..restore();
  }

  @override
  bool shouldRepaint(_SkyPainter oldDelegate) =>
      progress != oldDelegate.progress || mirrored != oldDelegate.mirrored;
}
```

See also: [Switch](widgets/switch), [Lamp switch](gallery/lamp-switch), [Day
track](gallery/day-track).
