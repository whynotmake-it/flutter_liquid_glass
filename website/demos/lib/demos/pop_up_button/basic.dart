import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const WateringPlan({super.key}) extends StatefulWidget {
  @override
  State<WateringPlan> createState() => _WateringPlanState();
}

class _WateringPlanState() extends State<WateringPlan> {
  var _days = 7;

  @override
  Widget build(BuildContext context) => GlassPopUpButton<int>(
    value: _days,
    onChanged: (days) => setState(() => _days = days),
    semanticLabel: 'Watering',
    menuChildren: const [
      GlassPopUpItem(value: 1, title: 'Every day'),
      GlassPopUpItem(value: 3, title: 'Every 3 days'),
      GlassPopUpItem(value: 7, title: 'Every week'),
      GlassPopUpItem(value: 30, title: 'Once a month'),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment(0, -0.95), child: WateringPlan()),
  backdrop: Backdrop.bloom,
  height: 400,
  zoom: 1.7,
);
