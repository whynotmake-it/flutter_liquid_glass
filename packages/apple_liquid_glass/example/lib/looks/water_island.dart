import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// One island that opens into the controls of a watering and closes into its
/// state.
///
/// The middle island keeps its id, so its glass reshapes and takes its tint;
/// the buttons have ids of their own, so they grow out of it and run back.
class const WaterIsland({
  final GlassContainerVariant variant = GlassContainerVariant.standard,
  super.key,
}) extends StatefulWidget {
  @override
  State<WaterIsland> createState() => _WaterIslandState();
}

class _WaterIslandState() extends State<WaterIsland> {
  static const _water = Color(0xB30A84FF);
  static const _height = 52.0;

  var _open = false;
  var _running = false;
  var _minutes = 5;

  Widget _island(
    Object id, {
    required double width,
    required String label,
    required VoidCallback onPressed,
    required Widget child,
    Color? tint,
  }) => GlassIsland(
    key: ValueKey(id),
    id: id,
    interactive: true,
    glass: Glass.regular(tint: tint),
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: SizedBox(
          width: width,
          height: _height,
          child: Center(
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        ),
      ),
    ),
  );

  Widget _button(
    Object id,
    IconData icon,
    String label,
    VoidCallback onPressed, {
    Color? tint,
  }) => _island(
    id,
    width: _height,
    label: label,
    tint: tint,
    onPressed: onPressed,
    child: Icon(icon, size: 22, color: const Color(0xFFFFFFFF)),
  );

  void _press() => setState(() {
    if (_running) {
      _running = false;
    } else {
      _open = !_open;
    }
  });

  void _start() => setState(() {
    _open = false;
    _running = true;
  });

  @override
  Widget build(BuildContext context) => GlassContainer(
    spacing: 16,
    variant: widget.variant,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        if (_open)
          _button(
            #less,
            CupertinoIcons.minus,
            'A minute less',
            () => setState(() => _minutes = (_minutes - 1).clamp(1, 60)),
          ),
        _island(
          #time,
          width: _open ? 92 : 176,
          label: _running ? 'Stop the water' : 'Water, $_minutes minutes',
          tint: _running ? _water : null,
          onPressed: _press,
          child: PhotoText(
            _open
                ? '$_minutes min'
                : _running
                ? 'Watering, $_minutes min'
                : 'Water the fern',
            size: 17,
            weight: FontWeight.w600,
          ),
        ),
        if (_open) ...[
          _button(
            #more,
            CupertinoIcons.plus,
            'A minute more',
            () => setState(() => _minutes = (_minutes + 1).clamp(1, 60)),
          ),
          _button(
            #start,
            CupertinoIcons.drop_fill,
            'Start the water',
            _start,
            tint: _water,
          ),
        ],
      ],
    ),
  );
}
