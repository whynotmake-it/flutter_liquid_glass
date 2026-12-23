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
