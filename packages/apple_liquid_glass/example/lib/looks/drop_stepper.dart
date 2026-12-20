import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// A stepper of three drops: the count between its two keys. A held key
/// swells and runs into the count.
///
/// Drawn on `RawGlassStepper`, whose core steps, repeats and speaks; the
/// drops are `GlassIsland`s of one `GlassContainer`, which fuses those that
/// come close.
class const DropStepper({
  required final double value,
  required final ValueChanged<double>? onChanged,
  required final String semanticLabel,
  final double max = 100,
  final double step = 1,
  final bool wraps = false,
  final bool autorepeat = true,
  super.key,
}) extends StatelessWidget {
  static const size = Size(176, 60);
  static const _metrics = GlassStepperMetrics(
    size: size,
    dividerHeight: 0,
    signLength: 16,
    signThickness: 2,
    iconSize: 20,
  );

  @override
  Widget build(BuildContext context) => RawGlassStepper(
    value: value,
    max: max,
    step: step,
    wraps: wraps,
    autorepeat: autorepeat,
    metrics: _metrics,
    semanticLabel: semanticLabel,
    onChanged: onChanged,
    builder: (context, details) => _Drops(details, '${value.round()}'),
  );
}

class const _Drops(final GlassStepperDetails details, final String count)
    extends StatefulWidget {
  @override
  State<_Drops> createState() => _DropsState();
}

class _DropsState() extends State<_Drops> {
  late GlassStepperHalf? _held = widget.details.pressed;

  @override
  void didUpdateWidget(_Drops oldWidget) {
    super.didUpdateWidget(oldWidget);
    final held = widget.details.pressed;
    if (held != _held) withGlassContainerAnimation(() => _held = held);
  }

  Widget _key(GlassStepperHalf half, Rect rest, IconData icon, bool can) {
    final inward = half == GlassStepperHalf.decrement ? 10.0 : -10.0;
    return Positioned.fromRect(
      key: ValueKey(half),
      rect: _held == half ? rest.inflate(5).shift(Offset(inward, 0)) : rest,
      child: GlassIsland(
        id: half,
        child: Center(
          child: Icon(
            icon,
            size: 20,
            color: GlassDynamicColor.resolve(
              can ? GlassColors.label : GlassColors.tertiaryLabel,
              context,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const size = DropStepper.size;
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final left = Rect.fromLTWH(5, (size.height - 44) / 2, 44, 44);
    final right = Rect.fromLTWH(size.width - 49, left.top, 44, 44);
    return SizedBox.fromSize(
      size: size,
      child: GlassContainer(
        spacing: 12,
        child: Stack(
          children: [
            _key(
              GlassStepperHalf.decrement,
              ltr ? left : right,
              CupertinoIcons.minus,
              widget.details.canDecrement,
            ),
            _key(
              GlassStepperHalf.increment,
              ltr ? right : left,
              CupertinoIcons.plus,
              widget.details.canIncrement,
            ),
            Positioned(
              left: 58,
              right: 58,
              top: left.top,
              height: 44,
              child: GlassIsland(
                id: 'count',
                child: Center(
                  child: MotionNumericText(
                    widget.count,
                    style: TextStyle(
                      color: GlassDynamicColor.resolve(
                        GlassColors.label,
                        context,
                      ),
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
