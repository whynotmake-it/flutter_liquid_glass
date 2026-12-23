import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Postcards({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    tabs: [
      GlassTab(
        id: 'places',
        icon: const Icon(CupertinoIcons.photo_on_rectangle),
        label: const Text('Places'),
        builder: (context) => const PlacesPage(skip: 1),
      ),
      GlassTab(
        id: 'saved',
        icon: const Icon(CupertinoIcons.heart),
        label: const Text('Saved'),
        builder: (context) => const PlacesPage(title: 'Saved', skip: 3),
      ),
      GlassTab(
        id: 'you',
        icon: const Icon(CupertinoIcons.person),
        label: const Text('You'),
        builder: (context) => const PlacesPage(title: 'You', skip: 2),
      ),
    ],
  );
}

class const PlacesPage({
  final String title = 'Places',
  final int skip = 0,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      largeTitle: Text(title),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.add),
          semanticLabel: 'New postcard',
          onPressed: () => showGlassSheet<void>(
            context: context,
            detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
            builder: (context) => const Center(child: Text('Dear all,')),
          ),
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final photo in Photo.values.skip(skip))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(28),
                child: Image(
                  image: photo.image,
                  height: 230,
                  fit: BoxFit.cover,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: Postcards(), frame: DemoFrame.phone);
