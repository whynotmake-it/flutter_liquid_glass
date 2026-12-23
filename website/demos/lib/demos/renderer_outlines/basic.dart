import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const MapPin({super.key}) extends StatefulWidget {
  @override
  State<MapPin> createState() => _MapPinState();
}

class _MapPinState() extends State<MapPin> {
  var _dropped = Offset.zero;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: _dropped,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (drag) => setState(() => _dropped += drag.delta),
      child: const Pin(),
    ),
  );
}

// #docregion look
class const Pin({super.key}) extends StatelessWidget {
  static final _shoulder = math.acos(92 / 160);

  static final _outline = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(100, 268)
    ..arcTo(
      Rect.fromCircle(center: const Offset(100, 108), radius: 92),
      math.pi / 2 + _shoulder,
      2 * math.pi - 2 * _shoulder,
      false,
    )
    ..close()
    ..addOval(Rect.fromCircle(center: const Offset(100, 108), radius: 34));

  static final _field = LiquidGlassField.fromPath(_outline);

  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    field: _field,
    child: const LiquidGlass(
      shape: LiquidRoundedRectangle(radius: 0),
      child: SizedBox(width: 200, height: 276),
    ),
  );
}
// #enddocregion look
// #enddocregion

const demo = Demo(
  child: MapPin(),
  backdrop: Backdrop.city,
  height: 380,
  padding: EdgeInsets.zero,
);
