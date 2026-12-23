import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PackingList({super.key}) extends StatelessWidget {
  static const _things = [
    (CupertinoIcons.camera_fill, 'Camera', '2 batteries'),
    (CupertinoIcons.map_fill, 'Trail map', 'Folded'),
    (CupertinoIcons.umbrella_fill, 'Rain jacket', 'Red'),
    (CupertinoIcons.flame_fill, 'Stove', '1 can'),
  ];

  void _ask(BuildContext context) => unawaited(
    showGlassAlert(
      context: context,
      title: const Text('Clear the list?'),
      message: const Text('Four things go.'),
      actions: const [
        GlassAlertAction.cancel(child: Text('Keep')),
        GlassAlertAction.destructive(child: Text('Clear')),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Packing'),
      trailing: [
        GlassBarItem.prominent(
          label: const Text('Clear'),
          onPressed: () => _ask(context),
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (final (icon, title, detail) in _things)
                GlassListRow(
                  leading: Icon(icon),
                  title: Text(title),
                  detail: Text(detail),
                ),
            ],
          ),
          const SizedBox(height: 300),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GlassButton.prominent(
              onPressed: () {},
              child: const Text('Add something'),
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: PackingList(), frame: DemoFrame.phone);
