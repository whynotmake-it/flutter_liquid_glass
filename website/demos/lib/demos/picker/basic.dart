import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/picker/_card.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BrewPicker({super.key}) extends StatefulWidget {
  @override
  State<BrewPicker> createState() => _BrewPickerState();
}

class _BrewPickerState() extends State<BrewPicker> {
  static final _doses = [for (var g = 12; g <= 30; g++) '$g g'];
  static const _grinds = [
    'Espresso',
    'Fine',
    'Medium fine',
    'Medium',
    'Medium coarse',
    'Coarse',
  ];

  var _dose = 6;
  var _grind = 2;

  @override
  Widget build(BuildContext context) => GlassPicker(
    columns: [
      GlassPickerColumn(
        titles: _doses,
        value: _dose,
        onChanged: (row) => setState(() => _dose = row),
        semanticLabel: 'Dose',
        width: 104,
      ),
      GlassPickerColumn(
        titles: _grinds,
        value: _grind,
        onChanged: (row) => setState(() => _grind = row),
        semanticLabel: 'Grind',
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Card(child: BrewPicker()),
  backdrop: Backdrop.dunes,
  height: 420,
  zoom: 1.5,
);
