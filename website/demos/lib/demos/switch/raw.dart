import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Lamp({super.key}) extends StatefulWidget {
  @override
  State<Lamp> createState() => _LampState();
}

class _LampState() extends State<Lamp> {
  var _lit = false;

  @override
  // #docregion look
  Widget build(BuildContext context) => RawGlassSwitch(
    value: _lit,
    onChanged: (lit) => setState(() => _lit = lit),
    semanticLabel: 'Lamp',
    metrics: GlassSwitchMetrics.ios.copyWith(trackSize: const Size(72, 72)),
    builder: (context, details) => GlassSurface(
      shape: const LiquidOval(),
      child: Center(
        child: ValueListenableBuilder(
          valueListenable: details.progress,
          builder: (context, light, _) => Icon(
            CupertinoIcons.lightbulb_fill,
            size: 32,
            color: Color.lerp(
              const Color(0xFFFFFFFF),
              const Color(0xFFFFB800),
              light.clamp(0.0, 1.0),
            ),
          ),
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Lamp(),
  backdrop: Backdrop.city,
  height: 300,
  zoom: 2.4,
);
