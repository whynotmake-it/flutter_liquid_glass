import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// An app window on an iPad's desk: a finger on its corner resizes it, and
/// it tells its size, its size class and its window buttons to [child] as a
/// real one does.
class const DeskWindow({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<DeskWindow> createState() => _DeskWindowState();
}

class _DeskWindowState() extends State<DeskWindow> {
  static const double _narrowest = 380;

  double? _width;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, desk) {
      final widest = desk.maxWidth;
      final width = (_width ?? widest).clamp(
        math.min<double>(_narrowest, widest),
        widest,
      );
      return Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: _Frame(
            size: Size(width, desk.maxHeight),
            onDragged: (by) => setState(() => _width = width + by),
            child: widget.child,
          ),
        ),
      );
    },
  );
}

class const _Frame({
  required final Size size,
  required final ValueChanged<double> onDragged,
  required final Widget child,
}) extends StatelessWidget {
  static const double _radius = 26;
  static const double _buttonsLine = 27;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(_radius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x59000000),
          blurRadius: 34,
          offset: Offset(0, 12),
        ),
      ],
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        ClipRSuperellipse(
          borderRadius: BorderRadius.circular(_radius),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: size,
              padding: const EdgeInsets.only(top: 5),
              viewPadding: const EdgeInsets.only(top: 5),
            ),
            child: GlassEnvironmentOverride(
              horizontalSizeClass:
                  size.width < GlassEnvironment.regularWidthFrom
                  ? GlassSizeClass.compact
                  : GlassSizeClass.regular,
              windowControls: const GlassWindowControls(
                left: 62,
                lineCenter: _buttonsLine,
              ),
              child: HeroControllerScope.none(
                child: Navigator(
                  onGenerateRoute: (settings) =>
                      GlassPageRoute<void>(builder: (context) => child),
                ),
              ),
            ),
          ),
        ),
        const Positioned(
          left: 20,
          top: _buttonsLine - 6,
          child: _Buttons(),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanUpdate: (details) => onDragged(details.delta.dx),
            child: const CustomPaint(
              key: ValueKey('corner'),
              size: Size.square(44),
              painter: _Corner(),
            ),
          ),
        ),
      ],
    ),
  );
}

class const _Buttons() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Row(
    spacing: 3,
    children: [
      _Dot(Color(0xFFFF5F57)),
      _Dot(Color(0xFFFEBC2E)),
      _Dot(Color(0xFF28C840)),
    ],
  );
}

class const _Dot(final Color color) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 12,
    child: DecoratedBox(
      decoration: ShapeDecoration(color: color, shape: const CircleBorder()),
    ),
  );
}

class const _Corner() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => canvas.drawArc(
    Rect.fromCircle(
      center: size.bottomRight(const Offset(-28, -28)),
      radius: 19,
    ),
    0.35,
    math.pi / 2 - 0.7,
    false,
    Paint()
      ..color = const Color(0xFF8E8E93)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4,
  );

  @override
  bool shouldRepaint(_Corner oldDelegate) => false;
}
