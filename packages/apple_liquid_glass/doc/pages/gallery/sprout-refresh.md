---
title: Sprout refresh
---

# Sprout refresh

Pull to refresh, where the pull grows a sprout out of the soil. It sways until the new data is in.

*Recording: A finger pulls a list of flower beds down. A stem grows out of a patch of soil above it and opens two leaves, stays while the beds refresh, and the list closes over it.*

The further you pull, the taller it grows. At the point where the refresh starts the leaves are
open, and while your future runs the stem leans left and right in place of a spinner.

`RawGlassSliverRefreshControl` decides all of that: how far a pull has to go, when it starts, how
much room the control keeps, how it ends. It hands the builder two values that move,
`GlassRefreshDetails.reveal` and `GlassRefreshDetails.spin`, and `SproutRefreshControl` gives both to
one painter. Put it first in a `CustomScrollView`, as you would the stock control. The pull needs a
list that moves past its top, which Android's and Windows' lists don't do on their own:

```dart
CustomScrollView(
  physics: const AlwaysScrollableScrollPhysics(
    parent: BouncingScrollPhysics(),
  ),
  slivers: [SproutRefreshControl(onRefresh: refresh), ...beds],
)
```

## Worth taking

**Two motions, one repaint.** A painter takes one listenable, and `Listenable.merge` makes one of
two. Nothing builds during the pull:

```dart
Listenable.merge([details.reveal, details.spin])
```

**Stagger from a single value.** The stem uses the whole reveal. The leaves start at a third of it
and still end with it, so they look like a second animation that waited for its turn:

```dart
final open = ((grown - 0.35) / 0.65).clamp(0.0, 1.0);
```

**Reuse the spinner's clock.** The stock control turns its ticks by `GlassRefreshSpin.turns`, one turn
a second. Feed the same number to a sine and one turn becomes one sway. It stops when the control
does, with no ticker of your own to dispose:

```dart
final sway = spin.spinning ? 0.22 * math.sin(spin.turns * 2 * math.pi) : 0.0;
```

The turns come in eighths, as the spinner's ticks do, so the stem leans in eight steps a second. For a
smooth sway, drive the sine with a `MotionValue` of your own while `spinning` is true.

`SproutPainter` also works with no details at all. It then draws the grown sprout, scaled to
whatever box it gets, which is handy for an empty state.

`example/lib/looks/sprout_refresh.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A refresh control whose pull grows a sprout; it sways until the refresh
/// ends.
///
/// Drawn on `RawGlassSliverRefreshControl`, whose core pulls, arms, spins
/// and ends as iOS's control does.
class const SproutRefreshControl({
  required final GlassRefreshCallback onRefresh,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSliverRefreshControl(
    extent: 84,
    onRefresh: onRefresh,
    builder: (context, details) => CustomPaint(
      size: Size.infinite,
      painter: SproutPainter(details),
    ),
  );
}

/// The sprout itself, as tall as the control's reveal, or grown with no
/// [details].
class SproutPainter([final GlassRefreshDetails? details])
    extends CustomPainter {
  this
    : super(
        repaint: details == null
            ? null
            : Listenable.merge([details.reveal, details.spin]),
      );

  static const _stem = Color(0xFF3E9B4F);
  static const _leaf = Color(0xFF6CC36B);
  static const _soil = Color(0xFF8A6242);

  @override
  void paint(Canvas canvas, Size size) {
    final grown = (details?.reveal.value ?? 1).clamp(0.0, 1.0);
    if (grown == 0) return;
    final spin = details?.spin.value;
    final sway = spin != null && spin.spinning
        ? 0.22 * math.sin(spin.turns * 2 * math.pi)
        : 0.0;
    final unit = size.height / 84;
    final foot = Offset(size.width / 2, size.height - 14 * unit);
    canvas
      ..save()
      ..translate(foot.dx, foot.dy)
      ..scale(unit)
      ..drawOval(
        Rect.fromCenter(center: Offset.zero, width: 34 * grown, height: 7),
        Paint()..color = _soil.withValues(alpha: grown),
      );
    final tip = Offset(34 * grown * math.sin(sway), -44 * grown);
    canvas.drawPath(
      Path()..quadraticBezierTo(0, tip.dy / 2, tip.dx, tip.dy),
      Paint()
        ..color = _stem
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    final open = ((grown - 0.35) / 0.65).clamp(0.0, 1.0);
    for (final side in const [-1.0, 1.0]) {
      canvas
        ..save()
        ..translate(tip.dx, tip.dy)
        ..rotate(sway + side * (0.25 + 0.75 * open))
        ..scale(open)
        ..drawPath(
          Path()
            ..cubicTo(-9, -7, -8, -18, 0, -25)
            ..cubicTo(8, -18, 9, -7, 0, 0)
            ..close(),
          Paint()..color = side < 0 ? _leaf : _stem,
        )
        ..restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SproutPainter oldDelegate) =>
      details != oldDelegate.details;
}
```

See also: [Pull to refresh](widgets/refresh), [Breathing leaves](gallery/breathing-leaves), the
same idea for a plain activity indicator.
