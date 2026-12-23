import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RecipeTitle({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassTextField(
    placeholder: 'Lemon cake',
    style: GlassTextField.styleFrom(
      borderStyle: GlassTextFieldBorderStyle.filled,
      backgroundColor: const Color(0xFFFFE9A8),
      foregroundColor: const Color(0xFF4A2B00),
      placeholderColor: const Color(0x804A2B00),
      cursorColor: const Color(0xFFE0561B),
      textStyle: const TextStyle(fontWeight: FontWeight.w600),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: RecipeTitle(), height: 300, zoom: 2.6);
