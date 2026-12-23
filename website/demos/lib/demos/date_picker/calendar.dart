import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/date_picker/_card.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RepottingDay({super.key}) extends StatefulWidget {
  @override
  State<RepottingDay> createState() => _RepottingDayState();
}

class _RepottingDayState() extends State<RepottingDay> {
  var _day = DateTime(2026, 4, 16);

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassDatePicker(
    value: _day,
    onChanged: (day) => setState(() => _day = day),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Card(child: RepottingDay()),
  backdrop: Backdrop.bloom,
  height: 500,
  zoom: 1.35,
  padding: EdgeInsets.all(8),
);
