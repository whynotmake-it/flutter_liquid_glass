import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LayersMenu({super.key}) extends StatefulWidget {
  @override
  State<LayersMenu> createState() => _LayersMenuState();
}

class _LayersMenuState() extends State<LayersMenu> {
  static const _layers = {'Traffic', 'Cycling', 'Transit'};
  final _shown = {'Traffic'};

  // #docregion look
  GlassMenuItemState get _all => _shown.isEmpty
      ? GlassMenuItemState.off
      : _shown.length == _layers.length
      ? GlassMenuItemState.on
      : GlassMenuItemState.mixed;

  List<GlassMenuEntry> _menu() => [
    GlassMenuItem(
      title: 'All layers',
      state: _all,
      keepsMenuOpen: true,
      onPressed: () => setState(
        _all == GlassMenuItemState.on
            ? _shown.clear
            : () => _shown.addAll(_layers),
      ),
    ),
    const GlassMenuDivider(),
    for (final layer in _layers)
      GlassMenuItem(
        title: layer,
        state: _shown.contains(layer)
            ? GlassMenuItemState.on
            : GlassMenuItemState.off,
        keepsMenuOpen: true,
        onPressed: () => setState(() {
          if (!_shown.remove(layer)) _shown.add(layer);
        }),
      ),
  ];
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: _menu(),
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: const Text('Layers'),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: LayersMenu()),
  backdrop: Backdrop.city,
  height: 400,
  zoom: 1.5,
);
