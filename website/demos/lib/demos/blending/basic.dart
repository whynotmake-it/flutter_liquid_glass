import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoColors, CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const TwoDrops({super.key}) extends StatefulWidget {
  @override
  State<TwoDrops> createState() => _TwoDropsState();
}

class _TwoDropsState() extends State<TwoDrops> {
  var _pulled = Offset.zero;

  @override
  // #docregion look
  Widget build(BuildContext context) => LiquidGlassLayer(
    child: LiquidGlassBlendGroup(
      blend: 40,
      child: SizedBox.expand(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: const Offset(-52, 0),
              child: const _Drop(CupertinoIcons.sun_max_fill),
            ),
            Transform.translate(
              offset: const Offset(52, 0) + _pulled,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (drag) => setState(() => _pulled += drag.delta),
                child: const _Drop(CupertinoIcons.moon_fill),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  // #enddocregion look
}

class const _Drop(final IconData icon) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlass(
    shape: const LiquidOval(),
    child: SizedBox.square(
      dimension: 112,
      child: Icon(
        icon,
        size: 40,
        color: CupertinoColors.label.resolveFrom(context),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: TwoDrops(),
  backdrop: Backdrop.dunes,
  height: 340,
  padding: EdgeInsets.zero,
);
