import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
enum GlassChoice(final String title, final GlassRenderer renderer) {
  liquid('Liquid', LiquidGlassRenderer()),
  fake('Blurred', FakeGlassRenderer()),
  flat('Flat', FlatGlassRenderer()),
}

class const GlassSetting({super.key}) extends StatefulWidget {
  @override
  State<GlassSetting> createState() => _GlassSettingState();
}

class _GlassSettingState() extends State<GlassSetting> {
  var _choice = GlassChoice.liquid;
  var _volume = 0.45;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassRendererScope(
    renderer: _choice.renderer,
    child: GlassSurface(
      role: GlassRole.panel,
      shape: const LiquidRoundedSuperellipse(radius: 30),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            GlassSlider(
              value: _volume,
              onChanged: (volume) => setState(() => _volume = volume),
              semanticLabel: 'Volume',
            ),
            GlassSegmentedControl<GlassChoice>(
              groupValue: _choice,
              onChanged: (choice) => setState(() => _choice = choice),
              segments: [
                for (final choice in GlassChoice.values)
                  GlassSegment(value: choice, label: Text(choice.title)),
              ],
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
  child: SizedBox(width: 300, child: GlassSetting()),
  backdrop: Backdrop.dunes,
  height: 340,
  zoom: 1.9,
);
