import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/springs/_chart.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SpringTuner({super.key}) extends StatefulWidget {
  @override
  State<SpringTuner> createState() => _SpringTunerState();
}

class _SpringTunerState() extends State<SpringTuner> {
  var _duration = 0.5;
  var _bounce = 0.0;

  @override
  Widget build(BuildContext context) {
    final ink = GlassDynamicColor.resolve(GlassColors.label, context);
    final spring = Spring(duration: _duration, bounce: _bounce);
    return Column(
      children: [
        Row(
          spacing: 28,
          children: [
            _Knob(
              'duration ${_duration.toStringAsFixed(2)}',
              value: _duration,
              min: 0.15,
              max: 1,
              onChanged: (duration) => setState(() => _duration = duration),
            ),
            _Knob(
              'bounce ${_bounce.toStringAsFixed(2)}',
              value: _bounce,
              min: -0.5,
              max: 0.8,
              onChanged: (bounce) => setState(() => _bounce = bounce),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: CustomPaint(
            size: Size.infinite,
            painter: _Course(spring, ink: ink),
          ),
        ),
      ],
    );
  }
}

class const _Knob(
  final String label, {
  required final double value,
  required final double min,
  required final double max,
  required final ValueChanged<double> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: GlassDynamicColor.resolve(GlassColors.label, context),
          ),
        ),
        GlassSlider(
          value: value,
          min: min,
          max: max,
          onChanged: onChanged,
          semanticLabel: label,
        ),
      ],
    ),
  );
}

class _Course(final Spring spring, {required final Color ink})
    extends CustomPainter {
  final _value = MotionValue<double>(0)..retarget(0, 1, spring: spring);

  @override
  void paint(Canvas canvas, Size size) {
    Chart(size: size, seconds: 1.5, ink: ink, high: 1.6)
      ..paintGround(canvas)
      ..paintLine(canvas, _value.valueAt, color: const Color(0xFFFF7A1A));
  }

  @override
  bool shouldRepaint(_Course oldDelegate) =>
      spring != oldDelegate.spring || ink != oldDelegate.ink;
}
// #enddocregion

const demo = Demo(
  child: SpringTuner(),
  height: 400,
  zoom: 1.35,
  padding: EdgeInsets.fromLTRB(28, 18, 28, 14),
);
