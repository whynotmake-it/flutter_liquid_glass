import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ThreeOutcomes({super.key}) extends StatelessWidget {
  static const _outcomes = {
    'All set': LiquidGlassRenderer(),
    'No Flutter GPU': FakeGlassRenderer(),
    'No GlassScope': FlatGlassRenderer(),
  };

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final MapEntry(key: name, value: renderer) in _outcomes.entries)
        Expanded(
          child: GlassRendererScope(
            renderer: renderer,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 18,
              children: [
                const GlassSurface(
                  shape: LiquidOval(),
                  child: SizedBox.square(dimension: 96),
                ),
                GlassSurface(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Text(
                      name,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: ThreeOutcomes(),
  backdrop: Backdrop.bloom,
  height: 340,
  zoom: 1.6,
);
