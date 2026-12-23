import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Departure({super.key}) extends StatefulWidget {
  @override
  State<Departure> createState() => _DepartureState();
}

class _DepartureState() extends State<Departure> {
  var _leaves = DateTime(2026, 7, 10, 9, 30);

  @override
  Widget build(BuildContext context) => GlassListSection(
    children: [
      GlassListRow(
        title: const Text('Departs'),
        accessories: [
          GlassListAccessory.custom(
            GlassCompactDatePicker(
              value: _leaves,
              onChanged: (leaves) => setState(() => _leaves = leaves),
              mode: GlassDatePickerMode.dateAndTime,
              minuteInterval: 5,
              semanticLabel: 'Departs',
            ),
          ),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Align(
    alignment: Alignment.topCenter,
    child: SizedBox(width: 460, child: Departure()),
  ),
  backdrop: Backdrop.alpine,
  height: 540,
  zoom: 1.3,
  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
);
