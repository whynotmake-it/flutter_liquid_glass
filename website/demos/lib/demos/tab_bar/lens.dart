import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Stock({super.key}) extends StatefulWidget {
  @override
  State<Stock> createState() => _StockState();
}

class _StockState() extends State<Stock> {
  var _selected = 0;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassTabBar(
    selectedIndex: _selected,
    onDestinationSelected: (index) => setState(() => _selected = index),
    destinations: const [
      GlassTabDestination(
        icon: Icon(CupertinoIcons.sun_max),
        selectedIcon: Icon(CupertinoIcons.sun_max_fill),
        label: Text('Today'),
      ),
      GlassTabDestination(
        icon: Icon(CupertinoIcons.tree),
        label: Text('Garden'),
      ),
      GlassTabDestination(
        icon: Icon(CupertinoIcons.book),
        selectedIcon: Icon(CupertinoIcons.book_fill),
        label: Text('Journal'),
      ),
    ],
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Stock(),
  backdrop: Backdrop.bloom,
  height: 360,
  zoom: 2.1,
);
