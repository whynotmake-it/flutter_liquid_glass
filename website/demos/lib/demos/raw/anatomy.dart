import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Blueprint({super.key}) extends StatefulWidget {
  @override
  State<Blueprint> createState() => _BlueprintState();
}

class _BlueprintState() extends State<Blueprint> {
  var _value = 0.35;

  // #docregion look
  @override
  Widget build(BuildContext context) => RawGlassSlider(
    value: _value,
    onChanged: (value) => setState(() => _value = value),
    semanticLabel: 'Slider',
    builder: _draw,
  );

  static Widget _draw(BuildContext context, GlassSliderDetails details) =>
      CustomPaint(painter: _Lines(details), size: Size.infinite);
  // #enddocregion look
}

class _Lines(final GlassSliderDetails details) extends CustomPainter {
  this
    : super(
        repaint: Listenable.merge([details.track, details.fill, details.thumb]),
      );

  static const _white = Color(0xFFEAF4FF);
  static const _amber = Color(0xFFFFC94D);

  @override
  void paint(Canvas canvas, Size size) {
    final track = details.track.value;
    final fill = details.fill.value.rect!;
    final GlassFrame(rect: thumb, :lift) = details.thumb.value;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = _white;
    canvas
      ..drawRect(
        Offset.zero & size,
        line..color = _white.withValues(alpha: 0.35),
      )
      ..drawRect(track.rect!, line..color = _white)
      ..drawRect(fill, Paint()..color = _white.withValues(alpha: 0.5))
      ..drawRect(
        thumb!,
        Paint()..color = _amber.withValues(alpha: 0.12 + 0.3 * lift),
      )
      ..drawRect(
        thumb,
        line
          ..color = _amber
          ..strokeWidth = 1.2,
      )
      ..drawLine(
        thumb.centerLeft,
        thumb.centerRight,
        line..strokeWidth = 0.4,
      )
      ..drawLine(thumb.topCenter, thumb.bottomCenter, line);
    void note(String text, Offset at, Color color, {bool centered = false}) {
      final label = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 8,
            color: color,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label
        ..paint(canvas, at - Offset(centered ? label.width / 2 : 0, 0))
        ..dispose();
    }

    note(
      'thumb.rect ${thumb.width.toStringAsFixed(1)} x '
      '${thumb.height.toStringAsFixed(1)}   lift ${lift.toStringAsFixed(2)}',
      thumb.topCenter - const Offset(0, 14),
      _amber,
      centered: true,
    );
    note(
      'fill.rect ${fill.width.toStringAsFixed(1)}',
      Offset(0, size.height + 5),
      _white,
    );
    note(
      'track.rect ${track.rect!.width.toStringAsFixed(1)} x '
      '${track.rect!.height.toStringAsFixed(1)}',
      Offset(size.width - 88, size.height + 5),
      _white,
    );
  }

  @override
  bool shouldRepaint(_Lines oldDelegate) => details != oldDelegate.details;
}
// #enddocregion

class const _Paper() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFF12408A), BlendMode.src);
    for (var i = 0; i * 8 < size.width; i++) {
      final x = i * 8.0;
      final pen = Paint()
        ..color = Color(i % 5 == 0 ? 0x33FFFFFF : 0x14FFFFFF)
        ..strokeWidth = 0.5;
      canvas
        ..drawLine(Offset(x, 0), Offset(x, size.height), pen)
        ..drawLine(Offset(0, x), Offset(size.width, x), pen);
    }
  }

  @override
  bool shouldRepaint(_Paper oldDelegate) => false;
}

const demo = Demo(
  child: CustomPaint(
    painter: _Paper(),
    child: Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32),
        child: SizedBox(width: 250, child: Blueprint()),
      ),
    ),
  ),
  frame: DemoFrame.bare,
  height: 300,
  zoom: 2.4,
  brightness: Brightness.dark,
);
