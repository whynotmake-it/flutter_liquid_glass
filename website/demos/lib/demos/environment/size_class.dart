import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/environment/_window.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TrailsPage({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Trails'),
      leading: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
          semanticLabel: 'Filter',
          onPressed: () {},
        ),
      ],
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.plus),
          semanticLabel: 'Add a trail',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassEnvironment.of(context).isRegularWidth
        ? const Row(
            children: [
              SizedBox(width: 320, child: TrailList()),
              Expanded(child: TrailMap()),
            ],
          )
        : const TrailList(),
  );
  // #enddocregion look
}

class const TrailList({super.key}) extends StatelessWidget {
  static const _trails = {
    'Ridge loop': '11 km, 640 m up',
    'Lake path': '6 km, flat',
    'Old pass': '18 km, 1200 m up',
    'Two huts': '14 km, 820 m up',
    'Larch wood': '4 km, 90 m up',
  };

  @override
  Widget build(BuildContext context) => GlassContentScroll(
    child: ListView(
      children: [
        GlassListSection(
          children: [
            for (final MapEntry(key: name, value: facts) in _trails.entries)
              GlassListRow(
                leading: const Icon(CupertinoIcons.map_pin_ellipse),
                title: Text(name),
                subtitle: Text(facts),
                onPressed: () {},
              ),
          ],
        ),
      ],
    ),
  );
}

class const TrailMap({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      top: MediaQuery.paddingOf(context).top + 8,
      right: 16,
      bottom: 16,
    ),
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(18),
      child: Image(
        image: Photo.alpine.image,
        height: double.infinity,
        fit: BoxFit.cover,
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Padding(
    padding: EdgeInsets.fromLTRB(40, 36, 40, 44),
    child: DeskWindow(child: TrailsPage()),
  ),
  frame: DemoFrame.window,
  backdrop: Backdrop.dunes,
  height: 600,
);
