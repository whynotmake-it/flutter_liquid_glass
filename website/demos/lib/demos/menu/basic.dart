import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PhotoMenu({super.key}) extends StatefulWidget {
  @override
  State<PhotoMenu> createState() => _PhotoMenuState();
}

class _PhotoMenuState() extends State<PhotoMenu> {
  var _favorite = false;

  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: [
      GlassMenuItem(
        title: 'Share',
        icon: const Icon(CupertinoIcons.share),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Duplicate',
        icon: const Icon(CupertinoIcons.plus_square_on_square),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: _favorite ? 'Unfavorite' : 'Favorite',
        icon: Icon(
          _favorite ? CupertinoIcons.heart_slash : CupertinoIcons.heart,
        ),
        onPressed: () => setState(() => _favorite = !_favorite),
      ),
      GlassMenuItem(
        title: 'Delete',
        icon: const Icon(CupertinoIcons.trash),
        destructive: true,
        onPressed: () {},
      ),
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      style: const GlassButtonStyle(controlSize: GlassControlSize.large),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          const Text('Day 3'),
          Icon(
            _favorite ? CupertinoIcons.heart_fill : CupertinoIcons.ellipsis,
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: PhotoMenu()),
  backdrop: Backdrop.alpine,
  height: 400,
  zoom: 1.6,
);
