import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Albums({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    tabs: [
      GlassTab(
        id: 'albums',
        icon: const Icon(CupertinoIcons.square_stack),
        selectedIcon: const Icon(CupertinoIcons.square_stack_fill),
        label: const Text('Albums'),
        builder: (context) => const AlbumPage(['Winter', 'Spring', 'Summer']),
      ),
      GlassTab(
        id: 'shared',
        icon: const Icon(CupertinoIcons.person_2),
        selectedIcon: const Icon(CupertinoIcons.person_2_fill),
        label: const Text('Shared'),
        builder: (context) => const AlbumPage(['Spring', 'Winter']),
      ),
    ],
  );
}

class const AlbumPage(final List<String> albums, {super.key})
    extends StatelessWidget {
  static const _photos = {
    'Winter': Photo.alpine,
    'Spring': Photo.bloom,
    'Summer': Photo.coast,
  };

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Albums')),
    child: GlassContentScroll(
      child: CustomScrollView(
        slivers: [
          SliverSafeArea(
            sliver: SliverList.list(
              children: [
                for (final album in albums)
                  // #docregion look
                  GestureDetector(
                    onTap: () => GlassTabStack.of(context).push(
                      GlassPage<void>(child: AlbumView(album, _photos[album]!)),
                    ),
                    // #enddocregion look
                    child: AlbumCard(album, _photos[album]!),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class const AlbumCard(final String name, final Photo photo, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 230,
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
    padding: const EdgeInsets.all(16),
    alignment: Alignment.bottomLeft,
    decoration: ShapeDecoration(
      image: DecorationImage(image: photo.image, fit: BoxFit.cover),
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(26),
      ),
    ),
    child: Text(
      name,
      style: const TextStyle(
        color: Color(0xFFFFFFFF),
        fontSize: 24,
        fontWeight: FontWeight.w700,
        shadows: [Shadow(blurRadius: 24)],
      ),
    ),
  );
}

class const AlbumView(final String name, final Photo photo, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(),
    child: Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 116),
      alignment: Alignment.bottomLeft,
      decoration: BoxDecoration(
        image: DecorationImage(image: photo.image, fit: BoxFit.cover),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 17,
          shadows: [Shadow(blurRadius: 24)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700),
            ),
            const Text('24 photos'),
          ],
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: Albums(), frame: DemoFrame.phone);
