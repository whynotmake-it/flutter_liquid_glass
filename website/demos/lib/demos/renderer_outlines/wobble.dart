import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const Wobble({super.key}) extends StatefulWidget {
  @override
  State<Wobble> createState() => _WobbleState();
}

class _WobbleState() extends State<Wobble> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();
  final _frame = ValueNotifier(_at(0));

  @override
  void initState() {
    super.initState();
    _time.addListener(() => _frame.value = _at(_time.value));
  }

  static LiquidGlassLayerFrame _at(double turn) => LiquidGlassLayerFrame(
    settings: const LiquidGlassSettings.ios27Regular(),
    field: _blob(turn * 2 * math.pi),
  );

  // #docregion look
  static LiquidGlassField _blob(double phase) {
    const center = Offset(130, 130);
    const step = 4.0;
    const nodes = 66;
    double radius(double angle) => 100 + 16 * math.sin(3 * angle + phase);
    double distance(Offset at) => at.distance - radius(at.direction);

    final samples = Float32List(nodes * nodes * 4);
    for (var node = 0; node < nodes * nodes; node++) {
      final at = Offset((node % nodes) * step, (node ~/ nodes) * step) - center;
      samples
        ..[node * 4] = distance(at)
        ..[node * 4 + 1] =
            (distance(at.translate(1, 0)) - distance(at.translate(-1, 0))) / 2
        ..[node * 4 + 2] =
            (distance(at.translate(0, 1)) - distance(at.translate(0, -1))) / 2
        ..[node * 4 + 3] = 100;
    }
    return LiquidGlassField(
      samples: samples,
      columns: nodes,
      rows: nodes,
      origin: Offset.zero,
      step: step,
      edge: Path()
        ..addPolygon([
          for (var angle = 0.0; angle < 2 * math.pi; angle += math.pi / 90)
            center + Offset.fromDirection(angle, radius(angle)),
        ], true),
    );
  }
  // #enddocregion look

  @override
  Widget build(BuildContext context) => LiquidGlassLayer.live(
    frame: _frame,
    child: const LiquidGlass(
      shape: LiquidOval(),
      child: SizedBox.square(dimension: 260),
    ),
  );

  @override
  void dispose() {
    _time.dispose();
    _frame.dispose();
    super.dispose();
  }
}
// #enddocregion

const demo = Demo(child: Wobble(), backdrop: Backdrop.bloom, height: 340);
