import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A day of a calendar under its moon, for gardeners who sow by it.
///
/// A `GlassDatePickerStyle.dayBuilder` hands it each [day]; the calendar
/// keeps its paging, its keys and what a screen reader hears.
class const MoonDay({
  required final GlassDatePickerDayDetails day,
  required final Color accent,
  super.key,
}) extends StatelessWidget {
  static final _newMoon = DateTime.utc(2000, 1, 6, 18, 14);
  static const _month = 29.530588853;

  /// How far [date]'s moon has come from new to new, 0 to 1.
  static double phaseOf(DateTime date) {
    final noon = DateTime.utc(date.year, date.month, date.day, 12);
    return noon.difference(_newMoon).inMinutes / (24 * 60 * _month) % 1;
  }

  @override
  Widget build(BuildContext context) {
    final label = GlassDynamicColor.resolve(GlassColors.label, context);
    final ink = day.selected
        ? const Color(0xFFFFFFFF)
        : day.today
        ? accent
        : label;
    return Opacity(
      opacity: day.enabled ? 1 : 0.3,
      child: Center(
        child: SizedBox(
          width: 40,
          height: math.min(40, day.size.height),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: day.selected ? accent : null,
              borderRadius: const BorderRadius.all(Radius.circular(14)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 2,
              children: [
                CustomPaint(
                  size: const Size.square(14),
                  painter: _MoonPainter(
                    phaseOf(day.date),
                    day.selected ? ink : const Color(0xFFE9B949),
                    ink.withValues(alpha: 0.2),
                  ),
                ),
                Text(
                  '${day.date.day}',
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    color: ink,
                    fontSize: 13,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MoonPainter(
  final double phase,
  final Color lit,
  final Color dark,
) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2;
    final disc = Rect.fromCircle(center: Offset.zero, radius: radius);
    final edge = radius * math.cos(2 * math.pi * phase);
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..drawOval(disc, Paint()..color = dark)
      ..scale(phase < 0.5 ? 1 : -1, 1)
      ..drawPath(
        Path()
          ..addArc(disc, -math.pi / 2, math.pi)
          ..arcTo(
            Rect.fromCenter(
              center: Offset.zero,
              width: math.max(2 * edge.abs(), 0.01),
              height: 2 * radius,
            ),
            math.pi / 2,
            edge > 0 ? -math.pi : math.pi,
            false,
          )
          ..close(),
        Paint()..color = lit,
      );
  }

  @override
  bool shouldRepaint(_MoonPainter oldDelegate) =>
      phase != oldDelegate.phase ||
      lit != oldDelegate.lit ||
      dark != oldDelegate.dark;
}
