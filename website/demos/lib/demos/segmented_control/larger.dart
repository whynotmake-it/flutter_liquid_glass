import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Servings({super.key}) extends StatefulWidget {
  @override
  State<Servings> createState() => _ServingsState();
}

class _ServingsState() extends State<Servings> {
  var _people = 2;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSegmentedControl<int>(
    segments: [
      for (final people in const [1, 2, 4, 6])
        GlassSegment(value: people, label: Text('$people')),
    ],
    groupValue: _people,
    onChanged: (people) => setState(() => _people = people),
    semanticLabel: 'Servings',
    style: GlassSegmentedControl.styleFrom(
      metrics: const GlassSegmentedMetrics(height: 52, inset: 3, padding: 16),
      textStyle: const TextStyle(fontSize: 22),
      selectedTextStyle: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 300, child: Servings()),
  height: 280,
  zoom: 2,
);
