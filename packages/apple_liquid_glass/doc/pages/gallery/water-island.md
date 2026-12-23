---
title: Water island
---

# Water island

One island of glass that opens into a minute timer with its own buttons, and closes into a running state.

*Recording: Water the fern is one capsule. A tap shrinks it to 5 min while round buttons for less, more and start grow out of its ends. A tap on the drop pulls them back in, and the capsule turns blue: Watering, 6 min.*

A whole flow lives in one capsule: ask, adjust, start, stop. Nothing opens over the page, and each
control comes out of the one you touched.

`WaterIsland` keeps three plain fields and calls `setState`. Look for an animation in the source and
you find none. `GlassContainer` compares the islands before and after a build and moves the glass by
itself.

## Worth taking

**Ids are the animation.** The middle island is `#time` in every state, so its glass changes width and
takes on a tint. `#less`, `#more` and `#start` exist only while it is open. They grow out of their
nearest neighbor when they appear, and run back into one when they go:

```dart
GlassContainer(
  spacing: 16,
  child: Row(
    spacing: 10,
    children: [
      if (open) GlassIsland(id: #less, child: minus),
      GlassIsland(id: #time, glass: Glass.regular(tint: water), child: time),
      if (open) GlassIsland(id: #more, child: plus),
    ],
  ),
)
```

Each island also has its id as its `key`, so Flutter keeps the widgets inside together with their
glass when the row changes around them.

**Tint for state, shape for choice.** Blue glass means water is running, in the button that starts it
and in the capsule that reports it. The tint is translucent, so what lies behind still comes through.

**Hold the height, let the width go.** Every island is 52 points tall and takes its width from the
state. A `FittedBox` inside each shrinks a label that has outgrown it, so text never wraps halfway
through a change.

Pass another `GlassContainerVariant` to see the same change on the springs of iOS's toolbar or search.

`PhotoText` in this file is white text with a soft shadow, from the example's `widgets.dart`. Any `Text`
does.

`example/lib/looks/water_island.dart`

```dart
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
```

See also: [Containers](glass/containers), [Timer](gallery/timer),
[Hold to confirm](gallery/hold-button).
