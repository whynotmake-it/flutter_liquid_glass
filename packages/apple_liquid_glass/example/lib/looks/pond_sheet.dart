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
