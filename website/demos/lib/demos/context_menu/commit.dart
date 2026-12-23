import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlacesPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Places')),
    child: GlassContentScroll(
      child: Builder(
        builder: (context) => GridView.count(
          crossAxisCount: 2,
          padding: MediaQuery.paddingOf(context) + const EdgeInsets.all(16),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [
            for (final photo in Photo.values) PlaceCard(photo),
          ],
        ),
      ),
    ),
  );
}

class const PlaceCard(final Photo photo, {super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassContextMenu(
    onPreviewPressed: (preview) => Navigator.of(context).push(
      GlassPageRoute<void>(
        source: preview,
        builder: (context) => PlacePage(photo),
      ),
    ),
    menuChildren: [
      GlassMenuItem(
        title: 'Add to a trip',
        icon: const Icon(CupertinoIcons.plus),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Share',
        icon: const Icon(CupertinoIcons.share),
        onPressed: () {},
      ),
    ],
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(22),
      child: Image(
        image: photo.image,
        semanticLabel: photo.name,
        fit: BoxFit.cover,
      ),
    ),
  );
  // #enddocregion look
}

class const PlacePage(final Photo photo, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(),
    child: SizedBox.expand(
      child: Image(
        image: photo.image,
        semanticLabel: photo.name,
        fit: BoxFit.cover,
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: PlacesPage(), frame: DemoFrame.phone);
