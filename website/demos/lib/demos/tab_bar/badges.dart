import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Badges({super.key}) extends StatefulWidget {
  @override
  State<Badges> createState() => _BadgesState();
}

class _BadgesState() extends State<Badges> {
  var _selected = 0;

  @override
  Widget build(BuildContext context) => GlassTabBar(
    selectedIndex: _selected,
    onDestinationSelected: (index) => setState(() => _selected = index),
    // #docregion look
    destinations: const [
      GlassTabDestination(
        icon: Icon(CupertinoIcons.tray),
        label: Text('Inbox'),
        badge: GlassBadge.count(12),
      ),
      GlassTabDestination(
        icon: Icon(CupertinoIcons.calendar),
        label: Text('Plans'),
        badge: GlassBadge.text('New'),
      ),
      GlassTabDestination(
        icon: Icon(CupertinoIcons.cloud_download),
        label: Text('Files'),
        badge: GlassBadge.indicator(),
      ),
    ],
    // #enddocregion look
  );
}
// #enddocregion

const demo = Demo(
  child: Badges(),
  backdrop: Backdrop.dunes,
  height: 320,
  zoom: 2.1,
);
