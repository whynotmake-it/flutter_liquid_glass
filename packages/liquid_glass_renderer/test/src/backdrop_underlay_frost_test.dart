@Tags(['composer'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_plan_site.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

void main() {
  testWidgets(
    'frosted glass over its blurred copy draws what reading the '
    'backdrop draws',
    (tester) async {
      debugGlassPolicy = const PlanPolicy(shaderBlurs: false, maxCopyShare: 1);
      expect(await _underlayParity(tester, frost: 8), lessThanOrEqualTo(2));
    },
    skip: skipProperGlassTests,
    tags: 'macos_pixels',
  );

  testWidgets(
    'frosted glass over a blurred copy at half size draws near '
    'what reading the backdrop draws',
    (tester) async {
      debugGlassPolicy = const PlanPolicy(shaderBlurs: false);
      final difference = await _underlayParity(tester, frost: 8);
      final copy = glassLayerOf(tester).debugImageCopy!.image;
      expect((copy.width, copy.height), (130, 100));
      expect(difference, lessThanOrEqualTo(4));
    },
    skip: skipProperGlassTests,
    tags: 'macos_pixels',
  );

  // NEAR: glass blurs a copy from levels, not by Impeller's blur. Over the
  // scene's white bars, the hardest edges a blur meets, it lies 0.2 to 0.7
  // channel levels from what reading the backdrop draws on average, 4 to 11
  // at the 99th percentile and up to 24 at the bars' corners. The levels
  // average the copy on cells of the screen, so a coarse copy blurs alike.
  //
  // The copy of glass frosted by 3 fills the screen at its pixels, and the
  // screen's bottom would cut off the rows of its levels (ReadLayout.bound):
  // it blurs in place, as Impeller blurs the backdrop. Laid out past the
  // screen, the levels read the copy's last row, 16 levels off.
  for (final (frost, share, levels, near) in [
    (3.0, 1, false, 2),
    (8.0, 2, true, 15),
    (12.0, 4, true, 26),
    (20.0, 4, true, 13),
  ]) {
    testWidgets(
      'glass frosted by $frost over an unblurred copy draws near '
      'what reading the backdrop draws',
      (tester) async {
        copyIntoImages();
        final difference = await _underlayParity(tester, frost: frost);
        final held = glassLayerOf(tester).debugImageCopy!;
        expect(held.place.share, share);
        expect(held.place.levels, levels ? isNotNull : isNull);
        expect(difference, lessThanOrEqualTo(near));
      },
      skip: skipProperGlassTests,
      tags: 'macos_pixels',
    );
  }

  testWidgets(
    'scaled glass frosted over an unblurred copy draws near what '
    'reading the backdrop draws',
    (tester) async {
      expect(
        await _underlayParity(tester, frost: 8, scale: 1.2),
        lessThanOrEqualTo(32),
      );
    },
    skip: skipProperGlassTests,
    tags: 'macos_pixels',
  );

  testWidgets(
    'scaled frosted glass over its blurred copy draws what reading the '
    'backdrop draws',
    (tester) async {
      debugGlassPolicy = const PlanPolicy(shaderBlurs: false, maxCopyShare: 1);
      expect(
        await _underlayParity(tester, frost: 8, scale: 1.2),
        // NEAR: Impeller blurs a scaled canvas with other taps, 7 levels
        // apart on the face, 21 where the rim highlight brightens a corner.
        lessThanOrEqualTo(21),
      );
    },
    skip: skipProperGlassTests,
  );
}

const _key = ValueKey('screen');

/// A page under one glass of [frost], scaled by [scale] about its center.
Widget _underlayScene({required double frost, double scale = 1}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: _key,
        child: Stack(
          children: [
            Positioned.fill(child: underlayPage()),
            Positioned.fromRect(
              rect: const Rect.fromLTWH(30, 40, 200, 110),
              child: Transform.scale(
                scale: scale,
                child: RawGlassLayer(
                  settings: const GlassOptics.ios27Regular().copyWith(
                    blur: frost,
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(10),
                    child: RawGlass(
                      shape: LiquidRoundedSuperellipse(radius: 28),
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

/// Renders the scene reading its backdrop, then over a copy, and returns
/// the largest channel difference.
Future<int> _underlayParity(
  WidgetTester tester, {
  required double frost,
  double scale = 1,
}) async {
  useView(tester, const Size(260, 200));
  // flutter_tester renders only a process's first backdrop filter reliably,
  // so the reference reads the backdrop first.
  debugLiquidGlassReadsCopies = false;
  await tester.pumpWidget(_underlayScene(frost: frost, scale: scale));
  final reading = await boundaryPixels(tester, find.byKey(_key));
  debugLiquidGlassReadsCopies = true;
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(_underlayScene(frost: frost, scale: scale));
  expect(glassLayerOf(tester).debugDrewOverCopy, isTrue);
  return largestDifference(
    reading,
    await boundaryPixels(tester, find.byKey(_key)),
  );
}
