import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoColors, CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const Postcards({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label = CupertinoColors.label.resolveFrom(context);
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final photo in Photo.values)
              Image(image: photo.image, width: 400, fit: BoxFit.cover),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(28),
          // #docregion look
          child: LiquidGlassLayer(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                LiquidGlass(
                  shape: LiquidRoundedSuperellipse.capsule,
                  child: SizedBox(
                    width: 220,
                    height: 72,
                    child: Center(
                      child: Text(
                        'Postcards',
                        style: TextStyle(
                          color: label,
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                LiquidGlass(
                  shape: const LiquidOval(),
                  child: SizedBox.square(
                    dimension: 72,
                    child: Icon(CupertinoIcons.heart, size: 30, color: label),
                  ),
                ),
              ],
            ),
          ),
          // #enddocregion look
        ),
      ],
    );
  }
}
// #enddocregion

const demo = Demo(
  child: Postcards(),
  frame: DemoFrame.bare,
  height: 380,
  narrowest: 370,
);
