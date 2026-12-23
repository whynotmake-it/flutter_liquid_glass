import 'package:flutter/widgets.dart';

/// Where the script's fingers are, for [TouchDots] to draw.
class TouchMarks() extends ChangeNotifier {
  final _marks = <int, TouchMark>{};

  double get now => _now;
  double _now = 0;
  set now(double value) {
    if (value == _now) return;
    _now = value;
    if (_marks.isEmpty) return;
    _marks.removeWhere((_, mark) => mark.shownAt(value) <= 0);
    notifyListeners();
  }

  Iterable<TouchMark> get marks => _marks.values;

  void down(int pointer, Offset at) {
    _marks[pointer] = TouchMark(at, now);
    notifyListeners();
  }

  void move(int pointer, Offset at) => _marks[pointer]!.at = at;

  void up(int pointer) => _marks[pointer]!.lifted = now;
}

class TouchMark(var Offset at, final double landed) {
  double? lifted;

  static const _fadeIn = 0.1;
  static const _fadeOut = 0.28;

  double shownAt(double now) {
    final shown = ((now - landed) / _fadeIn).clamp(0.2, 1.0);
    final lifted = this.lifted;
    if (lifted == null) return shown;
    return shown * (1 - (now - lifted) / _fadeOut).clamp(0.0, 1.0);
  }
}

/// A soft dot under each finger of [marks].
class const TouchDots({
  required final TouchMarks marks,

  /// How much the view magnifies, which leaves the dots at their size.
  final double zoom = 1,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(painter: _Dots(marks, zoom), size: Size.infinite),
    ),
  );
}

class _Dots(final TouchMarks marks, final double zoom) extends CustomPainter {
  this : super(repaint: marks);

  static const double _radius = 17;

  @override
  void paint(Canvas canvas, Size size) {
    for (final mark in marks.marks) {
      final shown = mark.shownAt(marks.now);
      final radius = _radius * (1.35 - 0.35 * shown) / zoom;
      canvas
        ..drawCircle(
          mark.at,
          radius,
          Paint()..color = Color.fromRGBO(90, 92, 100, 0.34 * shown),
        )
        ..drawCircle(
          mark.at,
          radius,
          Paint()
            ..color = Color.fromRGBO(255, 255, 255, 0.75 * shown)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5 / zoom,
        );
    }
  }

  @override
  bool shouldRepaint(_Dots oldDelegate) =>
      marks != oldDelegate.marks || zoom != oldDelegate.zoom;
}
