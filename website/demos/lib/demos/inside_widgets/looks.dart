import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/inside_measured/_ink.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ThreeLooks({super.key}) extends StatefulWidget {
  @override
  State<ThreeLooks> createState() => _ThreeLooksState();
}

class _ThreeLooksState() extends State<ThreeLooks> {
  var _on = false;

  void _set(bool on) => setState(() => _on = on);

  // #docregion looks
  @override
  Widget build(BuildContext context) {
    final ink = FigureInk.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 34,
      children: [
        GlassSwitch(value: _on, onChanged: _set, semanticLabel: 'Glass'),
        RawGlassSwitch(
          value: _on,
          onChanged: _set,
          semanticLabel: 'Needle',
          builder: (context, details) =>
              CustomPaint(painter: _Needle(details, ink)),
        ),
        RawGlassSwitch(
          value: _on,
          onChanged: _set,
          semanticLabel: 'Words',
          builder: (context, details) =>
              CustomPaint(painter: _Words(details, ink)),
        ),
      ],
    );
  }
  // #enddocregion looks
}

class _Needle(final GlassSwitchDetails details, final FigureInk ink)
    extends CustomPainter {
  this
    : super(
        repaint: Listenable.merge([details.thumb, details.progress]),
      );

  @override
  void paint(Canvas canvas, Size size) {
    final metrics = details.metrics;
    final center = details.thumb.value.rect!.center.dx;
    final travelled =
        (center - metrics.inset - metrics.thumbSize.width / 2) / metrics.travel;
    final foot = Offset(size.width / 2, size.height - 1);
    canvas
      ..drawArc(
        Rect.fromCircle(center: foot, radius: 26),
        3.6,
        2.2,
        false,
        Paint()
          ..color = Color.lerp(
            ink.line,
            ink.amber,
            details.progress.value.clamp(0.0, 1.0),
          )!
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 4,
      )
      ..drawLine(
        foot,
        foot + Offset.fromDirection(3.75 + 1.9 * travelled, 21),
        Paint()
          ..color = ink.ink
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2,
      )
      ..drawCircle(foot, 3, Paint()..color = ink.ink);
  }

  @override
  bool shouldRepaint(_Needle old) => old.details != details || old.ink != ink;
}

class _Words(final GlassSwitchDetails details, final FigureInk ink)
    extends CustomPainter {
  this : super(repaint: details.thumb);

  @override
  void paint(Canvas canvas, Size size) {
    final frame = details.thumb.value.rect!;
    canvas.drawRect(frame, Paint()..color = ink.ink);
    for (final (word, at) in [('off', 0.31), ('on', 0.69)]) {
      final place = Offset(size.width * at, size.height / 2);
      ink.write(
        canvas,
        word,
        place,
        color: frame.contains(place) ? ink.pane : ink.quiet,
        weight: FontWeight.w700,
        anchor: Alignment.center,
      );
    }
  }

  @override
  bool shouldRepaint(_Words old) => old.details != details || old.ink != ink;
}
// #enddocregion

const demo = Demo(
  child: ThreeLooks(),
  height: 260,
  zoom: 2.4,
);
