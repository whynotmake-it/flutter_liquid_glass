---
title: Hold to confirm
---

# Hold to confirm

A round glass button whose ring fills while a finger holds it, and which acts only once the ring is full.

*Recording: A finger lets go early and the ring runs back. Held again, the ring closes around the padlock, which opens and turns green.*

A tap does nothing here. Neither does a hold that ends early: the ring runs back and nothing
happened. It suits an action you would otherwise guard with an alert.

It stands on the raw level, on `RawGlassButton`, because a stock button acts when the finger leaves
and this one acts while the finger is still down. The core still brings the press, the lean, the
glow, the focus and the semantics. It also forgives a finger that drifts: the hold ends once the
finger is more than 70 points off the button, as a press does on iOS.

`HoldButton` isn't in the package. Copy it from the file at the end of this page.

## Worth taking

**Let the animation decide.** There is no timer. A `completion` hears `true` only if the value
arrived, and `false` if another change took it over first. Letting go is such a change, so an early
release cancels the action by itself. `TimingCurve` comes from
`package:apple_liquid_glass/motion.dart`, the rest from the package's main library:

```dart
withAnimation(
  TimingCurve(duration: seconds, curve: Curves.linear),
  () => ring.target = 1,
  completion: (filled) {
    if (filled && held && mounted) onConfirmed();
  },
);
```

**Hear the press from the states.** The core writes `WidgetState.pressed` into the
`WidgetStatesController` it is given, so the look needs no gesture code of its own:

```dart
final held = states.value.contains(WidgetState.pressed);
```

**Leave a way in for those who cannot hold.** A key and a screen reader press the button without a
finger on it. For them `onPressed` acts at once, and after a finger it stays quiet:

```dart
onPressed: () {
  if (!held) onConfirmed();
},
```

`example/lib/looks/hold_button.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';

/// A round glass button for an action that should not happen by accident: a
/// ring fills around it while a finger holds it, and only a full ring acts.
///
/// The press, the lean and the glow are `RawGlassButton`'s. A key or a
/// screen reader cannot hold, so it acts at once.
class const HoldButton({
  required final VoidCallback onConfirmed,
  required final String semanticLabel,

  /// The icon under the ring.
  required final Widget child,
  required final Color color,
  final double diameter = 72,
  final bool enabled = true,

  /// How long a finger holds the button, in seconds.
  final double seconds = 0.9,
  super.key,
}) extends StatefulWidget {
  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState() extends State<HoldButton> {
  final _states = WidgetStatesController();
  final _ring = MotionValue<double>(0);

  bool get _held => _states.value.contains(WidgetState.pressed);

  @override
  void initState() {
    super.initState();
    _states.addListener(_onStates);
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  void _onStates() {
    if (_held == (_ring.target == 1)) return;
    if (_held) {
      withAnimation(
        TimingCurve(duration: widget.seconds, curve: Curves.linear),
        () => _ring.target = 1,
        completion: (filled) {
          if (filled && _held && mounted) widget.onConfirmed();
        },
      );
    } else {
      withSpring(Spring.snappy, () => _ring.target = 0);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: widget.diameter,
    child: RawGlassButton(
      onPressed: widget.enabled
          ? () {
              if (!_held) widget.onConfirmed();
            }
          : null,
      shape: const LiquidOval(),
      statesController: _states,
      semanticLabel: widget.semanticLabel,
      builder: (context, details) => GlassSurface.live(
        frame: details.body,
        states: details.statesListenable,
        child: CustomPaint(
          foregroundPainter: _RingPainter(_ring, widget.color),
          child: Center(
            child: IconTheme.merge(
              data: IconThemeData(
                color: details.states.contains(WidgetState.disabled)
                    ? widget.color.withValues(alpha: 0.35)
                    : widget.color,
                size: widget.diameter * 0.38,
              ),
              child: details.label,
            ),
          ),
        ),
      ),
      child: widget.child,
    ),
  );
}

class _RingPainter(final MotionValue<double> ring, final Color color)
    extends CustomPainter {
  this : super(repaint: ring);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.07;
    final bounds = (Offset.zero & size).deflate(stroke);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(bounds, paint..color = color.withValues(alpha: 0.16));
    final filled = ring.value.clamp(0.0, 1.0);
    if (filled < 0.002) return;
    canvas.drawArc(
      bounds,
      -math.pi / 2,
      filled * 2 * math.pi,
      false,
      paint..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      ring != oldDelegate.ring || color != oldDelegate.color;
}
```

See also: [Button](widgets/button), [Raw controls](widgets/raw), [MotionValue](motion/values),
[Water button](gallery/water-button).
