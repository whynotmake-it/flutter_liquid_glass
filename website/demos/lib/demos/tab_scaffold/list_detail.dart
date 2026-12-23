import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tab_scaffold/_window.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const HikesApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    tabs: [
      // #docregion look
      GlassTab(
        id: 'hikes',
        icon: const Icon(CupertinoIcons.map),
        selectedIcon: const Icon(CupertinoIcons.map_fill),
        label: const Text('Hikes'),
        builder: (context) => const HikeList(),
        detailPlaceholderBuilder: (context) => const HikePhoto(
          Photo.alpine,
          'Where to next?',
        ),
      ),
      // #enddocregion look
      GlassTab(
        id: 'log',
        icon: const Icon(CupertinoIcons.book),
        selectedIcon: const Icon(CupertinoIcons.book_fill),
        label: const Text('Log'),
        builder: (context) => const HikeList(),
      ),
    ],
  );
}

class const HikeList({super.key}) extends StatelessWidget {
  static const _hikes = [
    (Photo.alpine, 'Plain of Six Glaciers', '13.8 km'),
    (Photo.coast, 'Cami de Cavalls', '9.4 km'),
    (Photo.dunes, 'Erg Chebbi rim', '6.1 km'),
    (Photo.bloom, 'Bulb fields loop', '11 km'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Hikes')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final (photo, name, distance) in _hikes)
            GlassListRow(
              leading: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(10),
                child: Image(
                  image: photo.image,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                ),
              ),
              title: Text(name),
              subtitle: Text(distance),
              // #docregion open
              onPressed: () => GlassTabStack.of(context).push(
                GlassPage<void>(child: HikePage(photo, name)),
              ),
              // #enddocregion open
            ),
        ],
      ),
    ),
  );
}

class const HikePage(final Photo photo, final String name, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(),
    child: HikePhoto(photo, name),
  );
}

class const HikePhoto(final Photo photo, final String title, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(28, 76, 28, 28),
    alignment: Alignment.topLeft,
    decoration: BoxDecoration(
      image: DecorationImage(image: photo.image, fit: BoxFit.cover),
    ),
    child: Text(
      title,
      style: const TextStyle(
        color: Color(0xFFFFFFFF),
        fontSize: 34,
        fontWeight: FontWeight.w700,
        shadows: [Shadow(blurRadius: 24)],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: TitleBarRoom(child: HikesApp()),
  frame: DemoFrame.window,
  height: 600,
);
