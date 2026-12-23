import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const Paints({super.key}) extends StatefulWidget {
  @override
  State<Paints> createState() => _PaintsState();
}

class _PaintsState() extends State<Paints> {
  final _drops = [
    (const Color(0xFFFF2D55), const Offset(-138, 0)),
    (const Color(0xFFFFCC00), Offset.zero),
    (const Color(0xFF0A84FF), const Offset(138, 0)),
  ];

  @override
  // #docregion look
  Widget build(BuildContext context) => LiquidGlassLayer(
    child: LiquidGlassBlendGroup(
      blend: 36,
      child: SizedBox.expand(
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (final (index, (color, offset)) in _drops.indexed)
              Transform.translate(
                offset: offset,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: (drag) => setState(
                    () => _drops[index] = (color, offset + drag.delta),
                  ),
                  child: LiquidGlass(
                    tint: color,
                    shape: const LiquidOval(),
                    child: const SizedBox.square(dimension: 116),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Paints(),
  backdrop: Backdrop.alpine,
  height: 340,
  padding: EdgeInsets.zero,
);
