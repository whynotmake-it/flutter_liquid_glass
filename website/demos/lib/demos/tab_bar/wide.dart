import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Atlas({super.key}) extends StatelessWidget {
  static const _tabs = [
    ('Mountains', CupertinoIcons.triangle, Photo.alpine),
    ('Deserts', CupertinoIcons.sun_max, Photo.dunes),
    ('Gardens', CupertinoIcons.tree, Photo.bloom),
    ('Coasts', CupertinoIcons.drop, Photo.coast),
  ];

  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    tabs: [
      for (final (name, glyph, photo) in _tabs)
        GlassTab(
          id: name,
          icon: Icon(glyph),
          label: Text(name),
          builder: (context) => Image(
            image: photo.image,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Atlas(),
  frame: DemoFrame.window,
  height: 560,
  zoom: 1.35,
);
