import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
enum Unit() {
  grams,
  ounces,
  cups,
  spoons,
  pinches,
}

class const UnitButton({super.key}) extends StatefulWidget {
  @override
  State<UnitButton> createState() => _UnitButtonState();
}

class _UnitButtonState() extends State<UnitButton> {
  var _unit = Unit.grams;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPopUpButton<Unit>(
    value: _unit,
    onChanged: (unit) => setState(() => _unit = unit),
    semanticLabel: 'Unit',
    menuChildren: const [
      GlassSubmenu(
        title: 'By volume',
        icon: Icon(CupertinoIcons.lab_flask),
        children: [
          GlassPopUpItem(value: Unit.cups, title: 'Cups'),
          GlassPopUpItem(value: Unit.spoons, title: 'Spoons'),
          GlassPopUpItem(value: Unit.pinches, title: 'Pinches'),
        ],
      ),
      GlassMenuSection(
        title: 'By weight',
        children: [
          GlassPopUpItem(value: Unit.grams, title: 'Grams'),
          GlassPopUpItem(value: Unit.ounces, title: 'Ounces'),
        ],
      ),
    ],
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: UnitButton()),
  backdrop: Backdrop.dunes,
  height: 440,
  zoom: 1.6,
);
