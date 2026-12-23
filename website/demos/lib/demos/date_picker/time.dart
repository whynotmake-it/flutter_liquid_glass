import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LunchAlarm({super.key}) extends StatefulWidget {
  @override
  State<LunchAlarm> createState() => _LunchAlarmState();
}

class _LunchAlarmState() extends State<LunchAlarm> {
  var _rings = DateTime(2026, 6, 12, 11, 45);

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassTimePicker(
    value: _rings,
    onChanged: (rings) => setState(() => _rings = rings),
    minuteInterval: 5,
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: LunchAlarm(),
  height: 380,
  zoom: 1.7,
  padding: EdgeInsets.zero,
);
