import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const DraggableSlab({super.key}) extends StatefulWidget {
  @override
  State<DraggableSlab> createState() => _DraggableSlabState();
}

class _DraggableSlabState() extends State<DraggableSlab> {
  var _pulled = Offset.zero;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: _pulled,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (drag) => setState(() => _pulled += drag.delta),
      child: const Slab(),
    ),
  );
}

class const Slab({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => const LiquidGlassLayer(
    settings: LiquidGlassSettings.custom(
      colorModel: LiquidGlassColorModel.ios27Clear(),
      refractionHeight: 46,
      refractionAmount: 60,
    ),
    child: LiquidGlass(
      shape: LiquidRoundedSuperellipse(radius: 64),
      child: SizedBox(width: 310, height: 196),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: DraggableSlab(),
  backdrop: Backdrop.type,
  height: 380,
  padding: EdgeInsets.zero,
);
