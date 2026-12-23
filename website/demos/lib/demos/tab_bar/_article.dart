import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

/// Stories of a magazine, each a photo over its first lines.
class const Stories(final List<(Photo, String, String)> stories, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    child: GlassContentScroll(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 120),
        children: [
          for (final (photo, title, lines) in stories) ...[
            Image(image: photo.image, height: 300, fit: BoxFit.cover),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 27,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    lines,
                    style: const TextStyle(fontSize: 17, height: 1.45),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

const stories = [
  (
    Photo.alpine,
    'Three days above the treeline',
    'The hut opens at first light, and by six the kettle has been round '
        'twice. We left the lake while it was still in shadow and took the '
        'long way up, past the last of the larches.',
  ),
  (
    Photo.coast,
    'Where the road ends at the sea',
    'Bread, two lemons and a map drawn by the ferryman. The path down to the '
        'cove takes an hour and has four hundred steps, most of them kind.',
  ),
  (
    Photo.dunes,
    'What the wind writes overnight',
    'By morning every footprint is gone. Our guide reads the ridges the way '
        'others read a street sign.',
  ),
];
