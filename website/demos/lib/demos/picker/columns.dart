import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Intervals({super.key}) extends StatefulWidget {
  @override
  State<Intervals> createState() => _IntervalsState();
}

class _IntervalsState() extends State<Intervals> {
  static final _counts = [for (var n = 1; n <= 12; n++) '$n x'];
  static final _seconds = [for (var s = 0; s < 60; s += 5) '$s s'];

  var _rounds = 7;
  var _work = 9;
  var _rest = 3;

  @override
  Widget build(BuildContext context) => GlassPicker(
    columns: [
      // #docregion look
      GlassPickerColumn(
        titles: _counts,
        value: _rounds,
        width: 90,
        onChanged: (row) => setState(() => _rounds = row),
        semanticLabel: 'Rounds',
      ),
      GlassPickerColumn(
        titles: _seconds,
        value: _work,
        looping: true,
        onChanged: (row) => setState(() => _work = row),
        semanticLabel: 'Work',
      ),
      // #enddocregion look
      GlassPickerColumn(
        titles: _seconds,
        value: _rest,
        looping: true,
        onChanged: (row) => setState(() => _rest = row),
        semanticLabel: 'Rest',
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 360, child: Intervals()),
  height: 380,
  zoom: 1.4,
);
