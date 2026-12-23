import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Range({super.key}) extends StatefulWidget {
  @override
  State<Range> createState() => _RangeState();
}

class _RangeState() extends State<Range> {
  var _range = 'Day';

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSegmentedControl<String>(
    segments: const [
      GlassSegment(value: 'Day', label: Text('Day')),
      GlassSegment(value: 'Week', label: Text('Week')),
      GlassSegment(value: 'Month', label: Text('Month')),
      GlassSegment(value: 'Year', label: Text('Year')),
    ],
    groupValue: _range,
    onChanged: (range) => setState(() => _range = range),
    semanticLabel: 'Range',
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 290, child: Range()),
  height: 300,
  zoom: 2.3,
);
