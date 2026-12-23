import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BorderStyles({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 14,
    children: [
      // #docregion look
      for (final border in GlassTextFieldBorderStyle.values)
        GlassTextField(
          placeholder: border.name,
          style: GlassTextField.styleFrom(borderStyle: border),
        ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(child: BorderStyles(), height: 460, zoom: 1.7);
