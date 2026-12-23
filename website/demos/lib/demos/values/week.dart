import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const StepsByWeek({super.key}) extends StatefulWidget {
  @override
  State<StepsByWeek> createState() => _StepsByWeekState();
}

class _StepsByWeekState() extends State<StepsByWeek> {
  static const _weeks = {
    'Last week': [62.0, 88.0, 34.0, 112.0, 70.0, 138.0, 96.0],
    'This week': [104.0, 46.0, 128.0, 80.0, 142.0, 58.0, 30.0],
  };

  var _week = 'Last week';

  // #docregion look
  late final _bars = [
    for (final height in _weeks[_week]!) MotionValue<double>(height),
  ];

  void _show(String week) {
    setState(() => _week = week);
    for (final (day, bar) in _bars.indexed) {
      withSpring(
        Spring.bouncy,
        () => bar.target = _weeks[week]![day],
        delay: day * 0.045,
      );
    }
  }
  // #enddocregion look

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 300,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        SizedBox(
          height: 156,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final bar in _bars)
                MotionTransition(
                  height: bar,
                  borderRadius: BorderRadius.circular(9),
                  child: const _Bar(),
                ),
            ],
          ),
        ),
        GlassSegmentedControl<String>(
          segments: [
            for (final week in _weeks.keys)
              GlassSegment(value: week, label: Text(week)),
          ],
          groupValue: _week,
          onChanged: _show,
        ),
      ],
    ),
  );
}
// #enddocregion

class const _Bar() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 30,
    child: OverflowBox(
      alignment: Alignment.topCenter,
      minHeight: 160,
      maxHeight: 160,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFF9F0A), Color(0xFFFF375F)],
          ),
        ),
      ),
    ),
  );
}

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: StepsByWeek()),
  height: 440,
  zoom: 1.7,
);
