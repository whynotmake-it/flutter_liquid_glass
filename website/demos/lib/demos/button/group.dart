import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const MapControls({super.key}) extends StatefulWidget {
  @override
  State<MapControls> createState() => _MapControlsState();
}

class _MapControlsState() extends State<MapControls> {
  var _follows = false;

  // #docregion look
  static final _tool = GlassButtonStyle(
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) =>
          states.contains(WidgetState.selected) ? null : GlassColors.label,
    ),
    minimumSize: const WidgetStatePropertyAll(Size(56, 48)),
  );

  @override
  Widget build(BuildContext context) => GlassSurface(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassButton.plain(
          onPressed: () => debugPrint('Zoom out'),
          style: _tool,
          semanticLabel: 'Zoom out',
          child: const Icon(CupertinoIcons.minus),
        ),
        GlassButton.plain(
          onPressed: () => debugPrint('Zoom in'),
          style: _tool,
          semanticLabel: 'Zoom in',
          child: const Icon(CupertinoIcons.plus),
        ),
        GlassButton.plain(
          isSelected: _follows,
          onPressed: () => setState(() => _follows = !_follows),
          style: _tool,
          semanticLabel: 'Follow me',
          child: const Icon(CupertinoIcons.location_fill),
        ),
      ],
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: MapControls(),
  backdrop: Backdrop.coast,
  height: 260,
  zoom: 2.2,
);
