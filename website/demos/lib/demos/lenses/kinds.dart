import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LensKinds({super.key}) extends StatefulWidget {
  @override
  State<LensKinds> createState() => _LensKindsState();
}

class _LensKindsState() extends State<LensKinds> {
  final _lift = MotionValue<double>(0);

  // #docregion look
  late final _lifting = MotionSelection(() => GlassFrame(lift: _lift.value));
  late final _opening = MotionSelection(
    () => GlassFrame(lift: 1, opacity: _lift.value),
  );

  Widget _sample(String name, GlassLens lens, Size size) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 10,
    children: [
      CustomPaint(
        painter: const _Stripes(),
        child: SizedBox(
          width: 108,
          height: 90,
          child: Center(
            child: GlassSurface.live(
              role: GlassRole.lens,
              lens: lens,
              frame: lens.kind == GlassLensKind.loupe ? _opening : _lifting,
              child: SizedBox.fromSize(size: size),
            ),
          ),
        ),
      ),
      Text(name, style: const TextStyle(fontSize: 12)),
    ],
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 20,
    children: [
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 12,
        children: [
          _sample('selection', const GlassLens.selection(), const Size(96, 62)),
          _sample(
            'switchThumb',
            const GlassLens.switchThumb(),
            const Size(62, 42),
          ),
          _sample(
            'sliderThumb',
            const GlassLens.sliderThumb(),
            const Size(62, 42),
          ),
          _sample('loupe', const GlassLens.loupe(), const Size(96, 62)),
        ],
      ),
      SizedBox(
        width: 230,
        child: ListenableBuilder(
          listenable: _lift,
          builder: (context, _) => GlassSlider(
            value: _lift.target,
            semanticLabel: 'Lift',
            onChanged: (lift) => withoutAnimation(() => _lift.target = lift),
          ),
        ),
      ),
    ],
  );
}

class const _Stripes() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas
      ..clipRRect(RRect.fromRectAndRadius(box, const Radius.circular(18)))
      ..drawRect(box, Paint()..color = const Color(0xFFFFFFFF));
    for (var x = 5.0; x < size.width; x += 13) {
      final hue = 360 * x / size.width;
      canvas.drawRect(
        Rect.fromLTWH(x, 0, 6, size.height),
        Paint()..color = HSLColor.fromAHSL(1, hue, 0.75, 0.5).toColor(),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(0, size.height / 2 - 2, size.width, 4),
      Paint()..color = const Color(0xFF14201D),
    );
  }

  @override
  bool shouldRepaint(_Stripes oldDelegate) => false;
}
// #enddocregion

const demo = Demo(
  child: LensKinds(),
  height: 340,
  zoom: 1.45,
  narrowest: 525,
);
