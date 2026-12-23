import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const LiftedLens({super.key}) extends StatefulWidget {
  @override
  State<LiftedLens> createState() => _LiftedLensState();
}

class _LiftedLensState()
    extends State<LiftedLens>
    with SingleTickerProviderStateMixin {
  // #docregion look
  late final _lift = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  )..addListener(_draw);
  final _frame = ValueNotifier(_at(0));

  static LiquidGlassLayerFrame _at(double lift) => LiquidGlassLayerFrame(
    settings: LiquidGlassSettings.ios27SwitchThumb(lift: lift),
  );

  void _draw() => _frame.value = _at(Curves.easeOut.transform(_lift.value));

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => _lift.forward(),
    onTapUp: (_) => _lift.reverse(),
    onTapCancel: _lift.reverse,
    child: LiquidGlassLayer.live(
      frame: _frame,
      child: const LiquidGlass(
        shape: LiquidRoundedSuperellipse.capsule,
        child: SizedBox(width: 280, height: 184),
      ),
    ),
  );
  // #enddocregion look

  @override
  void dispose() {
    _lift.dispose();
    _frame.dispose();
    super.dispose();
  }
}
// #enddocregion

const demo = Demo(child: LiftedLens(), backdrop: Backdrop.type, height: 320);
