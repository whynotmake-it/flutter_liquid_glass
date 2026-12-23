import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Recipe({super.key}) extends StatefulWidget {
  @override
  State<Recipe> createState() => _RecipeState();
}

class _RecipeState() extends State<Recipe> {
  var _step = 0;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 10,
    children: [
      Text(
        'Step ${_step + 1} of 20',
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      // #docregion look
      GlassPageControl(
        count: 20,
        page: _step,
        onChanged: (step) => setState(() => _step = step),
        semanticLabel: 'Steps',
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Recipe(),
  backdrop: Backdrop.aurora,
  height: 330,
  zoom: 3,
);
