import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/season_bar.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DuneYear({super.key}) extends StatefulWidget {
  @override
  State<DuneYear> createState() => _DuneYearState();
}

class _DuneYearState() extends State<DuneYear> {
  static const _seasons = [
    ('Spring', CupertinoIcons.tree, 'Tamarisk in flower, sand in the wind'),
    (
      'Summer',
      CupertinoIcons.sun_max_fill,
      'Walk before eight or not at all',
    ),
    ('Autumn', CupertinoIcons.wind, 'The best weeks for the long crossing'),
    ('Winter', CupertinoIcons.snow, 'Frost on the crests at sunrise'),
  ];

  var _season = 0;

  @override
  Widget build(BuildContext context) {
    final (name, _, note) = _seasons[_season];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PhotoText('$name in the dunes', size: 22, weight: FontWeight.w700),
        const SizedBox(height: 4),
        PhotoText(note),
        const SizedBox(height: 26),
        GlassTabBar(
          selectedIndex: _season,
          onDestinationSelected: (season) => setState(() => _season = season),
          style: SeasonBar.styleFor(_seasons.length),
          destinations: [
            for (final (name, icon, _) in _seasons)
              GlassTabDestination(
                id: name,
                icon: Icon(icon),
                label: Text(name),
              ),
          ],
        ),
      ],
    );
  }
}
// #enddocregion

const demo = Demo(
  child: DuneYear(),
  backdrop: Backdrop.dunes,
  brightness: Brightness.dark,
  height: 380,
  zoom: 1.9,
);
