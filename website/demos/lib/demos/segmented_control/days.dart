import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const VisitDay({super.key}) extends StatefulWidget {
  @override
  State<VisitDay> createState() => _VisitDayState();
}

class _VisitDayState() extends State<VisitDay> {
  var _day = 'Tue';

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSegmentedControl<String>(
    segments: [
      for (final day in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
        GlassSegment(value: day, label: Text(day), enabled: day != 'Sun'),
    ],
    groupValue: _day,
    onChanged: (day) => setState(() => _day = day),
    semanticLabel: 'Day of the visit',
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 336, child: VisitDay()),
  height: 240,
  zoom: 2,
);
