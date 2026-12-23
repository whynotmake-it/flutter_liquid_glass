import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
// #docregion look
class const TripPhoto({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassTheme.merge(
    brightness: Brightness.dark,
    child: Stack(
      alignment: const Alignment(0, 0.8),
      children: [
        Positioned.fill(
          child: Image(image: Photo.alpine.image, fit: .cover),
        ),
        const RoundButtons(ink: Color(0xFFFFFFFF)),
      ],
    ),
  );
}
// #enddocregion look
// #enddocregion

class const RoundButtons({super.key, required final Color ink})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 14,
      children: [
        for (final icon in [
          CupertinoIcons.heart,
          CupertinoIcons.share,
          CupertinoIcons.map,
        ])
          LiquidGlass(
            shape: const LiquidOval(),
            child: SizedBox.square(
              dimension: 68,
              child: Icon(icon, size: 28, color: ink),
            ),
          ),
      ],
    ),
  );
}

class const TripNotes({super.key}) extends StatelessWidget {
  static const _ink = Color(0xFF14211C);

  @override
  Widget build(BuildContext context) => const LiquidGlassTheme(
    data: LiquidGlassThemeData(brightness: Brightness.light),
    child: ColoredBox(
      color: Color(0xFFF4F7F5),
      child: Stack(
        alignment: Alignment(0, 0.8),
        children: [
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Text(
                'Day 2. Up at five for the ridge, soup at the hut, '
                'down by the north side before the rain came in. Boots dry '
                'by the stove.',
                style: TextStyle(fontSize: 20, height: 1.6, color: _ink),
              ),
            ),
          ),
          RoundButtons(ink: _ink),
        ],
      ),
    ),
  );
}

const demo = Demo(
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(child: TripPhoto()),
      Expanded(child: TripNotes()),
    ],
  ),
  frame: DemoFrame.bare,
  height: 340,
  narrowest: 470,
);
