import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PackingPage({super.key}) extends StatefulWidget {
  @override
  State<PackingPage> createState() => _PackingPageState();
}

class _PackingPageState() extends State<PackingPage> {
  static const _bags = {
    'Backpack': ['Passport', 'Camera', 'Rain jacket', 'Power bank', 'Notebook'],
    'Suitcase': ['Boots', 'Swimsuit', 'Two sweaters', 'Sunscreen'],
  };

  final _packed = {'Camera', 'Rain jacket', 'Notebook', 'Swimsuit'};
  var _hides = false;

  // #docregion look
  void _toggleHiding() =>
      withSpring(Spring.smooth, () => setState(() => _hides = !_hides));

  Widget _bag(String name, List<String> all) {
    final items = [
      for (final item in all)
        if (!_hides || !_packed.contains(item)) item,
    ];
    return GlassListSection(
      header: Text(name),
      ids: items,
      children: [for (final item in items) _item(item)],
    );
  }
  // #enddocregion look

  Widget _item(String item) => GlassListRow(
    title: Text(item),
    accessories: [
      if (_packed.contains(item)) const GlassListAccessory.checkmark(),
    ],
    onPressed: () => setState(() {
      if (!_packed.remove(item)) _packed.add(item);
    }),
  );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Packing'),
      trailing: [
        GlassBarItem(
          icon: Icon(_hides ? CupertinoIcons.eye : CupertinoIcons.eye_slash),
          semanticLabel: _hides ? 'Show packed' : 'Hide packed',
          onPressed: _toggleHiding,
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final MapEntry(key: name, value: items) in _bags.entries)
            _bag(name, items),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: PackingPage(), frame: DemoFrame.phone);
