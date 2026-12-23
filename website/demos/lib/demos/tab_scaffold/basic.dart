import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tab_scaffold/_photos.dart';
import 'package:glass_docs_demos/demos/tab_scaffold/_window.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PhotosApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    layout: const GlassTabLayoutPolicy.desktop(),
    tabs: [
      GlassTab(
        id: 'library',
        icon: const Icon(CupertinoIcons.photo),
        selectedIcon: const Icon(CupertinoIcons.photo_fill),
        label: const Text('Library'),
        builder: (context) => const PhotoGrid('Library'),
      ),
      GlassTab(
        id: 'places',
        icon: const Icon(CupertinoIcons.map),
        selectedIcon: const Icon(CupertinoIcons.map_fill),
        label: const Text('Places'),
        badge: const GlassBadge.count(3),
        builder: (context) => const PhotoGrid('Places', from: 2),
      ),
      GlassTab(
        id: 'shared',
        icon: const Icon(CupertinoIcons.person_2),
        selectedIcon: const Icon(CupertinoIcons.person_2_fill),
        label: const Text('Shared'),
        builder: (context) => const PhotoGrid('Shared', from: 4),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: AppWindow(child: PhotosApp()),
  frame: DemoFrame.bare,
  width: 1000,
  height: 620,
);
