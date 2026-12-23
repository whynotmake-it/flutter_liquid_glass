import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RoastPicker({super.key}) extends StatefulWidget {
  @override
  State<RoastPicker> createState() => _RoastPickerState();
}

class _RoastPickerState() extends State<RoastPicker> {
  static const _caramel = Color(0xFFC07235);
  static const _roasts = ['Blonde', 'Light', 'Medium', 'Dark', 'French'];

  var _roast = 2;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPicker(
    style: GlassPickerStyle(
      bandColor: _caramel.withValues(alpha: 0.2),
      textStyle: const TextStyle(color: _caramel, fontWeight: FontWeight.w600),
    ),
    columns: [
      GlassPickerColumn(
        titles: _roasts,
        value: _roast,
        onChanged: (row) => setState(() => _roast = row),
        semanticLabel: 'Roast',
      ),
    ],
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 320, child: RoastPicker()),
  height: 380,
  zoom: 1.4,
);
