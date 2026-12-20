import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// Where a selector's lens stands among its [count] items, 0 over the first
/// and `count - 1` over the last, fractions between them, in reading order.
double lensPosition(
  GlassFrame lens,
  Size size,
  int count,
  TextDirection direction,
) {
  final rect = lens.rect;
  if (rect == null || count < 2 || size.width == 0) return 0;
  final across = rect.center.dx / size.width * count - 0.5;
  final at = across.clamp(0.0, count - 1.0);
  return direction == TextDirection.rtl ? count - 1 - at : at;
}

/// [colors] at the fractional index [at], blended between neighbours.
Color colorAlong(List<Color> colors, double at) {
  final from = at.floor().clamp(0, colors.length - 1);
  final to = (from + 1).clamp(0, colors.length - 1);
  return Color.lerp(colors[from], colors[to], at - from)!;
}

/// A segmented control's track as the sky of the hour its lens stands over:
/// dragged from dawn to night, the sky turns with the lens.
///
/// It goes under the items in a `GlassSegmentedStyle.builder`, in the place
/// of a `GlassSelectorBody`.
class const DayTrack({
  required final GlassSelectorDetails details,

  /// The sky's top and bottom color for each segment.
  required final List<(Color, Color)> skies,
  super.key,
}) extends StatelessWidget {
  static const hours = [
    (Color(0xFF7A6FC8), Color(0xFFFFC49B)),
    (Color(0xFF2B8CF0), Color(0xFF8FD0FF)),
    (Color(0xFF6A3E9E), Color(0xFFFF8A5C)),
    (Color(0xFF0A0F2E), Color(0xFF2C3570)),
  ];

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DayPainter(details, skies, Directionality.of(context)),
    child: const SizedBox.expand(),
  );
}

class _DayPainter(
  final GlassSelectorDetails details,
  final List<(Color, Color)> skies,
  final TextDirection direction,
) extends CustomPainter {
  this : super(repaint: details.lens);

  @override
  void paint(Canvas canvas, Size size) {
    final at = lensPosition(details.lens.value, size, skies.length, direction);
    final box = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(size.height / 2)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colorAlong([for (final (top, _) in skies) top], at),
            colorAlong([for (final (_, bottom) in skies) bottom], at),
          ],
        ).createShader(box),
    );
  }

  @override
  bool shouldRepaint(_DayPainter oldDelegate) =>
      details != oldDelegate.details ||
      skies != oldDelegate.skies ||
      direction != oldDelegate.direction;
}
