import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion look
class const Tray({
  required final double inner,
  required final String label,
  super.key,
}) extends StatelessWidget {
  static const radius = 34.0;
  static const padding = 10.0;

  @override
  Widget build(BuildContext context) => GlassSurface(
    role: GlassRole.panel,
    shape: const LiquidRoundedSuperellipse(radius: radius),
    child: Padding(
      padding: const EdgeInsets.all(padding),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: const Color(0xFF3478F6),
          shape: LiquidRoundedSuperellipse(radius: inner),
        ),
        child: SizedBox(width: 148, height: 96, child: _Tile(label)),
      ),
    ),
  );
}
// #enddocregion look

class const _Tile(final String label) extends StatelessWidget {
  static const _white = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 8,
    children: [
      const Icon(CupertinoIcons.lightbulb_fill, color: _white),
      Text(label, style: const TextStyle(color: _white)),
    ],
  );
}

class const Trays({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Wrap(
    alignment: WrapAlignment.center,
    spacing: 20,
    runSpacing: 14,
    children: [
      Tray(inner: Tray.radius - Tray.padding, label: 'Radius 24'),
      Tray(inner: Tray.radius, label: 'Radius 34'),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Trays(),
  backdrop: Backdrop.bloom,
  height: 320,
  zoom: 1.8,
);
