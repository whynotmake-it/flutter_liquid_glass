import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ConcertsPage({super.key}) extends StatelessWidget {
  static const _concerts = [
    ('Goldberg Variations', 'Thursday, 19:30'),
    ('Kind of Blue, live', 'Friday, 21:00'),
    ('Steve Reich at 90', 'Saturday, 20:00'),
    ('Fado night', 'Sunday, 18:00'),
    ('Organ at noon', 'Monday, 12:00'),
    ('Two pianos', 'Tuesday, 19:00'),
    ('Songs without words', 'Wednesday, 20:30'),
    ('Gamelan in the yard', 'Friday, 18:30'),
    ('The last cassette', 'Saturday, 22:00'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    // #docregion look
    navigationBar: GlassNavigationBar(
      style: GlassNavigationBar.styleFrom(
        foregroundColor: const GlassDynamicColor.withBrightness(
          color: Color(0xFF7A1E3A),
          darkColor: Color(0xFFFFC2D1),
        ),
        largeTitleTextStyle: const TextStyle(
          fontSize: 38,
          fontWeight: FontWeight.w300,
          letterSpacing: -1,
        ),
        glass: const Glass.regular(tint: Color(0x40E0446E)),
        prominentColor: const Color(0xFFC2185B),
      ),
      largeTitle: const Text('Concerts'),
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.search),
          semanticLabel: 'Search',
          onPressed: () {},
        ),
        GlassBarButton.prominent(
          icon: const Icon(CupertinoIcons.ticket),
          semanticLabel: 'My tickets',
          onPressed: () {},
        ),
      ],
    ),
    // #enddocregion look
    child: GlassContentScroll(
      child: ListView(
        children: [
          Image(image: Photo.city.image, height: 160, fit: BoxFit.cover),
          for (final (name, time) in _concerts)
            GlassListRow(title: Text(name), subtitle: Text(time)),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: ConcertsPage(),
  frame: DemoFrame.phone,
  height: 300,
);
