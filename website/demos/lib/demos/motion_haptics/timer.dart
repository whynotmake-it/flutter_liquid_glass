import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TimerStrip({super.key}) extends StatefulWidget {
  @override
  State<TimerStrip> createState() => _TimerStripState();
}

class _TimerStripState() extends State<TimerStrip> {
  static const _apart = 34.0;
  static const _band = RubberBand(-12 * _apart, 0, dimension: 90);

  final _x = MotionValue<double>(-4 * _apart);
  var _from = 0.0;
  var _minutes = 4;

  // #docregion play
  void _show(double x) {
    _x.target = _band.apply(x);
    final minutes = (-x / _apart).round().clamp(0, 12);
    if (minutes == _minutes) return;
    _minutes = minutes;
    final atEnd = minutes == 0 || minutes == 12;
    (atEnd ? MotionHaptic.rigidImpact : MotionHaptic.selection).play(context);
  }
  // #enddocregion play

  late final List<Interaction> _interactions = [
    DragInteraction(
      axis: Axis.horizontal,
      onStart: (drag) => _from = _x.value,
      onUpdate: (drag) => _show(_from + drag.translation.dx),
      onEnd: (drag) => _settle(),
      onCancel: (t) => _settle(),
    ),
  ];

  void _settle() =>
      withSpring(Spring.snappy, () => _x.target = -_minutes * _apart);

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: _interactions,
    child: SizedBox(
      width: 320,
      height: 84,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: Minutes(
                _x,
                _apart,
                DefaultTextStyle.of(context).style,
              ),
            ),
          ),
          const GlassSurface(
            glass: Glass.clear(),
            child: SizedBox.square(dimension: 64),
          ),
        ],
      ),
    ),
  );
}

class Minutes(
  final MotionValue<double> x,
  final double apart,
  final TextStyle style,
) extends CustomPainter {
  this : super(repaint: x);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    for (var minute = 0; minute <= 12; minute++) {
      final text = TextPainter(
        text: TextSpan(
          text: '$minute',
          style: style.copyWith(
            color: const Color(0xFFFFFFFF),
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final at = size.center(Offset(x.value + minute * apart, 0));
      text.paint(canvas, at - text.size.center(Offset.zero));
    }
  }

  @override
  bool shouldRepaint(Minutes oldDelegate) => oldDelegate.x != x;
}

// #docregion player
final class HapticTrace() extends Motion implements MotionHapticPlayer {
  static const _kept = 3.0;

  final _played = <(MotionHaptic, double)>[];

  /// What played in the last seconds, each with its age.
  Iterable<(MotionHaptic, double)> get marks =>
      _played.map((mark) => (mark.$1, now - mark.$2));

  @override
  bool get holds => _played.isNotEmpty;

  @override
  void didAdvance(double t) =>
      _played.removeWhere((mark) => t - mark.$2 > _kept);

  @override
  void touchBegan() {}

  @override
  void prepare(MotionHaptic haptic) {}

  @override
  void play(MotionHaptic haptic, {double intensity = 1}) {
    _played.add((haptic, clock.now));
    const FlutterHapticPlayer().play(haptic, intensity: intensity);
    changed();
  }
}
// #enddocregion player
// #enddocregion

class const TracedTimer({super.key}) extends StatefulWidget {
  @override
  State<TracedTimer> createState() => _TracedTimerState();
}

class _TracedTimerState() extends State<TracedTimer> {
  final _trace = HapticTrace();
  late final _now = _trace.select((trace) => trace.now);

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: _trace,
    child: MotionHapticScope(
      player: _trace,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 14,
        children: [
          const TimerStrip(),
          CustomPaint(
            painter: _TracePainter(_trace, _now),
            child: const SizedBox(width: 320, height: 60),
          ),
        ],
      ),
    ),
  );
}

class _TracePainter(final HapticTrace trace, Listenable now)
    extends CustomPainter {
  this : super(repaint: now);

  static const _speed = 110.0;

  @override
  void paint(Canvas canvas, Size size) {
    final base = size.height - 4;
    canvas.drawLine(
      Offset(0, base),
      Offset(size.width, base),
      Paint()
        ..color = const Color(0x66FFFFFF)
        ..strokeWidth = 1.5,
    );
    for (final (haptic, age) in trace.marks) {
      final x = size.width - 4 - _speed * age;
      if (x < 0) continue;
      final height = haptic == MotionHaptic.selection ? 20.0 : 48.0;
      canvas.drawLine(
        Offset(x, base - 4),
        Offset(x, base - height),
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_TracePainter oldDelegate) => oldDelegate.trace != trace;
}

const demo = Demo(
  child: TracedTimer(),
  backdrop: Backdrop.bloom,
  height: 320,
  zoom: 1.5,
);
