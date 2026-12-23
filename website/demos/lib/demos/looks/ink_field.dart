import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/ink_field.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SeedSwap({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final dark = GlassTraits.of(context).brightness == Brightness.dark;
    final accent = dark ? const Color(0xFF7BD88F) : const Color(0xFF2F7D4F);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text(
            'Join the seed swap',
            style: TextStyle(
              color: GlassDynamicColor.resolve(GlassColors.label, context),
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          // #docregion look
          InkField(label: 'Your name', accent: accent),
          InkField(label: 'What you grow', accent: accent),
          // #enddocregion look
        ],
      ),
    );
  }
}
// #enddocregion

const demo = Demo(
  child: SeedSwap(),
  height: 420,
  zoom: 2,
  padding: EdgeInsets.all(16),
);
