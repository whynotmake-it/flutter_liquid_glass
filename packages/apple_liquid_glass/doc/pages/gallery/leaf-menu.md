---
title: Leaf menu
---

# Leaf menu

A menu whose highlight is a leaf that slides from row to row, over glyphs that sit on round seeds.

*Recording: A button is held and grows into a menu. The same finger slides down over the rows, and a green leaf slides with it from one to the next while the row under it turns white.*

Hold the button and slide without letting go. The menu opens under your finger, and the leaf rides
along between the rows, so you always see where the choice is and where it came from.

`LeafMenu` isn't a widget. It is one `GlassMenuStyle` with two builders in it, and the menu keeps its
layout, its morph out of the button, its keys and its screen reader rows:

```dart
GlassMenuAnchor(
  style: LeafMenu.style,
  menuChildren: entries,
  builder: (context, controller, child) => GlassButton(
    onPressed: controller.open,
    child: const Text('Olive tree'),
  ),
)
```

## Worth taking

**Take over only what you understand.** A menu also has submenus, palettes and small cells. A pattern
picks out the plain rows, and everything else goes back to the part the library would have drawn, so
an entry you didn't think of looks stock:

```dart
Widget rowOf(BuildContext context, GlassMenuRowDetails details) => switch (details) {
  GlassMenuRowDetails(
    element: MenuPlaced(kind: MenuPlacedKind.row),
    :final GlassMenuItem entry,
  ) =>
    LeafRow(details, entry),
  _ => GlassMenuRow(details: details),
};
```

**Stand in the menu's columns.** `GlassMenuRowDetails.element` says where the menu put the glyph and
the title. The seed is centered on `imageCenter`, so it lines up with the stock rows around it.

**One leaf, any row.** `GlassMenuHighlightDetails.rrect` is a listenable that the menu moves from row
to row on its own spring. A painter that repaints on it needs no position, no index and no animation.
Two round corners and two tight ones make the leaf.

**A row follows its own light.** `GlassMenuRowDetails.highlighted` tells a row when the leaf reaches it.
A `ValueListenableBuilder` swaps the colors of that row, and the rest of the menu isn't built again.

This row draws a glyph and a title. It leaves out `GlassMenuItem.subtitle` and the check mark of an
item that is on, and shows `GlassMenuItem.selectedIcon` in the seed instead. Add them if your menu
needs them.

`example/lib/looks/leaf_menu.dart`

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// A menu whose glyphs sit on round seeds and whose highlight is a leaf that
/// slides from row to row.
///
/// The menu still lays out its rows, opens, closes and takes the keys; the
/// two builders of its [GlassMenuStyle] draw.
abstract final class LeafMenu() {
  static const _leaf = Color(0xFF2F9E62);
  static const _white = Color(0xFFFFFFFF);

  static final style = GlassMenuStyle(
    rowBuilder: (context, details) => switch (details) {
      GlassMenuRowDetails(
        element: MenuPlaced(kind: MenuPlacedKind.row),
        :final GlassMenuItem entry,
      ) =>
        _LeafRow(details, entry),
      _ => GlassMenuRow(details: details),
    },
    highlightBuilder: (context, details) =>
        CustomPaint(painter: _LeafPainter(details.rrect)),
  );
}

class const _LeafRow(
  final GlassMenuRowDetails details,
  final GlassMenuItem item,
) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final element = details.element;
    final label = GlassDynamicColor.resolve(GlassColors.label, context);
    final color = item.destructive
        ? GlassDynamicColor.resolve(GlassColors.systemRed, context)
        : LeafMenu._leaf;
    return ValueListenableBuilder(
      valueListenable: details.highlighted,
      builder: (context, lit, _) => Opacity(
        opacity: details.enabled ? 1 : 0.4,
        child: Row(
          children: [
            if (element.imageCenter case final center?) ...[
              SizedBox(width: center - 14),
              SizedBox.square(
                dimension: 28,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: lit ? LeafMenu._white : color,
                  ),
                  child: IconTheme.merge(
                    data: IconThemeData(
                      color: lit ? color : LeafMenu._white,
                      size: 16,
                    ),
                    child: Center(
                      child: item.state == GlassMenuItemState.on
                          ? item.selectedIcon ?? item.icon
                          : item.icon,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ] else
              SizedBox(width: element.titleStart),
            Expanded(
              child: Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: lit
                      ? LeafMenu._white
                      : item.destructive
                      ? color
                      : label,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],
        ),
      ),
    );
  }
}

class _LeafPainter(final ValueListenable<RRect?> rrect) extends CustomPainter {
  this : super(repaint: rrect);

  @override
  void paint(Canvas canvas, Size size) {
    final row = rrect.value?.outerRect;
    if (row == null) return;
    final body = row.deflate(2);
    final round = Radius.circular(body.height / 2);
    const tip = Radius.circular(6);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        body,
        topLeft: round,
        topRight: tip,
        bottomLeft: tip,
        bottomRight: round,
      ),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF58B96B), LeafMenu._leaf],
        ).createShader(body),
    );
  }

  @override
  bool shouldRepaint(_LeafPainter oldDelegate) => rrect != oldDelegate.rrect;
}
```

See also: [Menu](widgets/menu), [Context menu](widgets/context-menu),
[Menu physics and other laws](motion/laws-presentations).
