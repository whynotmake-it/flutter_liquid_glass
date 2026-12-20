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
