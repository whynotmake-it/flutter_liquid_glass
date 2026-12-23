import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Weather({super.key}) extends StatefulWidget {
  @override
  State<Weather> createState() => _WeatherState();
}

class _WeatherState() extends State<Weather> {
  static const _places = [
    ('Menorca', CupertinoIcons.sun_max, Photo.coast, '24'),
    ('Louise', CupertinoIcons.snow, Photo.alpine, '-3'),
    ('Merzouga', CupertinoIcons.wind, Photo.dunes, '38'),
    ('Abisko', CupertinoIcons.moon_stars, Photo.aurora, '-14'),
  ];

  final _pages = PageController();
  var _place = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _show(int place) => _pages.animateToPage(
    place,
    duration: const Duration(milliseconds: 450),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) => GlassFloatingTabBar(
    tabBar: GlassTabBar(
      selectedIndex: _place,
      onDestinationSelected: _show,
      destinations: [
        for (final (name, glyph, _, _) in _places)
          GlassTabDestination(icon: Icon(glyph), label: Text(name)),
      ],
    ),
    child: PageView(
      controller: _pages,
      onPageChanged: (place) => setState(() => _place = place),
      children: [
        for (final (name, _, photo, degrees) in _places)
          Forecast(name, photo, degrees),
      ],
    ),
  );
}

class const Forecast(
  final String place,
  final Photo photo,
  final String degrees, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      image: DecorationImage(image: photo.image, fit: BoxFit.cover),
    ),
    child: DefaultTextStyle.merge(
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Color(0xFFFFFFFF),
        shadows: [Shadow(blurRadius: 30)],
      ),
      child: Column(
        children: [
          const SizedBox(height: 90),
          Text(place, style: const TextStyle(fontSize: 30)),
          Text(
            degrees,
            style: const TextStyle(fontSize: 96, fontWeight: FontWeight.w300),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: Weather(), frame: DemoFrame.phone);
