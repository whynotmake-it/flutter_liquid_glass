import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RecipeSearch({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSearchField(
    placeholder: 'What do you have?',
    style: GlassSearchField.styleFrom(
      backgroundColor: const Color(0xFFE0561B),
      foregroundColor: const Color(0xFFFFFFFF),
      placeholderColor: const Color(0xCCFFFFFF),
      iconColor: const Color(0xFFFFE9A8),
      cursorColor: const Color(0xFFFFE9A8),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: RecipeSearch(),
  backdrop: Backdrop.bloom,
  height: 300,
  zoom: 2.4,
);
