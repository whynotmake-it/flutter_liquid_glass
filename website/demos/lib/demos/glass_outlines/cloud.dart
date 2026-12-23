import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion look
Path _cloud(Size size) => Path()
  ..addRRect(
    RRect.fromLTRBR(0, 56, size.width, size.height, const Radius.circular(32)),
  )
  ..addOval(Rect.fromCircle(center: const Offset(82, 54), radius: 52))
  ..addOval(Rect.fromCircle(center: const Offset(144, 64), radius: 38));

class const Cloud({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassSurface(
    outline: const GlassPathBorder(_cloud),
    glass: const Glass.clear(),
    child: SizedBox(width: 210, height: 120, child: child),
  );
}
// #enddocregion look

class const Sky({super.key}) extends StatefulWidget {
  @override
  State<Sky> createState() => _SkyState();
}

class _SkyState() extends State<Sky> {
  static const _home = Offset(-74, 34);
  final _place = MotionValue(_home);

  void _drag(DragUpdateDetails drag) => withSpring(
    Spring.interactive,
    () => _place.target += drag.delta,
    tracking: true,
  );

  void _drift(_) => withSpring(Spring.bouncy, () => _place.target = _home);

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SunPainter(GlassTraits.of(context).brightness),
    child: Center(
      child: MotionTransition(
        offset: _place,
        child: GestureDetector(
          dragStartBehavior: DragStartBehavior.down,
          onPanUpdate: _drag,
          onPanEnd: _drift,
          child: Cloud(
            child: Align(
              alignment: const Alignment(-0.1, 0.35),
              child: ListenableBuilder(
                listenable: _place,
                builder: (context, _) => Text(
                  '${_degrees(_place.value)}\u00B0',
                  style: const TextStyle(
                    color: Color(0xFFFFFFFF),
                    fontSize: 40,
                    fontWeight: FontWeight.w600,
                    shadows: [Shadow(color: Color(0x66000000), blurRadius: 10)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  static int _degrees(Offset cloud) {
    final open = (cloud - _SunPainter.sun).distance / 160;
    return (17 + 7 * open.clamp(0, 1)).round();
  }
}

class const _SunPainter(final Brightness brightness) extends CustomPainter {
  static const sun = Offset(64, -30);

  @override
  void paint(Canvas canvas, Size size) {
    final night = brightness == Brightness.dark;
    final center = size.center(sun);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: night
              ? const [Color(0xFF0B1033), Color(0xFF3B3F8F)]
              : const [Color(0xFF2E7DE0), Color(0xFFA9DBF5)],
        ).createShader(Offset.zero & size),
    );
    final light = night ? const Color(0xFFF3EFD9) : const Color(0xFFFFD23F);
    for (final (radius, alpha) in const [(118.0, 0.12), (88.0, 0.2)]) {
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = light.withValues(alpha: alpha),
      );
    }
    canvas.drawCircle(center, 58, Paint()..color = light);
  }

  @override
  bool shouldRepaint(_SunPainter oldDelegate) =>
      brightness != oldDelegate.brightness;
}
// #enddocregion

const demo = Demo(
  frame: DemoFrame.bare,
  child: Sky(),
  height: 420,
  zoom: 1.7,
);
