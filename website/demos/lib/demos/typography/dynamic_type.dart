import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TextSize({super.key}) extends StatefulWidget {
  @override
  State<TextSize> createState() => _TextSizeState();
}

class _TextSizeState() extends State<TextSize> {
  static const _body = GlassTextRole.body;

  var _setting = 3.0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              _body.sizes[_setting.round()] / _body.size,
            ),
          ),
          child: const TrailNote(),
        ),
      ),
      GlassSlider(
        value: _setting,
        max: _body.sizes.length - 1,
        ticks: _body.sizes.length,
        onChanged: (setting) => setState(() => _setting = setting),
        semanticLabel: 'Text size',
      ),
    ],
  );
}

class const TrailNote({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: ListView(
      shrinkWrap: true,
      children: const [
        GlassDefaultTextStyle(
          role: GlassTextRole.caption1,
          child: Text('Stage 4'),
        ),
        GlassDefaultTextStyle(
          role: GlassTextRole.largeTitle,
          style: TextStyle(fontWeight: FontWeight.w700),
          child: Text('Passo Giau'),
        ),
        GlassDefaultTextStyle(
          role: GlassTextRole.body,
          child: Text('Water at the hut, none after it.'),
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(child: TextSize(), height: 480, zoom: 1.2);
