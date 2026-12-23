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
