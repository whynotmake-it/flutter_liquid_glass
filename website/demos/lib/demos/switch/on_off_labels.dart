import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Labelled({super.key}) extends StatefulWidget {
  @override
  State<Labelled> createState() => _LabelledState();
}

class _LabelledState() extends State<Labelled> {
  var _on = false;

  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: const GlassTraitsOverrideData(onOffSwitchLabels: true),
    child: GlassSwitch(
      value: _on,
      onChanged: (on) => setState(() => _on = on),
      semanticLabel: 'Heating',
    ),
  );
}
// #enddocregion

const demo = Demo(child: Labelled(), height: 240, zoom: 3);
