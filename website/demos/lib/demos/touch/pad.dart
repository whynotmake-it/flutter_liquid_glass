import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FilterPad({super.key}) extends StatefulWidget {
  @override
  State<FilterPad> createState() => _FilterPadState();
}

class _FilterPadState() extends State<FilterPad> {
  static const _size = Size(320, 190);
  final _finger = MotionValue(const Offset(96, 124));
  final _press = MotionValue<double>(0);

  // #docregion look
  late final _frame = MotionSelection(() {
    final press = _press.value;
    return GlassFrame(
      shape: const LiquidRoundedSuperellipse(radius: 34),
      scaleX: 1 + 0.03 * press,
      scaleY: 1 + 0.03 * press,
      glow: press < 0.01
          ? null
          : GlassTouchGlow(
              center: _finger.value,
              spot: 0.5 * press.clamp(0, 1),
              sigma: 46,
              wash: 0.05 * press.clamp(0, 1),
            ),
    );
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onPanDown: (touch) => _touch(touch.localPosition),
    onPanUpdate: (touch) => _touch(touch.localPosition),
    onPanEnd: (_) => _release(),
    onPanCancel: _release,
    child: GlassSurface.live(
      frame: _frame,
      child: SizedBox.fromSize(
        size: _size,
        child: _Readout(finger: _finger),
      ),
    ),
  );
  // #enddocregion look

  void _touch(Offset finger) => withSpring(Spring.snappy, () {
    _press.target = 1;
    _finger.target = Offset(
      finger.dx.clamp(20, _size.width - 20),
      finger.dy.clamp(20, _size.height - 20),
    );
  });

  void _release() => withSpring(Spring.bouncy, () => _press.target = 0);
}

class const _Readout({required final MotionValue<Offset> finger})
    extends StatelessWidget {
  static String _cutoff(Offset at) {
    final hertz = 40 * math.pow(2, at.dx / 320 * 8.6);
    return hertz < 1000
        ? '${hertz.round()} Hz'
        : '${(hertz / 1000).toStringAsFixed(1)} kHz';
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Curve(finger, GlassTheme.colorsOf(context).label),
    child: Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
        child: ListenableBuilder(
          listenable: finger,
          builder: (context, _) => Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Cutoff ${_cutoff(finger.value)}', style: _label),
              Text(
                'Peak ${(100 - finger.value.dy / 1.9).round()}%',
                style: _label,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  static const _label = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

class const _Curve(final MotionValue<Offset> finger, final Color ink)
    extends CustomPainter {
  this : super(repaint: finger);

  @override
  void paint(Canvas canvas, Size size) {
    final at = finger.value;
    final base = size.height * 0.72;
    final path = Path()..moveTo(0, base);
    for (var x = 2.0; x <= size.width; x += 2) {
      final far = (x - at.dx) / 26;
      final past = x < at.dx ? base : base + (size.height - base) * far / 3;
      final peak = (base - at.dy) * math.exp(-far * far);
      path.lineTo(x, past - peak);
    }
    canvas
      ..clipRect(Offset.zero & size)
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = ink,
      )
      ..drawCircle(at, 7, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_Curve oldDelegate) =>
      finger != oldDelegate.finger || ink != oldDelegate.ink;
}
// #enddocregion

const demo = Demo(
  child: FilterPad(),
  backdrop: Backdrop.aurora,
  height: 420,
  zoom: 1.7,
);
