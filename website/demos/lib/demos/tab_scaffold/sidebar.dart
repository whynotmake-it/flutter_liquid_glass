import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tab_scaffold/_photos.dart';
import 'package:glass_docs_demos/demos/tab_scaffold/_window.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Studio({super.key}) extends StatelessWidget {
  static const _tabs = [
    ('Library', CupertinoIcons.photo),
    ('Places', CupertinoIcons.map),
    ('Shared', CupertinoIcons.person_2),
    ('Archive', CupertinoIcons.archivebox),
  ];

  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    // #docregion look
    layout: const GlassTabLayoutPolicy.desktop(
      sidebarWidth: GlassWidthRange(minimum: 220, preferred: 260, maximum: 340),
      railWidth: 76,
    ),
    // #enddocregion look
    tabs: [
      for (final (index, (name, glyph)) in _tabs.indexed)
        GlassTab(
          id: name,
          icon: Icon(glyph),
          label: Text(name),
          atSidebarEnd: name == 'Archive',
          builder: (context) => PhotoGrid(name, from: index),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: TitleBarRoom(child: Studio()),
  frame: DemoFrame.window,
  height: 560,
);
