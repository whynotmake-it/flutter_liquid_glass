---
title: Blooming bar item
---

# Blooming bar item

Petals open behind the glyph of a toolbar button while a finger holds it, and stay open while the item is selected.

*Recording: A finger presses the heart of a toolbar. Pink petals burst open behind it, overshoot and settle a little smaller when it lets go. A press on Share opens and closes a flower of its own.*

This look costs one line in the bar and touches nothing else in it:

```dart
GlassToolbar(
  itemBuilder: (context, details) => BloomItem(details: details),
  items: items,
)
```

`GlassToolbar.itemBuilder` and `GlassNavigationBar.itemBuilder` build what stands inside the capsule.
The capsule, its lift under a finger, the menu and what a screen reader hears stay the bar's. The
builder also gets the content the bar would have drawn, as `GlassBarItemDetails.child`, so a look can
add to the glyph and leave its size, weight and color alone.

## Worth taking

**Three states, one number.** Pressed is 1, selected is 0.8, everything else is 0. A bouncy spring
takes the flower from any of them to any other, so letting go of an item you selected closes it by a
fifth:

```dart
double get target => states.contains(WidgetState.pressed)
    ? 1
    : states.contains(WidgetState.selected)
    ? 0.8
    : 0;
```

**Paint outside your box.** The petals reach further than the glyph. A `CustomPaint` doesn't clip, so
they spread over the capsule while the item keeps the width the bar gave it.

**Clear the way for the selection.** The bar marks a selected item with a filled capsule, which is
part of `child` and covers the petals. A transparent `tint` leaves the capsule out. The bar then draws
the glyph white, which is lost on the yellow heart of the flower, so give the icon a color of its own:

```dart
GlassBarItem(
  icon: Icon(
    CupertinoIcons.heart,
    color: liked ? const Color(0xFF7A1F3D) : null,
  ),
  semanticLabel: 'Like',
  selected: liked,
  tint: liked ? const Color(0x00FFFFFF) : null,
  onPressed: toggle,
)
```

Items with a text label and no icon get no flower.

`example/lib/looks/bloom_item.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// The content of a bar's item as a flower: petals open behind the glyph
/// while a finger holds it, and stay open while the item is selected.
///
/// A `GlassNavigationBar.itemBuilder` or a `GlassToolbar.itemBuilder` hands
/// it the [details]; the capsule, the menu and the badge stay the bar's.
class const BloomItem({
  required final GlassBarItemDetails details,
  super.key,
}) extends StatefulWidget {
  @override
  State<BloomItem> createState() => _BloomItemState();
}

class _BloomItemState() extends State<BloomItem> {
  late final _open = MotionValue<double>(_target);

  double get _target => widget.details.states.contains(WidgetState.pressed)
      ? 1
      : widget.details.states.contains(WidgetState.selected)
      ? 0.8
      : 0;

  @override
  void didUpdateWidget(BloomItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_open.target == _target) return;
    withSpring(Spring.bouncy, () => _open.target = _target);
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: widget.details.item.icon == null ? null : _PetalPainter(_open),
    child: widget.details.child,
  );
}

class _PetalPainter(final MotionValue<double> open) extends CustomPainter {
  this : super(repaint: open);

  static const _petals = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final reach = open.value;
    if (reach <= 0.01) return;
    final petal = Paint()..color = const Color(0xFFFF8FB4);
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(reach * 0.5);
    for (var i = 0; i < _petals; i++) {
      canvas
        ..rotate(2 * math.pi / _petals)
        ..drawOval(
          Rect.fromCenter(
            center: Offset(0, -11 * reach),
            width: 13 * reach,
            height: 17 * reach,
          ),
          petal,
        );
    }
    canvas
      ..drawCircle(
        Offset.zero,
        11 * reach,
        Paint()..color = const Color(0xFFFFE08A),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_PetalPainter oldDelegate) => open != oldDelegate.open;
}
```

See also: [Bar items](widgets/bar-items), [Toolbar](widgets/toolbar),
[Season tab bar](gallery/season-bar).
