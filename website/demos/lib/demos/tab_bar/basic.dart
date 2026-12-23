import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TravelApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    tabs: [
      GlassTab(
        id: 'explore',
        icon: const Icon(CupertinoIcons.compass),
        selectedIcon: const Icon(CupertinoIcons.compass_fill),
        label: const Text('Explore'),
        builder: (context) => const PhotoFeed([
          (Photo.coast, 'Cala Morell'),
          (Photo.bloom, 'Tulip fields'),
          (Photo.aurora, 'Northern lights'),
        ]),
      ),
      GlassTab(
        id: 'trips',
        icon: const Icon(CupertinoIcons.airplane),
        label: const Text('Trips'),
        builder: (context) => const PhotoFeed([
          (Photo.alpine, 'Lake Louise'),
          (Photo.dunes, 'Erg Chebbi'),
          (Photo.city, 'Osaka'),
        ]),
      ),
      GlassTab(
        id: 'saved',
        icon: const Icon(CupertinoIcons.heart),
        selectedIcon: const Icon(CupertinoIcons.heart_fill),
        label: const Text('Saved'),
        builder: (context) => const PhotoFeed([
          (Photo.dunes, 'Erg Chebbi'),
          (Photo.coast, 'Cala Morell'),
          (Photo.alpine, 'Lake Louise'),
        ]),
      ),
      GlassTab(
        id: 'you',
        icon: const Icon(CupertinoIcons.person),
        selectedIcon: const Icon(CupertinoIcons.person_fill),
        label: const Text('You'),
        builder: (context) => const PhotoFeed([
          (Photo.aurora, 'Northern lights'),
          (Photo.city, 'Osaka'),
          (Photo.bloom, 'Tulip fields'),
        ]),
      ),
    ],
  );
}

class const PhotoFeed(final List<(Photo, String)> places, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    child: GlassContentScroll(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          for (final (photo, name) in places)
            Container(
              height: 440,
              padding: const EdgeInsets.all(20),
              alignment: Alignment.bottomLeft,
              decoration: BoxDecoration(
                image: DecorationImage(image: photo.image, fit: BoxFit.cover),
              ),
              child: Text(
                name,
                style: const TextStyle(
                  color: Color(0xFFFFFFFF),
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  shadows: [Shadow(blurRadius: 24)],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: TravelApp(), frame: DemoFrame.phone);
