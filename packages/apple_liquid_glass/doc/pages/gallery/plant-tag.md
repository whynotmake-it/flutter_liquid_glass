---
title: Plant tag
---

# Plant tag

A tooltip as the wooden tag of a plant, its point toward the thing it names. No glass anywhere.

*Recording: Three glass buttons in a row: a drop, scissors, a camera. Under each in turn a wooden tag appears with its point toward the button: Water, Prune the dry leaves, Add to the diary, each with its key.*

Nothing in this library has to be made of glass. The tag is light wood with dark ink, the same in
light and dark, and all of it is one painter behind two texts.

`GlassTooltip` waits until a mouse has rested on a control for half a second, then shows the hint under
it. In the clip a mouse goes from button to button. A touch shows none. `GlassTooltipStyle.builder`
gets the message and the shortcut, and returns what to show:

```dart
GlassTooltip(
  message: 'Prune the dry leaves',
  shortcut: const Text('P'),
  style: GlassTooltipStyle(
    builder: (context, details) => PlantTag(details: details),
  ),
  child: button,
)
```

## Worth taking

**Make room for the point in the padding.** The tag is 12 points taller at the top than its text
needs, and the point is painted there. The tooltip measures one box and needs no word about arrows.

**Put the shapes in one path.** The board and the point overlap by a point in the same `Path`, so
they get one shadow with no seam where they meet:

```dart
canvas
  ..drawShadow(tag, const Color(0xFF000000), 3, false)
  ..drawPath(tag, Paint()..color = const Color(0xFFEBCB98));
```

**Style the shortcut from outside.** The app passes it as a widget. A `DefaultTextStyle` around it
sets the size and the color, and whatever the app gave still draws.

The point faces up from the middle because a tooltip stands centered under its control. With no room
below, the tooltip goes over the control, and near a side edge of the window it slides inward.
`GlassTooltipDetails` says neither, so keep this tag for controls with space around them, and for a few
words: its text stays on one line.

`example/lib/looks/plant_tag.dart`

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A tooltip as the wooden tag of a plant, its point toward the pot.
///
/// A `GlassTooltipStyle.builder` hands it the [details]; the wait, the place
/// and the fade stay the tooltip's.
class const PlantTag({
  required final GlassTooltipDetails details,
  super.key,
}) extends StatelessWidget {
  static const _point = 12.0;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _TagPainter(_point),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, _point + 7, 14, 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            details.message,
            style: DefaultTextStyle.of(context).style.copyWith(
              color: const Color(0xFF4A3018),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (details.shortcut case final shortcut?) ...[
            const SizedBox(width: 8),
            DefaultTextStyle.merge(
              style: const TextStyle(color: Color(0xFF9A7A52), fontSize: 12),
              child: shortcut,
            ),
          ],
        ],
      ),
    ),
  );
}

class const _TagPainter(final double point) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2;
    final tag = Path()
      ..addRRect(
        RRect.fromLTRBR(
          0,
          point,
          size.width,
          size.height,
          const Radius.circular(7),
        ),
      )
      ..addPolygon([
        Offset(middle - 9, point + 1),
        Offset(middle, 0),
        Offset(middle + 9, point + 1),
      ], true);
    canvas
      ..drawShadow(tag, const Color(0xFF000000), 3, false)
      ..drawPath(tag, Paint()..color = const Color(0xFFEBCB98));
  }

  @override
  bool shouldRepaint(_TagPainter oldDelegate) => point != oldDelegate.point;
}
```

See also: [Tooltip](widgets/tooltip), [Seed packets](gallery/seed-packets), also made without
glass.
