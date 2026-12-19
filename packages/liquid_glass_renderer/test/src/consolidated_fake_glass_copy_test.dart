@Tags(['composer'])
library;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/rendering/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/opacity_pass_seed.dart';
import 'package:liquid_glass_renderer/src/widgets/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

const _key = ValueKey('screen');

Widget _scene({
  double shift = 0,
  double opacity = 1,
  double scale = 1,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: RepaintBoundary(
    key: _key,
    child: Stack(
      children: [
        Positioned.fill(
          child: underlayPage(shift: shift),
        ),
        Positioned.fromRect(
          rect: const Rect.fromLTWH(40, 70, 180, 60),
          child: Transform.scale(
            scale: scale,
            child: Opacity(
              opacity: opacity,
              child: RawGlassLayer(
                fake: true,
                settings: const GlassOptics.ios27Regular().copyWith(
                  blur: 6,
                ),
                child: const RawGlass(
                  shape: LiquidRoundedSuperellipse(radius: 30),
                  child: SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);

RenderConsolidatedFakeGlassLayer _glass(WidgetTester tester) =>
    tester.renderObject<RenderConsolidatedFakeGlassLayer>(
      find.byType(ConsolidatedFakeGlassLayer),
    );

void main() {
  testWidgets(
    'grouped fake glass over a copy draws what reading the '
    'backdrop draws',
    (tester) async {
      useView(tester, const Size(260, 200));
      await tester.runAsync(precacheLiquidGlass);

      // flutter_tester renders only a process's first backdrop filter
      // reliably, so the reference reads the backdrop first.
      debugLiquidGlassReadsCopies = false;
      await tester.pumpWidget(_scene());
      await tester.pump();
      final reading = await boundaryPixels(tester, find.byKey(_key));
      expect(_glass(tester).debugDrewOverCopy, isFalse);

      debugLiquidGlassReadsCopies = true;
      debugGlassPolicy = const PlanPolicy(shaderBlurs: false);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_scene(shift: 0.3));
      await tester.pumpWidget(_scene());
      expect(_glass(tester).debugDrewOverCopy, isTrue);
      expect(
        tester.layers.whereType<BackdropFilterLayer>().where(
          (layer) => layer is! OpacitySeedLayer,
        ),
        isEmpty,
      );
      final copied = await boundaryPixels(tester, find.byKey(_key));
      // NEAR: a blur Impeller downsamples takes other taps over a copy than
      // over the whole backdrop; at 2 px of frost the two do not differ.
      expect(largestDifference(reading, copied), lessThanOrEqualTo(20));
    },
    skip: skipProperGlassTests,
    tags: 'macos_pixels',
  );

  testWidgets('fading grouped fake glass draws over a copy', (tester) async {
    debugLiquidGlassReadsCopies = true;
    await tester.pumpWidget(_scene(shift: 0.3, opacity: 0.5));
    await tester.pumpWidget(_scene(opacity: 0.5));
    expect(_glass(tester).debugDrewOverCopy, isTrue);
    expect(
      tester.layers.whereType<OpacitySeedLayer>().where(
        (layer) => layer.seeded,
      ),
      isEmpty,
    );
  });

  // A sheet at its middle detent stands a few percent smaller than its
  // layout, its glass with it.
  for (final scale in [0.964, 1.02]) {
    testWidgets('fake glass scaled by $scale draws over a copy', (
      tester,
    ) async {
      debugLiquidGlassReadsCopies = true;
      await tester.runAsync(precacheLiquidGlass);
      await tester.pumpWidget(_scene(shift: 0.3, scale: scale));
      await tester.pumpWidget(_scene(scale: scale));
      expect(_glass(tester).debugDrewOverCopy, isTrue);
    }, skip: skipProperGlassTests);
  }

  for (final scale in [1.0, 0.964, 1.02]) {
    testWidgets(
      'frosted fake glass scaled by $scale over a quarter-size copy stays near '
      'what reading the backdrop draws',
      (tester) async {
        const dpr = 2.625;
        useView(tester, const Size(260 * dpr, 200 * dpr), pixelRatio: dpr);
        await tester.runAsync(precacheLiquidGlass);

        debugLiquidGlassReadsCopies = false;
        await tester.pumpWidget(_scene(scale: scale));
        await tester.pump();
        final reading = await boundaryPixels(
          tester,
          find.byKey(_key),
          pixelRatio: dpr,
        );

        debugLiquidGlassReadsCopies = true;
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_scene(shift: 0.3, scale: scale));
        await tester.pumpWidget(_scene(scale: scale));
        expect(_glass(tester).debugDrewOverCopy, isTrue);
        final copied = await boundaryPixels(
          tester,
          find.byKey(_key),
          pixelRatio: dpr,
        );
        expect(
          largestDifference(reading, copied),
          lessThanOrEqualTo(scale < 1 ? 30 : 28),
          reason:
              'NEAR: the shader frost (PlanPolicy.shaderFrost) of regular '
              "glass, inside it over the test font's white blocks, the "
              'hardest edges a frost meets; scaled down it is narrower, and '
              'meets them a level or two harder.',
        );
      },
      skip: skipProperGlassTests,
      tags: 'macos_pixels',
    );
  }
}
