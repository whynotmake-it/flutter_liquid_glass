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
