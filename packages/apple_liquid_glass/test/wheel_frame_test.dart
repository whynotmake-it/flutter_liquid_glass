import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _fade = GlassWheelFade([
  GlassWheelFadeStop(10, 1),
  GlassWheelFadeStop(30, 0.5),
  GlassWheelFadeStop(50, 0),
]);

Widget _frame({
  Color child = const Color(0xFF0000FF),
  double height = 100,
  GlassWheelFade fade = _fade,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: SizedBox(
      width: 200,
      height: height,
      child: GlassWheelFrame(
        bandColor: const Color(0xFF00FF00),
        bandHeight: 34,
        bandInset: 9,
        fade: fade,
        child: ColoredBox(color: child),
      ),
    ),
  ),
);

/// Paints a continuous capsule over [rect] in [color]: a rounded superellipse
/// whose corners reach at least half its height.
PaintPattern _capsule(Rect rect, [Color? color]) =>
    paints..something((method, arguments) {
      if (method != #drawRSuperellipse) return false;
      final shape = arguments[0] as RSuperellipse;
      final paint = arguments[1] as Paint;
      return shape.outerRect == rect &&
          shape.tlRadiusX >= rect.height / 2 &&
          (color == null || paint.color == color);
    });

ShaderMaskLayer _mask(WidgetTester tester) =>
    tester.layers.whereType<ShaderMaskLayer>().single;

void main() {
  test('a fade is opaque within its first stop, linear between stops, and '
      'the last alpha past the last, above and below alike', () {
    expect(_fade.at(0), 1);
    expect(_fade.at(-10), 1);
    expect(_fade.at(20), moreOrLessEquals(0.75));
    expect(_fade.at(-40), moreOrLessEquals(0.25));
    expect(_fade.at(80), 0);
    expect(
      _fade,
      const GlassWheelFade([
        GlassWheelFadeStop(10, 1),
        GlassWheelFadeStop(30, 0.5),
        GlassWheelFadeStop(50, 0),
      ]),
    );
  });

  testWidgets('a frame paints its band as a continuous capsule centered on '
      'its height and inset at both sides, then masks its child once', (
    tester,
  ) async {
    await tester.pumpWidget(_frame());
    expect(
      find.byType(GlassWheelFrame),
      _capsule(const Rect.fromLTWH(9, 33, 182, 34), const Color(0xFF00FF00)),
    );
    final mask = _mask(tester);
    expect(mask.blendMode, BlendMode.dstIn);
    expect(mask.maskRect?.size, const Size(200, 100));
  });

  testWidgets('a frame makes its mask again only when its size or its fade '
      'changes', (tester) async {
    await tester.pumpWidget(_frame());
    final first = _mask(tester).shader;
    await tester.pumpWidget(_frame(child: const Color(0xFFFF0000)));
    expect(_mask(tester).shader, same(first));
    await tester.pumpWidget(_frame(height: 120));
    final taller = _mask(tester).shader;
    expect(taller, isNot(same(first)));
    await tester.pumpWidget(
      _frame(
        height: 120,
        fade: const GlassWheelFade([
          GlassWheelFadeStop(5, 1),
          GlassWheelFadeStop(60, 0),
        ]),
      ),
    );
    expect(_mask(tester).shader, isNot(same(taller)));
  });
}
