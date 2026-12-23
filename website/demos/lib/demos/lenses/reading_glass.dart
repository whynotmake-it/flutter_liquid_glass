import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ReadingGlass({super.key}) extends StatefulWidget {
  @override
  State<ReadingGlass> createState() => _ReadingGlassState();
}

class _ReadingGlassState() extends State<ReadingGlass> {
  // #docregion look
  static const _zoom = 1.7;
  final _center = MotionValue(const Offset(230, 150));

  late final _frame = MotionSelection(
    () => GlassFrame(
      shape: const LiquidOval(),
      rect: Rect.fromCircle(center: _center.value, radius: 92),
      lift: 1,
    ),
  );

  late final _lens = MotionSelection(() {
    final center = _center.value;
    return Matrix4.translationValues(center.dx, center.dy, 0)
      ..scaleByDouble(_zoom, _zoom, 1, 1)
      ..translateByDouble(-center.dx, -center.dy, 0, 1);
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    dragStartBehavior: DragStartBehavior.down,
    onPanUpdate: (drag) => withSpring(
      Spring.interactive,
      () => _center.target += drag.delta,
      tracking: true,
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        GlassMagnifier(frame: _frame, lens: _lens),
        GlassSurface.live(
          role: GlassRole.lens,
          lens: const GlassLens.loupe(),
          glass: const Glass.clear(),
          frame: _frame,
          child: const SizedBox.expand(),
        ),
      ],
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: ReadingGlass(),
  backdrop: Backdrop.type,
  height: 400,
  padding: EdgeInsets.zero,
);
