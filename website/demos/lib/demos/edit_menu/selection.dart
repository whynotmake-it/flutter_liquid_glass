import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Recipe({super.key}) extends StatefulWidget {
  @override
  State<Recipe> createState() => _RecipeState();
}

class _RecipeState() extends State<Recipe> {
  final _step = TextEditingController(
    text: 'Fold in the flour, then the peel of two lemons.',
  );

  @override
  void dispose() {
    _step.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassTextField(
    controller: _step,
    maxLines: null,
    style: GlassTextField.styleFrom(
      borderStyle: GlassTextFieldBorderStyle.roundedRect,
      textStyle: const TextStyle(fontSize: 20),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Recipe(),
  height: 440,
  zoom: 2.2,
  padding: EdgeInsets.fromLTRB(24, 90, 24, 0),
);
