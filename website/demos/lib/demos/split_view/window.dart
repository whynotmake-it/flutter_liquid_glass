import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/split_view/basic.dart' show TravelGuide;
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TabletWindow({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<TabletWindow> createState() => _TabletWindowState();
}

class _TabletWindowState() extends State<TabletWindow> {
  static const _height = 580.0;

  var _width = 920.0;

  void _resize(DragUpdateDetails details) => setState(
    () => _width = (_width + details.delta.dx).clamp(400, 920),
  );

  @override
  Widget build(BuildContext context) {
    final wide = _width >= GlassEnvironment.regularWidthFrom;
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: SizedBox(
          width: _width,
          height: _height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRSuperellipse(
                borderRadius: BorderRadius.circular(28),
                child: MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(size: Size(_width, _height)),
                  child: GlassEnvironmentOverride(
                    formFactor: GlassFormFactor.tablet,
                    horizontalSizeClass: wide
                        ? GlassSizeClass.regular
                        : GlassSizeClass.compact,
                    child: widget.child,
                  ),
                ),
              ),
              Positioned(
                right: -14,
                bottom: -14,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: _resize,
                  child: const CustomPaint(
                    key: ValueKey('corner'),
                    size: Size.square(44),
                    painter: CornerPainter(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// #enddocregion

class const CornerPainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => canvas.drawArc(
    Rect.fromCircle(center: const Offset(6, 6), radius: 31),
    math.pi / 12,
    math.pi / 3,
    false,
    Paint()
      ..color = const Color(0xE6FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6,
  );

  @override
  bool shouldRepaint(CornerPainter oldDelegate) => false;
}

class const Wallpaper({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image(image: Photo.aurora.image, fit: BoxFit.cover),
      child,
    ],
  );
}

const demo = Demo(
  child: Wallpaper(child: TabletWindow(child: TravelGuide())),
  frame: DemoFrame.bare,
  width: 1000,
  height: 636,
);
