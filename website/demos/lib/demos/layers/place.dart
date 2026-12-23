import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoColors, CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const MixedBar({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => LiquidGlassLayer(
    child: LiquidGlassBlendGroup(
      child: Builder(
        builder: (context) {
          final regular = LiquidGlassPlace.maybeOf(context)!;
          return LiquidGlassLayer(
            settings: const LiquidGlassSettings.ios27Clear(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                regular.wrap(const _Button(CupertinoIcons.chevron_left)),
                regular.wrap(const _Button(CupertinoIcons.chevron_right)),
                const _Button(CupertinoIcons.play_fill),
                regular.wrap(const _Button(CupertinoIcons.heart)),
                regular.wrap(const _Button(CupertinoIcons.ellipsis)),
              ],
            ),
          );
        },
      ),
    ),
  );
  // #enddocregion look
}

class const _Button(final IconData icon) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlass(
    shape: const LiquidOval(),
    child: SizedBox.square(
      dimension: 56,
      child: Icon(
        icon,
        size: 24,
        color: CupertinoColors.label.resolveFrom(context),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: MixedBar(),
  backdrop: Backdrop.bloom,
  height: 240,
  zoom: 1.7,
  padding: EdgeInsets.zero,
);
