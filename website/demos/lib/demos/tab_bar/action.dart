import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Groceries({super.key}) extends StatefulWidget {
  @override
  State<Groceries> createState() => _GroceriesState();
}

class _GroceriesState() extends State<Groceries> {
  var _selected = 0;
  var _items = 0;

  @override
  Widget build(BuildContext context) => GlassTabBar(
    selectedIndex: _selected,
    onDestinationSelected: (index) => setState(() => _selected = index),
    // #docregion look
    trailing: GlassTabBarAction(
      icon: const Icon(CupertinoIcons.plus),
      semanticLabel: 'Add to the list',
      onPressed: () => setState(() => _items++),
    ),
    // #enddocregion look
    destinations: [
      GlassTabDestination(
        icon: const Icon(CupertinoIcons.cart),
        selectedIcon: const Icon(CupertinoIcons.cart_fill),
        label: const Text('List'),
        badge: GlassBadge.count(_items),
      ),
      const GlassTabDestination(
        icon: Icon(CupertinoIcons.book),
        selectedIcon: Icon(CupertinoIcons.book_fill),
        label: Text('Recipes'),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Groceries(),
  backdrop: Backdrop.coast,
  height: 320,
  zoom: 2.1,
);
