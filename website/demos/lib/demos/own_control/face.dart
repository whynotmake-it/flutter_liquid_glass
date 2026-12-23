import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
/// The knob's look: [volume] runs from 0 to 10, [scale] from its press.
class const KnobFace({
  required final ValueListenable<double> volume,
  required final ValueListenable<double> scale,
  super.key,
}) extends StatelessWidget {
  static const sweep = 1.5 * math.pi;

  static Offset armOf(double volume) =>
      Offset.fromDirection((volume / 10 - 0.5) * sweep - math.pi / 2);

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Ticks(volume),
    child: SizedBox.square(
      dimension: 180,
      child: Center(
        child: MotionTransition(
          scale: scale,
          child: GlassSurface(
            glass: const Glass.clear(),
            child: CustomPaint(
              painter: _Pointer(volume),
              child: const SizedBox.square(dimension: 120),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Pointer(final ValueListenable<double> volume) extends CustomPainter {
  this : super(repaint: volume);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final arm = KnobFace.armOf(volume.value);
    canvas.drawLine(
      center + arm * 29,
      center + arm * 48,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_Pointer oldDelegate) => oldDelegate.volume != volume;
}

class _Ticks(final ValueListenable<double> volume) extends CustomPainter {
  this : super(repaint: volume);

  static const _count = 41;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    for (var i = 0; i < _count; i++) {
      final at = 10 * i / (_count - 1);
      final arm = KnobFace.armOf(at);
      final lit = at <= volume.value + 0.01;
      canvas.drawLine(
        center + arm * (i % 4 == 0 ? 74 : 78),
        center + arm * 88,
        Paint()
          ..color = Color(lit ? 0xFFFFFFFF : 0x59FFFFFF)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_Ticks oldDelegate) => oldDelegate.volume != volume;
}
// #enddocregion

const demo = Demo(
  child: KnobFace(
    volume: AlwaysStoppedAnimation(6),
    scale: AlwaysStoppedAnimation(1),
  ),
  backdrop: Backdrop.aurora,
  height: 280,
  zoom: 1.3,
);
