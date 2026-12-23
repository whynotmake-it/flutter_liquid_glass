import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Warmth({super.key}) extends StatefulWidget {
  @override
  State<Warmth> createState() => _WarmthState();
}

class _WarmthState() extends State<Warmth> {
  var _kelvin = 4600.0;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSlider(
    value: _kelvin,
    min: 2700,
    max: 6500,
    onChanged: (kelvin) => setState(() => _kelvin = kelvin),
    semanticLabel: 'Warmth',
    semanticFormatterCallback: (kelvin) => '${kelvin.round()} kelvin',
    style: GlassSliderStyle(
      metrics: GlassSliderMetrics.ios.copyWith(trackHeight: 14),
      builder: (context, details) => Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _WarmthTrack(details.track)),
          ),
          Positioned.fill(child: GlassSliderThumb(details: details)),
        ],
      ),
    ),
  );
  // #enddocregion look
}

class _WarmthTrack(final MotionSelection<GlassFrame> track)
    extends CustomPainter {
  this : super(repaint: track);

  @override
  void paint(Canvas canvas, Size size) {
    final box = track.value.rect!;
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(box.height / 2)),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFFFF8A2B),
            Color(0xFFFFD9A0),
            Color(0xFFF4F1FF),
            Color(0xFF8CB8FF),
          ],
        ).createShader(box),
    );
  }

  @override
  bool shouldRepaint(_WarmthTrack old) => old.track != track;
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 280, child: Warmth()),
  height: 300,
  zoom: 2.2,
);
