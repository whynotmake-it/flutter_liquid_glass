import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RehearsalDay({super.key}) extends StatefulWidget {
  @override
  State<RehearsalDay> createState() => _RehearsalDayState();
}

class _RehearsalDayState() extends State<RehearsalDay> {
  static const _violet = Color(0xFF7A5AF8);

  var _day = DateTime(2026, 10, 14);

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassDatePicker(
    value: _day,
    onChanged: (day) => setState(() => _day = day),
    style: GlassDatePickerStyle(
      accentColor: _violet,
      labelColor: _violet,
      selectedDayTextColor: const Color(0xFFFFFFFF),
      weekdayColor: _violet.withValues(alpha: 0.6),
      wheels: GlassPickerStyle(
        bandColor: _violet.withValues(alpha: 0.16),
        textStyle: const TextStyle(color: _violet),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: RehearsalDay()),
  height: 480,
  zoom: 1.35,
  padding: EdgeInsets.all(8),
);
