import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CoastWindow({super.key}) extends StatefulWidget {
  @override
  State<CoastWindow> createState() => _CoastWindowState();
}

class _CoastWindowState() extends State<CoastWindow> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showLayers());
  }

  // #docregion look
  void _showLayers() => unawaited(
    showGlassSheet<void>(
      context: context,
      sizing: GlassSheetSizing.form,
      placement: GlassSheetPlacement.trailing,
      detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      largestUndimmedDetent: GlassSheetDetent.large,
      showDragHandle: true,
      semanticLabel: 'Map layers',
      style: const GlassSheetStyle(formSize: Size(340, 620)),
      builder: (context) => const MapLayers(),
    ),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) =>
      Image(image: Photo.coast.image, fit: BoxFit.cover);
}

class const MapLayers({super.key}) extends StatelessWidget {
  static const _layers = [
    (CupertinoIcons.wind, 'Wind', '12 kn'),
    (CupertinoIcons.drop, 'Tide', 'Rising'),
    (CupertinoIcons.thermometer, 'Water', '17 C'),
    (CupertinoIcons.sun_max, 'Sunset', '20:41'),
  ];

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(top: 22),
    children: [
      GlassListSection(
        header: const Text('Layers'),
        children: [
          for (final (icon, layer, now) in _layers)
            GlassListRow(
              leading: Icon(icon),
              title: Text(layer),
              detail: Text(now),
              onPressed: () {},
            ),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: CoastWindow(), frame: DemoFrame.window);
