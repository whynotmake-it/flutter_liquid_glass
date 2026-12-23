---
title: Pond sheet
---

# Pond sheet

A glass sheet with water at its foot. The waves run as you drag it, and the handle is a leaf that turns over from detent to detent.

*Recording: A sheet stands halfway up a page, under a photo of a mountain lake, with blue waves at its foot and a green leaf for a handle. A finger pulls it up: the waves run, then sink away as the sheet fills, and the leaf turns over. A pull down brings them back.*

Pull the sheet up and two layers of water run along its lower edge. At the top the sheet docks to
the screen, turns from glass to a solid page, and the pond is gone. Pull it down and it is back.

There is no widget here. `pondSheet` is one `GlassSheetStyle` value with two builders. Hand it to
`showGlassSheet`, or put it in the theme and every sheet of the app gets its pond:

```dart
GlassScope(
  theme: GlassThemeData(styles: [pondSheet]),
  child: app,
)
```

## Worth taking

**Paint over the stock background.** `GlassSheetBackground` knows how to be glass while the sheet
floats and a page once it docks. The pond is a painter stacked on top of it, cut to the same shape by
the sheet.

**The finger is the clock.** The phase of the waves is the height of the sheet. The water runs while
the height changes, faster under a faster finger, and lies still with it. A sheet at rest draws no
new frames:

```dart
final height = details.frame.value.rect!.height;
final y = top + math.sin(x / 46 + height / 40 + shift) * 9;
```

**Leave with the glass.** `details.fill` runs from 0 to 1 as the sheet docks. The water uses what is
left of it for its opacity, so it never stands on a solid page:

```dart
final alpha = 0.22 * (1 - details.fill.value);
```

**A handle is a picture in a band.** The sheet keeps the 44 point target, the semantics and the tap
that steps through the detents. `GlassSheetStyle.dragHandleBuilder` fills the inside, and
`detents.indexOf(detent)` is all the leaf needs to know which way up it goes.

The leaf is `leafPath` from `leaf_gauge.dart`, which you find in [Greenhouse](gallery/greenhouse). Take
it along, or draw a handle of your own.

`example/lib/looks/pond_sheet.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/greenhouse/leaf_gauge.dart';
import 'package:flutter/widgets.dart';

/// A sheet with water standing in it: a pond at its foot whose waves run as
/// the sheet is dragged, and a leaf for a handle that turns from detent to
/// detent.
///
/// The background keeps `GlassSheetBackground`, so the sheet stays glass while
/// it floats and fills as it docks; the handle keeps the sheet's band, which
/// takes the touches.
final pondSheet = GlassSheetStyle(
  backgroundBuilder: (context, details) => Stack(
    fit: StackFit.expand,
    children: [
      GlassSheetBackground(details: details),
      CustomPaint(painter: _PondPainter(details)),
    ],
  ),
  dragHandleBuilder: (context, details) {
    final at = details.detents.indexOf(details.detent);
    return AnimatedRotation(
      turns: at / 2,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutBack,
      child: const CustomPaint(size: Size(26, 24), painter: _LeafPainter()),
    );
  },
);

class const _LeafPainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawPath(leafPath(size), Paint()..color = const Color(0xFF2FA866));

  @override
  bool shouldRepaint(_LeafPainter oldDelegate) => false;
}

class _PondPainter(final GlassSheetBackgroundDetails details)
    extends CustomPainter {
  this : super(repaint: details.frame);

  @override
  void paint(Canvas canvas, Size size) {
    final height = details.frame.value.rect?.height ?? size.height;
    for (final (depth, shift, alpha) in const [
      (110.0, 0.0, 0.16),
      (84.0, 2.1, 0.22),
    ]) {
      final top = size.height - depth;
      final water = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width + 8; x += 8) {
        water.lineTo(x, top + math.sin(x / 46 + height / 40 + shift) * 9);
      }
      water
        ..lineTo(size.width + 8, size.height)
        ..close();
      canvas.drawPath(
        water,
        Paint()
          ..color = const Color(0xFF1E9BF0).withValues(
            alpha: alpha * (1 - details.fill.value),
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_PondPainter oldDelegate) =>
      details != oldDelegate.details;
}
```

See also: [Sheet](widgets/sheet), [Presentations](motion/presentations), [Theme](guide/theme).
