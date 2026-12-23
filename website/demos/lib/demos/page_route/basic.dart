import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TripsPage({super.key}) extends StatelessWidget {
  static const _trips = [
    (Photo.coast, 'Big Sur'),
    (Photo.dunes, 'Erg Chebbi'),
    (Photo.alpine, 'Dolomites'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Trips'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.add),
          semanticLabel: 'Add a trip',
          onPressed: () {},
        ),
        GlassBarItem(
          icon: const Icon(CupertinoIcons.ellipsis),
          semanticLabel: 'More',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final (photo, name) in _trips)
            GestureDetector(
              onTap: () => unawaited(
                Navigator.of(context).push(
                  GlassPageRoute<void>(
                    title: name,
                    builder: (context) => TripPage(photo, name),
                  ),
                ),
              ),
              child: TripCard(photo, name),
            ),
        ],
      ),
    ),
  );
}

class const TripPage(final Photo photo, final String name, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: const GlassTraitsOverrideData(brightness: Brightness.dark),
    child: GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: Text(name),
        trailing: [
          GlassBarItem(
            icon: const Icon(CupertinoIcons.ellipsis),
            semanticLabel: 'More',
            onPressed: () {},
          ),
        ],
      ),
      toolbar: GlassToolbar(
        items: [
          GlassBarItem(
            icon: const Icon(CupertinoIcons.map),
            semanticLabel: 'Map',
            onPressed: () {},
          ),
          const GlassBarSpacer.flexible(),
          GlassBarItem.prominent(
            label: const Text('Start'),
            onPressed: () {},
          ),
        ],
      ),
      child: SizedBox.expand(
        child: Image(image: photo.image, fit: BoxFit.cover),
      ),
    ),
  );
}
// #enddocregion

class const TripCard(final Photo photo, final String name, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: 200,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(image: photo.image, fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x99000000)],
                ),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.bottomStart,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  name,
                  style: const TextStyle(
                    color: Color(0xFFFFFFFF),
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

const demo = Demo(child: TripsPage(), frame: DemoFrame.phone);
