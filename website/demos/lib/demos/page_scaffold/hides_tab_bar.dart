import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlacesApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    tabs: [
      GlassTab(
        id: 'photos',
        icon: const Icon(CupertinoIcons.photo),
        label: const Text('Photos'),
        builder: (context) => const PhotosPage(),
      ),
      GlassTab(
        id: 'albums',
        icon: const Icon(CupertinoIcons.rectangle_stack),
        label: const Text('Albums'),
        builder: (context) => const GlassPageScaffold(
          navigationBar: GlassNavigationBar(largeTitle: Text('Albums')),
          child: Center(child: Text('No albums yet')),
        ),
      ),
    ],
  );
}

class const PhotosPage({super.key}) extends StatelessWidget {
  static const _photos = [
    ('Merzouga', Photo.dunes),
    ('Big Sur', Photo.coast),
    ('Garden', Photo.bloom),
    ('Dolomites', Photo.alpine),
    ('Osaka', Photo.city),
    ('Tromso', Photo.aurora),
    ('Dolomites', Photo.alpine),
    ('Garden', Photo.bloom),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Photos')),
    child: GlassContentScroll(
      child: GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 3,
        crossAxisSpacing: 3,
        children: [
          for (final (name, photo) in _photos)
            GestureDetector(
              onTap: () => Navigator.of(context).push(
                GlassPageRoute<void>(
                  builder: (context) => PhotoPage(name: name, photo: photo),
                ),
              ),
              child: Image(image: photo.image, fit: BoxFit.cover),
            ),
        ],
      ),
    ),
  );
}

class const PhotoPage({
  required final String name,
  required final Photo photo,
  super.key,
}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageScaffold(
    hidesTabBar: true,
    navigationBar: GlassNavigationBar(
      style: GlassNavigationBar.styleFrom(brightness: Brightness.dark),
      title: Text(name),
    ),
    toolbar: GlassToolbar(
      items: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.share),
          semanticLabel: 'Share',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.trash),
          semanticLabel: 'Delete',
          onPressed: () {},
        ),
      ],
    ),
    child: Image(image: photo.image, fit: BoxFit.cover),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: PlacesApp(), frame: DemoFrame.phone);
