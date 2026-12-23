import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class _Drop(final Color color, final Offset home, final double radius) {
  // #docregion frame
  late final center = MotionValue(home);

  late final frame = MotionSelection(() {
    final speed = center.velocity;
    return GlassFrame(
      shape: const LiquidOval(),
      rect: Rect.fromCircle(center: center.value, radius: radius),
      scaleX: 1 + math.min(speed.dx.abs() / 6000, 0.16),
      scaleY: 1 + math.min(speed.dy.abs() / 6000, 0.16),
    );
  });
  // #enddocregion frame
}

class const PaintDrops({super.key}) extends StatefulWidget {
  @override
  State<PaintDrops> createState() => _PaintDropsState();
}

class _PaintDropsState() extends State<PaintDrops> {
  final _drops = [
    _Drop(const Color(0xD9FF3B7F), const Offset(66, 84), 44),
    _Drop(const Color(0xD9FFC400), const Offset(180, 116), 56),
    _Drop(const Color(0xD900A6FF), const Offset(296, 78), 40),
  ];
  _Drop? _held;

  void _grab(Offset finger) => _held = _drops
      .where((drop) => (drop.center.value - finger).distance < drop.radius)
      .firstOrNull;

  void _follow(Offset finger) =>
      withSpring(Spring.snappy, () => _held?.center.target = finger);

  void _release() => withSpring(Spring.bouncy, () {
    _held?.center.target = _held!.home;
    _held = null;
  });

  // #docregion look
  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanDown: (touch) => _grab(touch.localPosition),
    onPanUpdate: (touch) => _follow(touch.localPosition),
    onPanEnd: (_) => _release(),
    onPanCancel: _release,
    child: GlassGroup(
      merge: const GlassMerge.spacing(40),
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final drop in _drops)
            GlassSurface.live(
              frame: drop.frame,
              glass: Glass.clear(tint: drop.color),
              child: const SizedBox.expand(),
            ),
        ],
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 360, height: 200, child: PaintDrops()),
  backdrop: Backdrop.type,
  height: 400,
  zoom: 2,
  padding: EdgeInsets.zero,
);
