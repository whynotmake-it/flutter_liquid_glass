---
title: Pulled drop
---

# Pulled drop

Two drops of glass that share a neck until a finger pulls one off the other.

*Recording: A finger pulls the smaller of two joined drops away. The neck between them thins and breaks, the drop follows the finger, and on release it springs back and runs into the large one again.*

The neck is the reason to try this one with your own hand. It thins as you pull, holds on, and breaks.

None of that is drawn by the widget. It places two ovals in a `GlassGroup` and says how close is close
enough. The renderer computes one shape out of both, with one rim of light around it:

```dart
GlassGroup(
  merge: const GlassMerge.spacing(30),
  child: Stack(children: [anchored, pulled]),
)
```

## Worth taking

**Move glass by its frame.** The pulled drop is a `GlassSurface.live` that fills the whole stack and
draws in the rectangle its `GlassFrame` names. That frame is a `MotionSelection` of a single
`MotionValue<Offset>`, so a drag builds and lays out nothing.

**Let the speed show.** A `MotionValue` knows its velocity. A few percent of stretch along each axis,
capped at a fifth, is enough for the drop to look soft:

```dart
GlassFrame(
  shape: const LiquidOval(),
  rect: Rect.fromCircle(center: rest + pull.value, radius: 33),
  scaleX: 1 + math.min(pull.velocity.dx.abs() / 6000, 0.2),
  scaleY: 1 + math.min(pull.velocity.dy.abs() / 6000, 0.2),
)
```

**Two springs for one value.** `Spring.snappy` chases the finger with a little lag, `Spring.bouncy`
brings the drop home. The value keeps its speed from one to the other, so a hard throw comes back
harder.

Fusing needs real liquid glass. With `GlassMerge.none`, and on fake or flat glass, the drops stay two
bodies that overlap.

`PhotoText` in this file is white text with a soft shadow, from the example's `widgets.dart`. Any `Text`
does.

`example/lib/looks/pulled_drop.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:flutter/widgets.dart';

/// Two drops of glass, one of which a finger pulls off the other.
///
/// The pulled one is a `GlassSurface.live`: its frame is a `MotionSelection`
/// of one spring, so it moves with no rebuild. The `GlassGroup` around the
/// two draws the neck between them while they are close enough.
class const PulledDrop({
  required final Glass glass,

  /// Whether the two run into one body.
  final bool fuses = true,
  super.key,
}) extends StatefulWidget {
  @override
  State<PulledDrop> createState() => _PulledDropState();
}

class _PulledDropState() extends State<PulledDrop> {
  static const _size = Size(300, 170);
  static const _rest = Offset(178, 106);

  final _pull = MotionValue(Offset.zero);
  late final _frame = MotionSelection(() {
    final speed = _pull.velocity;
    return GlassFrame(
      shape: const LiquidOval(),
      rect: Rect.fromCircle(center: _rest + _pull.value, radius: 33),
      scaleX: 1 + math.min(speed.dx.abs() / 6000, 0.2),
      scaleY: 1 + math.min(speed.dy.abs() / 6000, 0.2),
    );
  });

  void _follow(Offset finger) =>
      withSpring(Spring.snappy, () => _pull.target = finger - _rest);

  void _release() =>
      withSpring(Spring.bouncy, () => _pull.target = Offset.zero);

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: _size,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (details) => _follow(details.localPosition),
      onPanEnd: (_) => _release(),
      onPanCancel: _release,
      child: GlassGroup(
        merge: widget.fuses
            ? const GlassMerge.spacing(30)
            : const GlassMerge.none(),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 52,
              top: 22,
              child: GlassSurface(
                shape: const LiquidOval(),
                glass: widget.glass,
                child: const SizedBox.square(
                  dimension: 112,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: PhotoText('Pull it off', size: 16),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: GlassSurface.live(
                frame: _frame,
                glass: widget.glass,
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
```

See also: [Containers](glass/containers), [Blending shapes](renderer/blending),
[Lava lamp](gallery/lava-lamp), where nine drops do this at once.
