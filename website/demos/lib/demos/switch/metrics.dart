import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LargeSwitch({super.key}) extends StatefulWidget {
  @override
  State<LargeSwitch> createState() => _LargeSwitchState();
}

class _LargeSwitchState() extends State<LargeSwitch> {
  var _on = false;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSwitch(
    value: _on,
    onChanged: (on) => setState(() => _on = on),
    semanticLabel: 'Pump',
    style: GlassSwitch.styleFrom(
      metrics: const GlassSwitchMetrics(
        trackSize: Size(96, 42),
        inset: 3,
        thumbSize: Size(56, 36),
        liftedThumbSize: Size(87, 57.5),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: LargeSwitch(), height: 240, zoom: 2);
