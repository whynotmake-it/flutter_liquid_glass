import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const GreenhousePage({super.key}) extends StatefulWidget {
  @override
  State<GreenhousePage> createState() => _GreenhousePageState();
}

class _GreenhousePageState() extends State<GreenhousePage> {
  final _source = MotionSource(debugLabel: 'watering');

  @override
  // #docregion look
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.88),
    child: GlassZoomSource(
      source: _source,
      child: GlassButton(
        semanticLabel: 'Water the plants',
        onPressed: () => showGlassSheet<void>(
          context: context,
          source: _source,
          detents: const [GlassSheetDetent.medium],
          semanticLabel: 'Water today',
          builder: (context) => const WaterToday(),
        ),
        child: const Icon(CupertinoIcons.drop_fill),
      ),
    ),
  );
  // #enddocregion look
}

class const WaterToday({super.key}) extends StatelessWidget {
  static const _plants = [
    ('Fern', '200 ml'),
    ('Monstera', '350 ml'),
    ('Calathea', '150 ml'),
    ('Ivy', '100 ml'),
  ];

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(top: 18),
    children: [
      GlassListSection(
        header: const Text('Water today'),
        children: [
          for (final (plant, amount) in _plants)
            GlassListRow(
              leading: const Icon(CupertinoIcons.drop),
              title: Text(plant),
              detail: Text(amount),
              onPressed: () {},
            ),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: GreenhousePage(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.bloom,
  height: 620,
);
