import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/springs/_chart.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SpringPresets({super.key}) extends StatefulWidget {
  @override
  State<SpringPresets> createState() => _SpringPresetsState();
}

class _SpringPresetsState() extends State<SpringPresets> {
  static const _presets = {
    'smooth': Spring.smooth,
    'snappy': Spring.snappy,
    'bouncy': Spring.bouncy,
    'interactive': Spring.interactive,
  };

  final _seconds = MotionValue<double>(1);
  var _name = 'bouncy';

  void _play(String name) {
    setState(() => _name = name);
    withoutAnimation(() => _seconds.target = 0);
    withAnimation(
      const TimingCurve.linear(duration: 1),
      () => _seconds.target = 1,
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 380,
          child: GlassSegmentedControl<String>(
            segments: [
              for (final name in _presets.keys)
                GlassSegment(value: name, label: Text(name)),
            ],
            groupValue: _name,
            onChanged: _play,
          ),
        ),
      ),
      const SizedBox(height: 14),
      Expanded(
        child: CustomPaint(
          size: Size.infinite,
          painter: _Course(
            _presets[_name]!,
            seconds: _seconds,
            ink: GlassDynamicColor.resolve(GlassColors.label, context),
            tint: GlassDynamicColor.resolve(GlassColors.systemBlue, context),
          ),
        ),
      ),
    ],
  );
}

class _Course(
  final Spring spring, {
  required final MotionValue<double> seconds,
  required final Color ink,
  required final Color tint,
}) extends CustomPainter {
  this : super(repaint: seconds);

  final _value = MotionValue<double>(0)..retarget(0, 1, spring: spring);

  @override
  void paint(Canvas canvas, Size size) {
    const ball = 26.0;
    final chart = Chart(
      size: Size(size.width - ball * 2, size.height),
      seconds: 1,
      ink: ink,
    );
    final now = seconds.value;
    chart
      ..paintGround(canvas)
      ..paintLine(canvas, _value.valueAt, color: tint, until: now);
    canvas.drawCircle(
      Offset(size.width - ball / 2, chart.y(_value.valueAt(now))),
      ball / 2,
      Paint()..color = tint,
    );
  }

  @override
  bool shouldRepaint(_Course oldDelegate) =>
      spring != oldDelegate.spring || ink != oldDelegate.ink;
}
// #enddocregion

const demo = Demo(
  child: SpringPresets(),
  height: 420,
  zoom: 1.35,
  padding: EdgeInsets.fromLTRB(28, 20, 28, 14),
);
