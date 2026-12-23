import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Heater({super.key}) extends StatefulWidget {
  @override
  State<Heater> createState() => _HeaterState();
}

class _HeaterState() extends State<Heater> {
  var _degrees = 18.0;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 18,
    children: [
      // #docregion look
      GlassSlider(
        value: _degrees,
        min: 12,
        max: 28,
        animated: true,
        onChanged: (degrees) => setState(() => _degrees = degrees),
        semanticLabel: 'Heater',
        semanticFormatterCallback: (degrees) => '${degrees.round()} degrees',
      ),
      // #enddocregion look
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final (name, degrees) in const [
            ('Night', 14.0),
            ('Day', 18.0),
            ('Seedlings', 25.0),
          ])
            GlassButton(
              onPressed: () => setState(() => _degrees = degrees),
              child: Text(name),
            ),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 300, child: Heater()),
  height: 300,
  zoom: 2,
);
