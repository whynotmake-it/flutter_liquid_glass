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
