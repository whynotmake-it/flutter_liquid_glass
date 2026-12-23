import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Watering({super.key}) extends StatefulWidget {
  @override
  State<Watering> createState() => _WateringState();
}

class _WateringState() extends State<Watering> {
  var _days = 7.0;
  var _liters = 0.5;

  @override
  Widget build(BuildContext context) => GlassListSection(
    header: const Text('Monstera'),
    children: [
      // #docregion row
      GlassListRow(
        title: const Text('Water every'),
        detail: Text('${_days.round()} days'),
        accessories: [
          GlassListAccessory.custom(
            GlassStepper(
              value: _days,
              min: 1,
              max: 30,
              semanticLabel: 'Water every',
              semanticFormatterCallback: (days) => '${days.round()} days',
              onChanged: (days) => setState(() => _days = days),
            ),
          ),
        ],
      ),
      // #enddocregion row
      GlassListRow(
        title: const Text('Amount'),
        detail: Text('$_liters l'),
        accessories: [
          GlassListAccessory.custom(
            GlassStepper(
              value: _liters,
              min: 0.25,
              max: 3,
              step: 0.25,
              semanticLabel: 'Amount',
              semanticFormatterCallback: (liters) => '$liters liters',
              onChanged: (liters) => setState(() => _liters = liters),
            ),
          ),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 390, child: Watering()),
  height: 300,
  zoom: 1.6,
);
