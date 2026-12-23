import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/inside_measured/_ink.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FilmOfATap({super.key}) extends StatelessWidget {
  static const _moments = [0.0, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5, 0.8];
  static const _release = 0.12;

  static List<_Frame> _tap() {
    final motion = SwitchMotion(value: false)..pointerDown(0, 20);
    final frames = <_Frame>[];
    for (final t in _moments) {
      if (motion.isTouched && t > _release) motion.pointerUp(_release, 20);
      motion.advance(t);
      frames.add(_frameOf(motion, t));
    }
    return frames;
  }

  static _Frame _frameOf(SwitchMotion motion, double t) {
    final metrics = motion.metrics;
    final size = motion.lens.size(t);
    return (
      t: t,
      track: Offset.zero & metrics.trackSize,
      thumb: Rect.fromCenter(
        center: Offset(
          metrics.inset + metrics.thumbSize.width / 2 + motion.thumb,
          metrics.trackSize.height / 2,
        ),
        width: size.width,
        height: size.height,
      ),
      lift: motion.lens.progress(t),
      color: motion.color,
    );
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(620, 200),
    painter: _Film(_tap(), FigureInk.of(context)),
  );
}

typedef _Frame = ({
  double t,
  Rect track,
  Rect thumb,
  double lift,
  double color,
});

class _Film(final List<_Frame> frames, final FigureInk ink)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (final (index, frame) in frames.indexed) {
      canvas
        ..save()
        ..translate(size.width * (index % 5 + 0.5) / 5, 40 + index ~/ 5 * 104)
        ..scale(1.35)
        ..translate(-frame.track.width / 2, -frame.track.height / 2);
      _paintSwitch(canvas, frame);
      canvas.restore();
    }
  }

  void _paintSwitch(Canvas canvas, _Frame frame) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(frame.track, const Radius.circular(14)),
      Paint()..color = Color.lerp(ink.line, ink.edge, frame.color)!,
    );
    final thumb = RRect.fromRectAndRadius(
      frame.thumb,
      Radius.circular(frame.thumb.height / 2),
    );
    final face = const Color(0xFFFFFFFF).withValues(
      alpha: 1 - 0.7 * frame.lift.clamp(0, 1),
    );
    canvas
      ..drawRRect(thumb, Paint()..color = face)
      ..drawRRect(
        thumb,
        Paint()
          ..color = ink.ink
          ..style = PaintingStyle.stroke,
      );
    ink.write(
      canvas,
      '${frame.t.toStringAsFixed(2)} s',
      Offset(frame.track.width / 2, 40),
      size: 10,
      color: ink.quiet,
      anchor: Alignment.topCenter,
    );
  }

  @override
  bool shouldRepaint(_Film old) => old.ink != ink;
}
// #enddocregion

const demo = Demo(
  child: FilmOfATap(),
  height: 240,
  padding: EdgeInsets.zero,
);
