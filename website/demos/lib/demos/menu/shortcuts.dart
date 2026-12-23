import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion look
class const KeyedItem({
  required super.title,
  required super.icon,
  required super.onPressed,
  required final SingleActivator keys,
  super.destructive,
}) extends GlassMenuItem {
  String get hint => [
    if (keys.meta) 'Cmd ',
    keys.trigger.keyLabel,
  ].join();
}

final _keyHints = GlassMenuStyle(
  rowBuilder: (context, details) => Stack(
    fit: StackFit.expand,
    children: [
      GlassMenuRow(details: details),
      if (details.entry case KeyedItem(:final hint))
        PositionedDirectional(
          end: 24,
          top: 0,
          bottom: 0,
          child: Center(
            child: Text(
              hint,
              style: details.style.textStyle?.copyWith(
                fontSize: 13,
                color: details.style.secondaryColor,
              ),
            ),
          ),
        ),
    ],
  ),
);
// #enddocregion look

class const LayerMenu({super.key}) extends StatelessWidget {
  static final _items = [
    KeyedItem(
      title: 'Rename',
      icon: const Icon(CupertinoIcons.pencil),
      keys: const SingleActivator(LogicalKeyboardKey.keyR, meta: true),
      onPressed: () {},
    ),
    KeyedItem(
      title: 'Duplicate',
      icon: const Icon(CupertinoIcons.plus_square_on_square),
      keys: const SingleActivator(LogicalKeyboardKey.keyD, meta: true),
      onPressed: () {},
    ),
    KeyedItem(
      title: 'Hide',
      icon: const Icon(CupertinoIcons.eye_slash),
      keys: const SingleActivator(LogicalKeyboardKey.keyH, meta: true),
      onPressed: () {},
    ),
    KeyedItem(
      title: 'Remove',
      icon: const Icon(CupertinoIcons.trash),
      keys: const SingleActivator(LogicalKeyboardKey.delete),
      destructive: true,
      onPressed: () {},
    ),
  ];

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      for (final item in _items) item.keys: item.onPressed!,
    },
    child: GlassMenuAnchor(
      style: _keyHints,
      menuChildren: _items,
      builder: (context, controller, child) => GlassButton(
        onPressed: controller.open,
        child: const Text('Layer 4'),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: LayerMenu()),
  backdrop: Backdrop.aurora,
  height: 390,
  zoom: 1.6,
);
