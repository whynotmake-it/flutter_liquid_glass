import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Draws where [place] has been, from 0 at the bottom to 1 at the top: the
/// line moves on for a while after each tap.
class const Trail({
  required final String label,
  required final ValueNotifier<int> taps,
  required final Animation<double> place,
  required final Color color,
  super.key,
}) extends StatefulWidget {
  @override
  State<Trail> createState() => _TrailState();
}

class _TrailState() extends State<Trail> with SingleTickerProviderStateMixin {
  static const _after = 1.3;

  late final Ticker _ticker = createTicker(_tick);
  final _points = <_Point>[];
  final _drawn = ValueNotifier(0);
  var _time = 0.0;
  var _elapsed = Duration.zero;
  var _tappedAt = 0.0;

  @override
  void initState() {
    super.initState();
    widget.taps.addListener(_tap);
  }

  void _tap() {
    _tappedAt = _time;
    final drawn = _points.lastOrNull?.value ?? widget.place.value;
    _points.add((time: _time, value: drawn, tap: true));
    if (_ticker.isActive) return;
    _elapsed = Duration.zero;
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    _time += (elapsed - _elapsed).inMicroseconds / 1e6;
    _elapsed = elapsed;
    _points.add((time: _time, value: widget.place.value, tap: false));
    _points.removeWhere((point) => point.time < _time - 8);
    _drawn.value++;
    if (_time - _tappedAt > _after) _ticker.stop();
  }

  @override
  void dispose() {
    widget.taps.removeListener(_tap);
    _ticker.dispose();
    _drawn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        widget.label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: GlassDynamicColor.resolve(GlassColors.label, context),
        ),
      ),
      const SizedBox(height: 8),
      Expanded(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: _TrailPainter(
              this,
              color: GlassDynamicColor.resolve(widget.color, context),
              rule: GlassDynamicColor.resolve(GlassColors.separator, context),
            ),
          ),
        ),
      ),
    ],
  );
}

typedef _Point = ({double time, double value, bool tap});

class _TrailPainter(
  final _TrailState trail, {
  required final Color color,
  required final Color rule,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([trail._drawn, trail.widget.place]));

  static const double _speed = 280;
  static const double _pen = 13;

  @override
  void paint(Canvas canvas, Size size) {
    final right = size.width - _pen;
    double yOf(double value) => _pen + (size.height - 2 * _pen) * (1 - value);
    Offset at(_Point point) =>
        Offset(right - (trail._time - point.time) * _speed, yOf(point.value));

    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, 0, size.width, size.height));
    final rules = Paint()..color = rule;
    for (final value in const [0.0, 1.0]) {
      canvas.drawLine(
        Offset(0, yOf(value)),
        Offset(size.width, yOf(value)),
        rules,
      );
    }
    final taps = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..strokeWidth = 1.5;
    for (final point in trail._points) {
      if (!point.tap) continue;
      final x = at(point).dx;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), taps);
    }
    final now = Offset(right, yOf(trail.widget.place.value));
    final line = Path()..moveTo(now.dx, now.dy);
    for (final point in trail._points.reversed) {
      final to = at(point);
      line.lineTo(to.dx, to.dy);
    }
    final first = trail._points.firstOrNull;
    line.lineTo(0, first == null ? now.dy : at(first).dy);
    canvas
      ..drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawCircle(now, 11, Paint()..color = color)
      ..restore();
  }

  @override
  bool shouldRepaint(_TrailPainter oldDelegate) =>
      color != oldDelegate.color || rule != oldDelegate.rule;
}
