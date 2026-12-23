import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TripsPage({super.key}) extends StatelessWidget {
  static const _trips = [
    ('Big Sur', '3 days in October', Photo.coast),
    ('Dolomites', 'Hut to hut, 62 km', Photo.alpine),
    ('Merzouga', 'Two nights in the sand', Photo.dunes),
    ('Tromso', 'Waiting for the lights', Photo.aurora),
    ('Chicago', 'A long weekend', Photo.city),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Trips'),
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.plus),
          semanticLabel: 'New trip',
          onPressed: () {},
        ),
      ],
    ),
    toolbar: GlassToolbar(
      items: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.map),
          semanticLabel: 'Map',
          onPressed: () {},
        ),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.heart),
          semanticLabel: 'Favorites',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarButton(label: const Text('Plan a trip'), onPressed: () {}),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final (name, note, photo) in _trips)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: TripCard(name: name, note: note, photo: photo),
            ),
        ],
      ),
    ),
  );
}

class const TripCard({
  required final String name,
  required final String note,
  required final Photo photo,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(26),
    child: SizedBox(
      height: 220,
      child: DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(image: photo.image, fit: BoxFit.cover),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Color(0xFFFFFFFF)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(note),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: TripsPage(), frame: DemoFrame.phone);
