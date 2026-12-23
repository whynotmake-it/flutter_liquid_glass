import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// The colors the drawn figures take from the site's theme.
enum FigureInk({
  required final Color ink,
  required final Color quiet,
  required final Color line,
  required final Color pane,
  required final Color edge,
  required final Color amber,
  required final Color red,
  required final Color blue,
}) {
  light(
    ink: Color(0xFF0D1A16),
    quiet: Color(0xFF566B63),
    line: Color(0xFFA9BAB3),
    pane: Color(0xFFFFFFFF),
    edge: Color(0xFF08704F),
    amber: Color(0xFF8A5A00),
    red: Color(0xFFB3261E),
    blue: Color(0xFF1558A8),
  ),
  dark(
    ink: Color(0xFFEEF5F2),
    quiet: Color(0xFF93AAA1),
    line: Color(0xFF48655B),
    pane: Color(0xFF11211D),
    edge: Color(0xFF74DCB9),
    amber: Color(0xFFF2C26B),
    red: Color(0xFFFF9A8B),
    blue: Color(0xFF9CC7FF),
  );

  static FigureInk of(BuildContext context) =>
      switch (GlassTraits.of(context).brightness) {
        Brightness.dark => dark,
        Brightness.light => light,
      };

  void write(
    Canvas canvas,
    String text,
    Offset at, {
    Color? color,
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Alignment anchor = Alignment.topLeft,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color ?? ink,
          fontFamily: 'Inter',
          fontSize: size,
          fontWeight: weight,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter
      ..paint(canvas, at - anchor.alongSize(painter.size))
      ..dispose();
  }
}
