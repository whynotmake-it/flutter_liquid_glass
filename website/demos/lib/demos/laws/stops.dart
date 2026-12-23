import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ShutterRail(final SliderMotion motion, {super.key})
    extends StatefulWidget {
  static const rail = Key('rail');
  static const stops = ['1/30', '1/60', '1/125', '1/250', '1/500'];

  @override
  State<ShutterRail> createState() => _ShutterRailState();
}

class _ShutterRailState() extends State<ShutterRail> {
  late final List<Interaction> _interactions = [
    FollowInteraction(
      RailFinger(widget.motion),
      role: InteractionRole.observer,
    ),
    DragInteraction(axis: Axis.horizontal),
  ];
  late final _bead = widget.motion.select((motion) {
    final lens = motion.lens;
    final size = lens.size(motion.now);
    return GlassFrame(
      rect: Rect.fromCenter(
        center: Offset(motion.thumbCenter + lens.shift(motion.now), 28),
        width: size.width * lens.scaleX(motion.now),
        height: size.height * lens.scaleY(motion.now),
      ),
      lift: lens.progress(motion.now).clamp(0.0, 1.0),
    );
  });
  late final _stop = widget.motion.select(
    (motion) => (motion.value * (motion.ticks - 1)).round(),
  );

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: ValueListenableBuilder(
      valueListenable: _stop,
      builder: (context, stop, child) => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Text(
            ShutterRail.stops[stop],
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: Color(0xFFFFFFFF),
            ),
          ),
          InputRegion(
            interactions: _interactions,
            semantics: SemanticsProperties(
              label: 'Shutter',
              value: ShutterRail.stops[stop],
            ),
            child: child!,
          ),
        ],
      ),
      child: SizedBox(
        key: ShutterRail.rail,
        width: widget.motion.width,
        height: 56,
        child: CustomPaint(
          painter: RailPainter(widget.motion.tickCenters),
          child: GlassSurface.live(
            role: GlassRole.lens,
            frame: _bead,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    ),
  );
}

class RailFinger(final SliderMotion motion) extends PointerFollower {
  @override
  void down(PointerDownInput input) =>
      motion.pointerDown(input.time, input.position.dx);

  @override
  void move(PointerMoveInput input) =>
      motion.pointerMove(input.time, input.position.dx);

  @override
  void up(PointerUpInput input) =>
      motion.pointerUp(input.time, input.position.dx);

  @override
  void cancel(PointerCancelInput input) => motion.pointerCancel(input.time);
}

class RailPainter(final List<double> stops) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final line = Paint()
      ..color = const Color(0x99FFFFFF)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(stops.first, y), Offset(stops.last, y), line);
    for (final x in stops) {
      canvas.drawCircle(
        Offset(x, y),
        5.5,
        Paint()..color = const Color(0xFFFFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(RailPainter old) => old.stops != stops;
}
// #enddocregion

class const StopsDemo({super.key}) extends StatefulWidget {
  @override
  State<StopsDemo> createState() => _StopsDemoState();
}

class _StopsDemoState() extends State<StopsDemo> {
  final _motion = SliderMotion(
    width: 216,
    value: 0,
    ticks: 5,
    metrics: GlassSliderMetrics.ios.copyWith(
      thumbSize: const Size(34, 34),
      liftedThumbSize: const Size(52, 52),
    ),
  );
  var _grab = 0.0;
  var _from = 0.0;
  var _finger = 0.0;

  void _land(double x) {
    _grab = x;
    _from = _finger = _motion.position;
  }

  void _follow(double x) {
    final travel = x - _grab;
    final past = math.max(0, travel.abs() - SliderMotion.panSlop);
    _finger = (_from + travel.sign * past / _motion.width).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.dunes,
    plot: LawPlot(
      law: _motion,
      seconds: 3,
      low: -0.06,
      high: 1.06,
      rules: const [(0, '1'), (0.25, '2'), (0.5, '3'), (0.75, '4'), (1, '5')],
      lines: [
        Line('Bead', GlassColors.systemBlue, () => _motion.position),
        Line('Finger', GlassColors.systemGray, () => _finger),
      ],
    ),
    child: Listener(
      onPointerDown: (touch) => _land(touch.position.dx),
      onPointerMove: (touch) => _follow(touch.position.dx),
      child: ShutterRail(_motion),
    ),
  );
}

const demo = Demo(
  child: StopsDemo(),
  frame: DemoFrame.bare,
  height: 380,
  zoom: 1.35,
);
