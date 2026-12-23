---
title: Lamp switch
---

# Lamp switch

A switch with no thumb and no track, an orb of glass whose bulb lights up and throws a halo as it turns on.

*Recording: Three glass orbs with light bulbs on a night street. Tapped one by one, each bulb warms up and spreads a yellow halo, then goes dark again.*

There is no thumb to slide, yet a screen reader calls this a switch, Space turns it, and it taps
back under your finger the way a switch does. A finger that slides about 25 points across the lamp
flips it too, since the core still listens for a thumb.

All of that is `RawGlassSwitch`, the core under `GlassSwitch`. A `GlassSwitchStyle` with a builder
would do for one screen. The lamp is a control of its own instead, with a `diameter` to set and no
theme that can recolor it. You copy that control, `LampSwitch`, from the file at the end of this
page. Its box is a square, given to the core as the size of the track:

```dart
RawGlassSwitch(
  value: on,
  onChanged: (value) => setState(() => on = value),
  semanticLabel: 'Desk lamp',
  metrics: GlassSwitchMetrics.ios.copyWith(trackSize: const Size.square(64)),
  builder: (context, details) => lamp(details.progress),
)
```

## Worth taking

**One number drives the look.** `details.progress` runs from 0 to 1 on the spring that colors a
stock track, slower on the way to on than on the way back. The bulb takes its color from it and the
halo its strength and its reach, so they cannot drift apart:

```dart
final around = Rect.fromCircle(
  center: size.center(Offset.zero),
  radius: size.width * (0.7 + 0.45 * lit),
);
```

**Paint light outside the glass.** The halo lies under the orb and past its edge, in a `Stack` that
does not clip. The orb is a plain `GlassSurface` that never moves, and the light reaches it as the
backdrop it already bends.

**Build the small thing only.** A `ValueListenableBuilder` around the icon rebuilds one `Icon` a
frame. The glass around it is built once.

`example/lib/looks/lamp_switch.dart`

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// A switch with no thumb: an orb of glass whose bulb lights up as it turns
/// on, on the switch's own motion, keys, semantics and haptics.
class const LampSwitch({
  required final bool value,
  required final ValueChanged<bool>? onChanged,
  required final String semanticLabel,
  final double diameter = 64,
  super.key,
}) extends StatelessWidget {
  static const _lit = Color(0xFFFFB800);

  @override
  Widget build(BuildContext context) {
    final box = Size.square(diameter);
    final off = GlassDynamicColor.resolve(GlassColors.secondaryLabel, context);
    return RawGlassSwitch(
      value: value,
      onChanged: onChanged,
      semanticLabel: semanticLabel,
      metrics: GlassSwitchMetrics.ios.copyWith(trackSize: box),
      builder: (context, details) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _Halo(details.progress, _lit)),
          ),
          Positioned.fill(
            child: GlassSurface(
              shape: const LiquidOval(),
              child: Center(
                child: ValueListenableBuilder(
                  valueListenable: details.progress,
                  builder: (context, progress, _) => Icon(
                    CupertinoIcons.lightbulb_fill,
                    size: diameter * 0.46,
                    color: Color.lerp(
                      off,
                      _lit,
                      progress.clamp(0.0, 1.0),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Halo(final MotionSelection<double> progress, final Color color)
    extends CustomPainter {
  this : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    final lit = progress.value.clamp(0.0, 1.0);
    if (lit == 0) return;
    final around = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width * (0.7 + 0.45 * lit),
    );
    canvas.drawOval(
      around,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.75 * lit),
            color.withValues(alpha: 0),
          ],
        ).createShader(around),
    );
  }

  @override
  bool shouldRepaint(_Halo oldDelegate) =>
      progress != oldDelegate.progress || color != oldDelegate.color;
}
```

See also: [Switch](widgets/switch), [Raw controls](widgets/raw), [Sky
track](gallery/sky-track), which keeps the thumb.
