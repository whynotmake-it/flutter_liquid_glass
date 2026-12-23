import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const ReportedPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const LiquidGlassReportOverlay(
    child: Stack(
      children: [
        Seedlings(),
        Positioned(right: 20, bottom: 20, child: WaterButton()),
      ],
    ),
  );
}
// #enddocregion

class const WaterButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const LiquidGlassLayer(
    child: LiquidGlass(
      shape: LiquidRoundedSuperellipse(radius: 38),
      child: SizedBox(
        width: 190,
        height: 76,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 10,
          children: [
            Icon(CupertinoIcons.drop_fill, color: Color(0xFF12472F)),
            Text(
              'Water all',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Color(0xFF12472F),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class const Seedlings({super.key}) extends StatelessWidget {
  static const _trays = [
    ('Tomato', Color(0xFFE4572E)),
    ('Basil', Color(0xFF3A8F4B)),
    ('Lavender', Color(0xFF8367C7)),
    ('Marigold', Color(0xFFF2A541)),
    ('Cornflower', Color(0xFF2F6FDE)),
  ];

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFF1F5EE),
    child: ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 170, 20, 20),
      itemCount: 20,
      itemBuilder: (context, i) {
        final (name, color) = _trays[i % _trays.length];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFFFFFFF),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

const demo = Demo(
  child: ReportedPage(),
  frame: DemoFrame.bare,
  width: 520,
  height: 460,
  brightness: Brightness.light,
);
