import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FieldGuide({super.key}) extends StatefulWidget {
  @override
  State<FieldGuide> createState() => _FieldGuideState();
}

class _FieldGuideState() extends State<FieldGuide> {
  static const _children = {
    'Birds': ['Owls', 'Swift', 'Heron'],
    'Owls': ['Barn owl', 'Tawny owl'],
  };

  final _open = {'Birds'};

  // #docregion look
  void _toggle(String name) => withSpring(
    Spring.smooth,
    () => setState(() {
      if (!_open.remove(name)) _open.add(name);
    }),
  );

  Map<String, int> _outline(String name, int level) => {
    name: level,
    if (_open.contains(name))
      for (final child in _children[name] ?? const <String>[])
        ..._outline(child, level + 1),
  };

  @override
  Widget build(BuildContext context) {
    final levels = {
      for (final root in ['Birds', 'Mosses', 'Lichens']) ..._outline(root, 0),
    };
    return GlassListSection(
      ids: levels.keys.toList(),
      outlineLevelOf: (id) => levels[id],
      children: [
        for (final name in levels.keys)
          GlassListRow(
            title: Text(name),
            expanded: _open.contains(name),
            accessories: [
              if (_children.containsKey(name))
                GlassListAccessory.outlineDisclosure(
                  onPressed: () => _toggle(name),
                ),
            ],
          ),
      ],
    );
  }
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(
    width: 390,
    height: 470,
    child: Align(alignment: Alignment.topCenter, child: FieldGuide()),
  ),
  height: 612,
  zoom: 1.3,
  padding: EdgeInsets.zero,
);
