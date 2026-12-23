import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DashboardTiles({super.key}) extends StatefulWidget {
  @override
  State<DashboardTiles> createState() => _DashboardTilesState();
}

class _DashboardTilesState() extends State<DashboardTiles> {
  static const _icons = {
    'Wind': CupertinoIcons.wind,
    'Humidity': CupertinoIcons.drop,
    'Sunrise': CupertinoIcons.sunrise,
    'Moon': CupertinoIcons.moon,
    'Air quality': CupertinoIcons.leaf_arrow_circlepath,
  };

  final _shown = ['Wind', 'Humidity', 'Sunrise'];
  final _hidden = ['Moon', 'Air quality'];

  // #docregion look
  void _move(String tile, List<String> from, List<String> to) => withSpring(
    Spring.smooth,
    () => setState(() {
      from.remove(tile);
      to.add(tile);
    }),
  );

  @override
  Widget build(BuildContext context) => GlassListEditing<String>(
    editing: true,
    child: ListView(
      padding: EdgeInsets.zero,
      children: [
        GlassListSection(
          header: const Text('Shown'),
          ids: [..._shown],
          onReorderItem: (from, to) =>
              setState(() => _shown.insert(to, _shown.removeAt(from))),
          children: [
            for (final tile in _shown)
              GlassListRow(
                leading: Icon(_icons[tile]),
                title: Text(tile),
                accessories: [
                  GlassListAccessory.delete(
                    onPressed: () => _move(tile, _shown, _hidden),
                  ),
                ],
              ),
          ],
        ),
        // #enddocregion look
        GlassListSection(
          header: const Text('More'),
          ids: [..._hidden],
          children: [
            for (final tile in _hidden)
              GlassListRow(
                leading: Icon(_icons[tile]),
                title: Text(tile),
                accessories: [
                  GlassListAccessory.insert(
                    onPressed: () => _move(tile, _hidden, _shown),
                  ),
                ],
              ),
          ],
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 390, height: 450, child: DashboardTiles()),
  height: 585,
  zoom: 1.3,
  padding: EdgeInsets.zero,
);
