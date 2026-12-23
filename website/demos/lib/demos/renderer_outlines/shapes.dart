import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const Badges({super.key}) extends StatelessWidget {
  // #docregion look
  static final _star = _spikes(points: 5, inner: 0.52);
  static final _seal = _spikes(points: 14, inner: 0.86);

  static final _ring = Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(const Rect.fromLTWH(8, 8, 164, 164))
    ..addOval(const Rect.fromLTWH(56, 56, 68, 68));

  static final _heart = Path()
    ..moveTo(90, 166)
    ..cubicTo(-46, 84, 34, -30, 90, 44)
    ..cubicTo(146, -30, 226, 84, 90, 166)
    ..close();
  // #enddocregion look

  static Path _spikes({required int points, required double inner}) =>
      Path()..addPolygon([
        for (var corner = 0; corner < points * 2; corner++)
          const Offset(90, 90) +
              Offset.fromDirection(
                corner * math.pi / points - math.pi / 2,
                corner.isEven ? 84 : 84 * inner,
              ),
      ], true);

  static final _fields = [
    for (final path in [_star, _seal, _ring, _heart])
      LiquidGlassField.fromPath(path),
  ];

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      children: [
        for (final field in _fields)
          LiquidGlassLayer(
            field: field,
            child: const LiquidGlass(
              shape: LiquidRoundedRectangle(radius: 0),
              child: SizedBox.square(dimension: 180),
            ),
          ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Badges(),
  backdrop: Backdrop.coast,
  height: 260,
  padding: EdgeInsets.symmetric(horizontal: 12),
);
