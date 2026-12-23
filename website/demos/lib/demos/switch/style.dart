import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Tinted({super.key}) extends StatefulWidget {
  @override
  State<Tinted> createState() => _TintedState();
}

class _TintedState() extends State<Tinted> {
  var _on = true;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSwitch(
    value: _on,
    onChanged: (on) => setState(() => _on = on),
    semanticLabel: 'Night light',
    style: GlassSwitch.styleFrom(
      activeTrackColor: const Color(0xFF5B4BD6),
      thumbColor: const Color(0xFFFFF3D6),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: Tinted(), height: 300, zoom: 3);
