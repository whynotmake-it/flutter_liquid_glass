import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoColors;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const Seasons({super.key}) extends StatefulWidget {
  @override
  State<Seasons> createState() => _SeasonsState();
}

class _SeasonsState() extends State<Seasons> {
  static const _names = ['Spring', 'Summer', 'Autumn', 'Winter'];

  var _x = -1.0;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (drag) => setState(
        () => _x = (_x + drag.delta.dx / 252).clamp(-1, 1),
      ),
      child: SizedBox(
        width: 680,
        height: 112,
        // #docregion look
        child: Stack(
          alignment: Alignment.center,
          children: [
            LiquidGlassLayer(
              child: LiquidGlass(
                shape: LiquidRoundedSuperellipse.capsule,
                child: SizedBox(
                  height: 84,
                  child: Row(
                    children: [
                      for (final name in _names)
                        Expanded(
                          child: Text(
                            name,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: CupertinoColors.label.resolveFrom(context),
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment(_x, 0),
              child: const LiquidGlassLayer(
                settings: LiquidGlassSettings.ios27Clear(),
                child: LiquidGlass(
                  shape: LiquidRoundedSuperellipse.capsule,
                  child: SizedBox(width: 176, height: 112),
                ),
              ),
            ),
          ],
        ),
        // #enddocregion look
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: Seasons(), backdrop: Backdrop.alpine, height: 280);
