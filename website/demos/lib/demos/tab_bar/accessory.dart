import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tab_bar/_records.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const MusicApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown,
    bottomAccessory: const NowPlaying(),
    tabs: [
      GlassTab(
        id: 'records',
        icon: const Icon(CupertinoIcons.music_albums),
        selectedIcon: const Icon(CupertinoIcons.music_albums_fill),
        label: const Text('Records'),
        builder: (context) => const Records('Records'),
      ),
      GlassTab(
        id: 'radio',
        icon: const Icon(CupertinoIcons.dot_radiowaves_left_right),
        label: const Text('Radio'),
        builder: (context) => const Records('Radio', from: 2),
      ),
      GlassTab(
        id: 'mixes',
        icon: const Icon(CupertinoIcons.shuffle),
        label: const Text('Mixes'),
        builder: (context) => const Records('Mixes', from: 4),
      ),
    ],
  );
}

// #docregion look
class const NowPlaying({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final placement = GlassTabBar.accessoryPlacementOf(context);
    return Row(
      children: [
        ClipRSuperellipse(
          borderRadius: BorderRadius.circular(8),
          child: Image(image: Photo.aurora.image, width: 32, height: 32),
        ),
        const SizedBox(width: 10),
        const Expanded(child: Text('Polar Night', maxLines: 1)),
        const Icon(CupertinoIcons.pause_fill, size: 20),
        if (placement == GlassTabAccessoryPlacement.expanded) ...[
          const SizedBox(width: 18),
          const Icon(CupertinoIcons.forward_fill, size: 22),
        ],
      ],
    );
  }
}
// #enddocregion look
// #enddocregion

const demo = Demo(child: MusicApp(), frame: DemoFrame.phone);
