import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LetterMenu({super.key}) extends StatefulWidget {
  @override
  State<LetterMenu> createState() => _LetterMenuState();
}

class _LetterMenuState() extends State<LetterMenu> {
  static const _flags = {
    'Red': GlassColors.systemRed,
    'Orange': GlassColors.systemOrange,
    'Green': GlassColors.systemGreen,
    'Blue': GlassColors.systemBlue,
    'Purple': GlassColors.systemPurple,
  };
  var _flag = 'Orange';

  // #docregion look
  List<GlassMenuEntry> _menu() => [
    GlassMenuSection(
      elementSize: GlassMenuElementSize.small,
      children: [
        for (final (title, icon) in const [
          ('Reply', CupertinoIcons.arrowshape_turn_up_left),
          ('Reply all', CupertinoIcons.arrowshape_turn_up_left_2),
          ('Forward', CupertinoIcons.arrowshape_turn_up_right),
          ('Archive', CupertinoIcons.archivebox),
        ])
          GlassMenuItem(title: title, icon: Icon(icon), onPressed: () {}),
      ],
    ),
    GlassMenuSection(
      palette: true,
      children: [
        for (final MapEntry(key: name, value: color) in _flags.entries)
          GlassMenuItem(
            title: name,
            icon: const Icon(CupertinoIcons.flag_fill),
            iconColor: GlassDynamicColor.resolve(color, context),
            state: name == _flag
                ? GlassMenuItemState.on
                : GlassMenuItemState.off,
            keepsMenuOpen: true,
            onPressed: () => setState(() => _flag = name),
          ),
      ],
    ),
    GlassMenuItem(
      title: 'Mute this thread',
      icon: const Icon(CupertinoIcons.bell_slash),
      onPressed: () {},
    ),
  ];
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: _menu(),
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: const Text('Letter'),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: LetterMenu()),
  backdrop: Backdrop.alpine,
  height: 400,
  zoom: 1.7,
);
