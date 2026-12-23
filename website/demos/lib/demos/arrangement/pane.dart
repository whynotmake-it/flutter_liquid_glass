import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SafeAreas({super.key}) extends StatelessWidget {
  static const _insets = EdgeInsets.fromLTRB(48, 0, 48, 20);

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(padding: _insets, viewPadding: _insets),
    child: const Column(
      spacing: 14,
      children: [
        Expanded(
          child: Row(
            spacing: 2,
            children: [
              Expanded(child: Inset('In a Row')),
              Expanded(child: Inset('In a Row')),
            ],
          ),
        ),
        Expanded(
          // #docregion look
          child: Row(
            spacing: 2,
            children: [
              Expanded(
                child: GlassPane(right: false, child: Inset('In a GlassPane')),
              ),
              Expanded(
                child: GlassPane(left: false, child: Inset('In a GlassPane')),
              ),
            ],
          ),
          // #enddocregion look
        ),
      ],
    ),
  );
}

class const Inset(final String label, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFF08A5D),
    child: SafeArea(
      child: ColoredBox(
        color: const Color(0xFFFFF4E6),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF3A2A20), fontSize: 19),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: ColoredBox(color: Color(0xFFFFFFFF), child: SafeAreas()),
  frame: DemoFrame.bare,
  height: 300,
  brightness: Brightness.light,
);
