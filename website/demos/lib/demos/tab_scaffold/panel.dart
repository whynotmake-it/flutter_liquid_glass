import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tab_scaffold/_photos.dart';
import 'package:glass_docs_demos/demos/tab_scaffold/_window.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FloatingSidebar({super.key}) extends StatelessWidget {
  static const _tabs = [
    ('Library', CupertinoIcons.photo),
    ('Places', CupertinoIcons.map),
    ('Shared', CupertinoIcons.person_2),
  ];

  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    // #docregion look
    layout: const GlassTabLayoutPolicy.desktop(
      sidebarPanel: GlassTabSidebarPanel.floating,
      sidebarMargin: 12,
    ),
    // #enddocregion look
    tabs: [
      for (final (index, (name, glyph)) in _tabs.indexed)
        GlassTab(
          id: name,
          icon: Icon(glyph),
          label: Text(name),
          builder: (context) => PhotoGrid(name, from: index),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: TitleBarRoom(child: FloatingSidebar()),
  frame: DemoFrame.window,
  height: 520,
);
