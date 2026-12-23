import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const WifiSwitch({super.key}) extends StatefulWidget {
  @override
  State<WifiSwitch> createState() => _WifiSwitchState();
}

class _WifiSwitchState() extends State<WifiSwitch> {
  var _on = false;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSwitch(
    value: _on,
    onChanged: (on) => setState(() => _on = on),
    semanticLabel: 'Wi-Fi',
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: WifiSwitch(), height: 300, zoom: 3);
