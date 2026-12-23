import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const FullAndFake({super.key}) extends StatelessWidget {
  static const _pane = LiquidGlassLayer(
    child: LiquidGlass(
      shape: LiquidRoundedSuperellipse(radius: 40),
      child: SizedBox(width: 250, height: 150),
    ),
  );

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      _pane,
      LiquidGlassTheme.merge(
        fallback: LiquidGlassFallback.always,
        child: _pane,
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: FullAndFake(),
  backdrop: Backdrop.type,
  height: 280,
  padding: EdgeInsets.zero,
  narrowest: 510,
);
