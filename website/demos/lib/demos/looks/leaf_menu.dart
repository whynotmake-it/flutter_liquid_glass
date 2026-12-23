import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/leaf_menu.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const OliveMenu({super.key}) extends StatefulWidget {
  @override
  State<OliveMenu> createState() => _OliveMenuState();
}

class _OliveMenuState() extends State<OliveMenu> {
  var _pinned = false;

  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    style: LeafMenu.style,
    menuChildren: [
      GlassMenuItem(
        title: 'Water now',
        icon: const Icon(CupertinoIcons.drop_fill),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Move to shade',
        icon: const Icon(CupertinoIcons.cloud_fill),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Pin to the top',
        icon: const Icon(CupertinoIcons.pin_fill),
        state: _pinned ? GlassMenuItemState.on : GlassMenuItemState.off,
        onPressed: () => setState(() => _pinned = !_pinned),
      ),
      GlassMenuItem(
        title: 'Give away',
        icon: const Icon(CupertinoIcons.gift_fill),
        destructive: true,
        onPressed: () {},
      ),
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: const Text('Olive tree'),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment(0, -0.92), child: OliveMenu()),
  backdrop: Backdrop.alpine,
  height: 480,
  zoom: 1.6,
  padding: EdgeInsets.symmetric(vertical: 14),
);
