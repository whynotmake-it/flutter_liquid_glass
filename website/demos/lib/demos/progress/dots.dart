import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart' show ActivityMotion;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Typing({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassActivityIndicator(
    semanticLabel: 'Ines is typing',
    style: GlassActivityIndicatorStyle(
      builder: (context, details) => CustomPaint(
        size: const Size(44, 20),
        painter: details.shown
            ? _Dots(details.image, GlassTheme.colorsOf(context).secondaryLabel)
            : null,
      ),
    ),
  );
  // #enddocregion look
}

class _Dots(final ValueListenable<int> image, final Color color)
    extends CustomPainter {
  this : super(repaint: image);

  @override
  void paint(Canvas canvas, Size size) {
    for (var dot = 0; dot < 3; dot++) {
      final behind = image.value / ActivityMotion.images - dot / 6;
      final lift = math.max(0, math.sin(behind * 2 * math.pi));
      canvas.drawCircle(
        Offset(5 + dot * 17, size.height / 2 + 3 - 6 * lift),
        5,
        Paint()..color = color.withValues(alpha: color.a * (0.5 + lift / 2)),
      );
    }
  }

  @override
  bool shouldRepaint(_Dots old) => old.image != image || old.color != color;
}
// #enddocregion

class const _Bubble() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: GlassDynamicColor.resolve(GlassColors.tertiarySystemFill, context),
      borderRadius: BorderRadius.circular(24),
    ),
    child: const Padding(
      padding: EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      child: Typing(),
    ),
  );
}

const demo = Demo(
  child: _Bubble(),
  height: 240,
  zoom: 2.4,
);
