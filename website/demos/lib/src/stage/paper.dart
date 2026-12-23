import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The inks of a drawn backdrop.
enum PaperInk({
  required final Color paper,
  required final Color ink,
  required final Color accent,
}) {
  light(
    paper: Color(0xFFE2E9E6),
    ink: Color(0xFF10201C),
    accent: Color(0xFFE5342B),
  ),
  dark(
    paper: Color(0xFF12201C),
    ink: Color(0xFFE6EFEB),
    accent: Color(0xFFFF5A4F),
  );

  static PaperInk of(Brightness brightness) => switch (brightness) {
    Brightness.dark => dark,
    Brightness.light => light,
  };

  Color faded(double alpha) => ink.withValues(alpha: alpha);
}

TextPainter _line(String text, TextStyle style) => TextPainter(
  text: TextSpan(
    text: text,
    style: style.copyWith(fontFamily: 'Inter'),
  ),
  textDirection: TextDirection.ltr,
  maxLines: 1,
)..layout();

/// Ruled paper with a numeral at every fourth square, axes in red and a
/// Siemens star in the middle.
class const RuledPaper(final PaperInk ink) extends CustomPainter {
  static const double _square = 10;
  static const double _major = 40;
  static const double _star = 84;
  static const _spokes = 36;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = Offset(
      (size.width / 2 / _square).round() * _square,
      (size.height / 2 / _square).round() * _square,
    );
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = ink.paper);
    _rule(canvas, size, middle, _square, ink.faded(0.16), 0.5);
    _rule(canvas, size, middle, _major, ink.faded(0.5), 1);
    _number(canvas, size, middle);
    canvas
      ..drawRect(
        Rect.fromLTRB(0, middle.dy - 0.75, size.width, middle.dy + 0.75),
        Paint()..color = ink.accent,
      )
      ..drawRect(
        Rect.fromLTRB(middle.dx - 0.75, 0, middle.dx + 0.75, size.height),
        Paint()..color = ink.accent,
      );
    final star = math.min(_star, size.shortestSide * 0.36);
    _drawStar(canvas, middle, star);
    canvas.restore();
  }

  void _rule(
    Canvas canvas,
    Size size,
    Offset middle,
    double pitch,
    Color color,
    double width,
  ) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = width;
    for (var x = middle.dx % pitch; x <= size.width; x += pitch) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = middle.dy % pitch; y <= size.height; y += pitch) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _number(Canvas canvas, Size size, Offset middle) {
    final style = TextStyle(
      color: ink.faded(0.72),
      fontSize: 9,
      height: 1,
      fontWeight: FontWeight.w600,
    );
    final columns = (middle.dx / _major).ceil();
    final rows = (middle.dy / _major).ceil();
    for (var column = -columns; column <= columns; column++) {
      for (var row = -rows; row <= rows; row++) {
        _line('${column.abs()}${row.abs()}', style)
          ..paint(
            canvas,
            middle + Offset(column * _major + 3.5, row * _major + 3),
          )
          ..dispose();
      }
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius) {
    final disc = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(center, radius, Paint()..color = ink.paper);
    final wedges = Path();
    const sweep = math.pi / _spokes;
    for (var spoke = 0; spoke < _spokes; spoke++) {
      wedges
        ..moveTo(center.dx, center.dy)
        ..arcTo(disc, spoke * 2 * sweep - sweep / 2, sweep, false)
        ..close();
    }
    canvas
      ..drawPath(wedges, Paint()..color = ink.ink)
      ..drawCircle(
        center,
        radius,
        Paint()
          ..color = ink.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      )
      ..drawCircle(center, 5, Paint()..color = ink.paper)
      ..drawCircle(center, 2.5, Paint()..color = ink.accent);
  }

  @override
  bool shouldRepaint(RuledPaper oldDelegate) => ink != oldDelegate.ink;
}

/// Rows of large words between hairlines, running off both edges.
class const LetteredPaper(final PaperInk ink) extends CustomPainter {
  static const double _row = 76;
  static const _words = [
    'Refraction  Caustic  Prism  Aperture',
    'Lens  Dispersion  Focal length  Halo',
    'Meniscus  Fresnel  Index 1.52  Flare',
    'Convex  Total reflection  Snell  Glint',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = ink.paper);
    final rows = (size.height / _row).ceil() + 1;
    final top = (size.height - rows * _row) / 2;
    final rule = Paint()
      ..color = ink.faded(0.28)
      ..strokeWidth = 1;
    for (var row = 0; row < rows; row++) {
      final y = top + row * _row;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
      final text = _line(
        '${_words[row % _words.length]}  ${_words[(row + 1) % _words.length]}',
        TextStyle(
          color: row % 3 == 1 ? ink.accent : ink.ink,
          fontSize: 58,
          height: 1,
          fontWeight: FontWeight.w700,
          letterSpacing: -2,
        ),
      );
      text
        ..paint(canvas, Offset(-24 - row * 46, y + (_row - text.height) / 2))
        ..dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(LetteredPaper oldDelegate) => ink != oldDelegate.ink;
}
