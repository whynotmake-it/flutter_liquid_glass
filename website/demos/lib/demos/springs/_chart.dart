import 'package:flutter/widgets.dart';

/// The ground of a chart whose value runs from 0 at the bottom rule to 1 at
/// the top one, with a tick every tenth of a second.
class const Chart({
  required final Size size,
  required final double seconds,
  required final Color ink,
  final double low = -0.12,
  final double high = 1.28,
}) {
  double x(double t) => size.width * t / seconds;

  double y(double value) => size.height * (high - value) / (high - low);

  Offset at(double t, double value) => Offset(x(t), y(value));

  void paintGround(Canvas canvas) {
    final rule = Paint()..color = ink.withValues(alpha: 0.22);
    for (final value in const [0.0, 1.0]) {
      canvas.drawLine(at(0, value), at(seconds, value), rule);
    }
    for (var tenth = 1; tenth < seconds * 10; tenth++) {
      final half = tenth % 5 == 0;
      final foot = at(tenth / 10, 0);
      canvas.drawLine(foot, foot.translate(0, half ? 9 : 5), rule);
      if (!half) continue;
      final label = TextPainter(
        text: TextSpan(
          text: '${(tenth / 10).toStringAsFixed(1)} s',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10,
            color: ink.withValues(alpha: 0.6),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label
        ..paint(canvas, foot.translate(-label.width / 2, 11))
        ..dispose();
    }
  }

  void paintLine(
    Canvas canvas,
    double Function(double t) value, {
    required Color color,
    double from = 0,
    double? until,
    double width = 3.5,
  }) {
    final end = until ?? seconds;
    if (end <= from) return;
    final line = Path()..moveTo(x(from), y(value(from)));
    for (var t = from; t < end; t += 1 / 240) {
      line.lineTo(x(t), y(value(t)));
    }
    line.lineTo(x(end), y(value(end)));
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }
}
