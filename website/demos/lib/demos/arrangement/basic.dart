import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/arrangement/_player.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlayerScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final wide = GlassEnvironment.of(context).isRegularWidth;
    return GlassArrangement(
      layout: GlassArrangementLayout.split(
        axes: {if (wide) Axis.horizontal else Axis.vertical},
        primary: const GlassSplitProperties(
          width: GlassDimensionRange(
            minimum: GlassDimension.absolute(320),
            preferred: GlassDimension.fractional(0.6),
          ),
          height: GlassDimensionRange(
            preferred: GlassDimension.fractional(0.42),
          ),
        ),
      ),
      primary: const NowPlaying(),
      secondary: const UpNext(),
    );
  }
}
// #enddocregion

const demo = Demo(
  child: PlayerScreen(),
  frame: DemoFrame.window,
  height: 560,
);
