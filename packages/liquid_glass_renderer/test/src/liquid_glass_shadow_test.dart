import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

// The radius iOS gives the shadow, back from the blur radius Flutter takes.
double _radius(BoxShadow shadow) => shadow.blurSigma * math.sqrt2;

Widget _glass(Size size) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: RawGlassLayer(
      settings: const GlassOptics.ios27Regular(),
      backdrop: const LiquidGlassBackdrop.solid(Color(0xFF808080)),
      child: SizedBox.fromSize(
        size: size,
        child: const RawGlass(
          shape: LiquidRoundedSuperellipse(radius: 20),
          shadows: [
            ShapeShadow(blurRadius: 2),
            ShapeShadow.look(Ios27RegularLook(brightness: Brightness.light)),
          ],
          child: SizedBox.expand(),
        ),
      ),
    ),
  ),
);

void main() {
  test('small glass casts the faint contact shadow', () {
    for (final side in [20.0, 44.0, 64.0]) {
      final shadow = const ShapeShadow.look(
        Ios27RegularLook(
          brightness: Brightness.light,
        ),
      ).castAt(Size(200, side));
      expect(shadow.color.a, closeTo(0.012, 1e-6));
      expect(_radius(shadow), closeTo(4, 1e-6));
      expect(shadow.offset, const Offset(0, 8));
    }
  });

  test('the shadow grows with the shorter side up to 160 points', () {
    const light = ShapeShadow.look(
      Ios27RegularLook(brightness: Brightness.light),
    );
    const dark = ShapeShadow.look(
      Ios27RegularLook(brightness: Brightness.dark),
    );
    // Glass 150 points high: opacity 0.3625 in light mode and 0.5417 in dark
    // mode over black at 30 %, radius 21.9167.
    expect(light.castAt(const Size(240, 150)).color.a, closeTo(0.10875, 1e-5));
    expect(dark.castAt(const Size(240, 150)).color.a, closeTo(0.1625, 1e-4));
    expect(_radius(light.castAt(const Size(240, 150))), closeTo(21.9167, 1e-4));
    // 94 points high: 0.1525 and 0.2150, radius 10.25.
    expect(light.castAt(const Size(150, 94)).color.a, closeTo(0.04575, 1e-6));
    expect(dark.castAt(const Size(150, 94)).color.a, closeTo(0.0645, 1e-6));
    expect(_radius(dark.castAt(const Size(150, 94))), closeTo(10.25, 1e-6));
    for (final side in [160.0, 362.0]) {
      expect(light.castAt(Size(520, side)).color.a, closeTo(0.12, 1e-6));
      expect(dark.castAt(Size(520, side)).color.a, closeTo(0.18, 1e-6));
      expect(_radius(light.castAt(Size(520, side))), closeTo(24, 1e-6));
    }
  });

  test('a shadow of numbers is cast as given at every size', () {
    const shadow = ShapeShadow(
      color: Color(0x40000000),
      offset: Offset(0, 3),
      blurRadius: 2,
      spreadRadius: 1,
    );
    for (final size in const [Size(10, 10), Size(400, 400)]) {
      expect(
        shadow.castAt(size),
        const BoxShadow(
          color: Color(0x40000000),
          offset: Offset(0, 3),
          blurRadius: 2,
          spreadRadius: 1,
        ),
      );
    }
  });

  test('shadows compare by what they cast', () {
    expect(
      const ShapeShadow(blurRadius: 2),
      const ShapeShadow(blurRadius: 2),
    );
    expect(
      const ShapeShadow(blurRadius: 2),
      isNot(const ShapeShadow(blurRadius: 3)),
    );
    expect(
      const ShapeShadow.look(Ios27RegularLook(brightness: Brightness.dark)),
      isNot(
        const ShapeShadow.look(Ios27RegularLook(brightness: Brightness.light)),
      ),
    );
    expect(
      const ShapeShadow.look(Ios27RegularLook(brightness: Brightness.dark)),
      isNot(const ShapeShadow()),
    );
  });

  testWidgets('a shape casts the shadow of its own size', (tester) async {
    await tester.pumpWidget(_glass(const Size(120, 44)));
    var cast = tester
        .renderObject<RenderLiquidGlass>(find.byType(RawGlass))
        .castShadowsOn(const []);
    expect(cast.first, const BoxShadow(blurRadius: 2));
    expect(cast.last.color.a, closeTo(0.012, 1e-6));
    expect(_radius(cast.last), closeTo(4, 1e-6));

    await tester.pumpWidget(_glass(const Size(300, 200)));
    cast = tester
        .renderObject<RenderLiquidGlass>(find.byType(RawGlass))
        .castShadowsOn(const []);
    expect(cast.last.color.a, closeTo(0.12, 1e-6));
    expect(_radius(cast.last), closeTo(24, 1e-6));
  });
}
