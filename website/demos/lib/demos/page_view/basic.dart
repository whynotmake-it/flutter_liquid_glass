import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Forecast({super.key}) extends StatelessWidget {
  static const _places = [
    (Photo.coast, 'Big Sur', '17', CupertinoIcons.cloud_sun_fill),
    (Photo.alpine, 'Cortina', '-4', CupertinoIcons.snow),
    (Photo.city, 'Osaka', '11', CupertinoIcons.cloud_drizzle_fill),
    (Photo.dunes, 'Merzouga', '24', CupertinoIcons.sun_max_fill),
  ];

  @override
  Widget build(BuildContext context) => GlassPageView(
    semanticLabel: 'Places',
    children: [
      for (final (photo, name, degrees, sky) in _places)
        Stack(
          fit: StackFit.expand,
          children: [
            Image(image: photo.image, fit: BoxFit.cover),
            Center(child: _Weather(name, degrees, sky)),
          ],
        ),
    ],
  );
}

class const _Weather(
  final String name,
  final String degrees,
  final IconData sky,
) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassSurface(
    shape: const LiquidRoundedSuperellipse(radius: 32),
    child: SizedBox(
      width: 260,
      height: 150,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 14,
            children: [
              Icon(sky, size: 44),
              Text('$degrees\u00B0', style: const TextStyle(fontSize: 60)),
            ],
          ),
          Text(name, style: const TextStyle(fontSize: 19)),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: Forecast(), frame: DemoFrame.bare, height: 400);
