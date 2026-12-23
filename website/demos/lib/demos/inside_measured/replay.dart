import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/inside_measured/_ink.dart';
import 'package:glass_docs_demos/demos/inside_measured/_recording.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ReplayedSwitch({super.key}) extends StatefulWidget {
  @override
  State<ReplayedSwitch> createState() => _ReplayedSwitchState();
}

class _ReplayedSwitchState() extends State<ReplayedSwitch> {
  static const _length = 3.0;

  // #docregion replay
  final _motion = SwitchMotion(value: false);
  late double _began = _motion.clock.now + 0.5;
  void Function()? _cancel;

  void _play(double start) {
    _began = start;
    _motion.pointerDown(start, 0);
    _touch(1);
  }

  void _touch(int index) {
    final (:t, :x) = Recording.finger[index];
    _cancel = _motion.clock.schedule(_began + t, (now) {
      if (index < Recording.finger.length - 1) {
        _motion.pointerMove(now, x);
        _touch(index + 1);
      } else {
        _motion.pointerUp(now, x);
        _cancel = _motion.clock.schedule(_began + _length, _play);
      }
    });
  }
  // #enddocregion replay

  late final _details = GlassSwitchDetails(
    thumb: _motion.select((motion) {
      final lens = motion.lens;
      final metrics = motion.metrics;
      final size = lens.size(motion.now);
      return GlassFrame(
        rect: Rect.fromCenter(
          center: Offset(
            metrics.inset +
                metrics.thumbSize.width / 2 +
                motion.thumb +
                lens.shift(motion.now),
            metrics.trackSize.height / 2,
          ),
          width: size.width * lens.scaleX(motion.now),
          height: size.height * lens.scaleY(motion.now),
        ),
        lift: lens.progress(motion.now).clamp(0.0, 1.0),
      );
    }),
    progress: _motion.select((motion) => motion.color),
    states: const {},
  );

  @override
  void initState() {
    super.initState();
    _cancel = _motion.clock.schedule(_began, _play);
  }

  @override
  void dispose() {
    _cancel?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: _motion,
    child: SizedBox.fromSize(
      size: _details.metrics.trackSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: GlassSwitchTrack(
              details: _details,
              activeColor: GlassColors.systemGreen.resolveFrom(context),
              inactiveColor: GlassColors.tertiaryLabel.resolveFrom(context),
            ),
          ),
          Positioned.fill(child: GlassSwitchThumb(details: _details)),
          Positioned.fill(
            child: CustomPaint(
              painter: _Recorded(
                _details,
                () => _motion.now - _began,
                FigureInk.of(context).red,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Recorded(
  final GlassSwitchDetails details,
  final double Function() time,
  final Color color,
) extends CustomPainter {
  this : super(repaint: details.thumb);

  @override
  void paint(Canvas canvas, Size size) {
    final metrics = details.metrics;
    final now = time();
    final frame = Recording.thumb.lastWhere(
      (frame) => frame.t <= now,
      orElse: () => Recording.thumb.first,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(
            metrics.inset + metrics.thumbSize.width / 2 + frame.x,
            size.height / 2,
          ),
          width: frame.width,
          height: frame.height,
        ),
        Radius.circular(frame.height / 2),
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6,
    );
  }

  @override
  bool shouldRepaint(_Recorded old) =>
      old.details != details || old.color != color;
}
// #enddocregion

const demo = Demo(
  child: ReplayedSwitch(),
  height: 280,
  zoom: 4,
  padding: EdgeInsets.zero,
);
