import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlayerPage({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.86),
    child: GlassButton(
      onPressed: () => showGlassSheet<void>(
        context: context,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        showDragHandle: true,
        semanticLabel: 'Up next',
        style: const GlassSheetStyle(
          backgroundColor: GlassColors.systemGroupedBackground,
        ),
        builder: (context) => const UpNext(),
      ),
      child: const Text('Up next'),
    ),
  );
  // #enddocregion look
}

class const UpNext({super.key}) extends StatelessWidget {
  static const _songs = [
    'Paper lanterns',
    'Slow tide',
    'Northbound',
    'Glasshouse',
    'Salt and cedar',
    'Second sunrise',
    'Low orbit',
    'The long way down',
    'Harbour lights',
    'Winter bees',
    'Static garden',
    'Half a mile',
    'Copper rain',
    'Small hours',
    'Driftwood',
    'Last tram home',
  ];

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(top: 22, bottom: 40),
    children: [
      GlassListSection(
        header: const Text('Up next'),
        children: [
          for (final song in _songs)
            GlassListRow(
              leading: const Icon(CupertinoIcons.music_note),
              title: Text(song),
              onPressed: () {},
            ),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: PlayerPage(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.aurora,
);
