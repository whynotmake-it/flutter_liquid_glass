import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FerryDay({super.key}) extends StatefulWidget {
  @override
  State<FerryDay> createState() => _FerryDayState();
}

class _FerryDayState() extends State<FerryDay> {
  static const _sails = {
    DateTime.monday,
    DateTime.wednesday,
    DateTime.saturday,
  };

  var _day = DateTime(2026, 6, 17);

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassDatePicker(
    value: _day,
    onChanged: (day) => setState(() => _day = day),
    minimumDate: DateTime(2026, 6, 10),
    maximumDate: DateTime(2026, 7, 20),
    selectableDayPredicate: (day) => _sails.contains(day.weekday),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: FerryDay()),
  height: 480,
  zoom: 1.35,
  padding: EdgeInsets.all(8),
);
