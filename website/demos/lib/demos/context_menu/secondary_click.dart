import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CoastMap({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassContextMenu(
    menuChildren: [
      GlassMenuItem(
        title: 'Drop a pin',
        icon: const Icon(CupertinoIcons.map_pin),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Route from here',
        icon: const Icon(CupertinoIcons.arrow_branch),
        onPressed: () {},
      ),
    ],
    child: SizedBox.expand(
      child: Image(
        image: Photo.coast.image,
        semanticLabel: 'The coast from above',
        fit: BoxFit.cover,
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: CoastMap(),
  padding: EdgeInsets.zero,
  height: 340,
  zoom: 1.4,
);
