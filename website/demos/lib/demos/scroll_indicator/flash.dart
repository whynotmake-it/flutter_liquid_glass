import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PantryPage({super.key}) extends StatefulWidget {
  @override
  State<PantryPage> createState() => _PantryPageState();
}

class _PantryPageState() extends State<PantryPage> {
  static const _shelves = {
    'Dry': [
      ('Red lentils', '800 g'),
      ('Basmati rice', '2 kg'),
      ('Oats', '500 g'),
      ('Chickpeas', '1 kg'),
      ('Rye flour', '1 kg'),
      ('Couscous', '400 g'),
      ('Walnuts', '250 g'),
      ('Raisins', '300 g'),
      ('Cocoa', '125 g'),
      ('Brown sugar', '500 g'),
    ],
    'Jars': [
      ('Tahini', '1'),
      ('Capers', '2'),
      ('Plum jam', '6'),
      ('Honey', '3'),
      ('Dijon mustard', '1'),
      ('Pickled beets', '4'),
      ('Sun-dried tomatoes', '2'),
      ('Olives', '3'),
      ('Miso', '1'),
      ('Preserved lemons', '1'),
    ],
  };

  var _shelf = 'Dry';

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Pantry')),
    child: GlassSafeAreaBar(
      edge: AxisDirection.up,
      bar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: GlassSegmentedControl(
          segments: [
            for (final shelf in _shelves.keys)
              GlassSegment(value: shelf, label: Text(shelf)),
          ],
          groupValue: _shelf,
          onChanged: (shelf) => setState(() => _shelf = shelf),
        ),
      ),
      // #docregion look
      child: GlassContentScroll(
        indicatorsFlashTrigger: _shelf,
        child: ListView(
          children: [
            for (final (name, amount) in _shelves[_shelf]!)
              GlassListRow(title: Text(name), detail: Text(amount)),
          ],
        ),
      ),
      // #enddocregion look
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: PantryPage(),
  frame: DemoFrame.phone,
  height: 480,
  zoom: 1.3,
);
