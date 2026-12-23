import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart' show MotionNumericText;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Servings({super.key}) extends StatefulWidget {
  @override
  State<Servings> createState() => _ServingsState();
}

class _ServingsState() extends State<Servings> {
  var _servings = 4.0;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 20,
    children: [
      GlassDefaultTextStyle(
        role: GlassTextRole.largeTitle,
        style: const TextStyle(fontWeight: FontWeight.w600),
        child: MotionNumericText('${_servings.round()}'),
      ),
      GlassStepper(
        value: _servings,
        min: 1,
        max: 12,
        semanticLabel: 'Servings',
        onChanged: (servings) => setState(() => _servings = servings),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: Servings(), height: 260, zoom: 2.4);
