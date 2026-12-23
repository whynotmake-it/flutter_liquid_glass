import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Tints({super.key}) extends StatelessWidget {
  // #docregion look
  static const _glass = {
    'Glass.regular()': Glass.regular(),
    'Glass.clear()': Glass.clear(),
    'regular, systemOrange': Glass.regular(tint: GlassColors.systemOrange),
    'clear, systemOrange': Glass.clear(tint: GlassColors.systemOrange),
  };
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 14,
    runSpacing: 14,
    alignment: WrapAlignment.center,
    children: [
      for (final MapEntry(key: name, value: glass) in _glass.entries)
        SizedBox(
          width: 150,
          child: Column(
            spacing: 8,
            children: [
              GlassSurface(
                glass: glass,
                shape: const LiquidRoundedSuperellipse(radius: 30),
                child: const SizedBox(
                  height: 110,
                  child: Center(
                    child: Icon(
                      CupertinoIcons.sun_max_fill,
                      size: 40,
                      color: Color(0xFFFFFFFF),
                    ),
                  ),
                ),
              ),
              Text(
                name,
                style: const TextStyle(
                  color: Color(0xFFFFFFFF),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Tints(),
  backdrop: Backdrop.alpine,
  height: 260,
  zoom: 1.1,
);
