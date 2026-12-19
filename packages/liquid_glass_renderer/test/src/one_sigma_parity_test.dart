@Tags(['macos_pixels', 'composer'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';

import 'one_sigma_glass.dart';
import 'shared.dart';

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);

  // flutter_tester draws only a process's first backdrop filter reliably,
  // so this test comes first and draws one glass.
  testWidgets('one-sigma glass over its copy draws what reading the backdrop '
      'draws: a light control at slider 0 over strokes', (tester) async {
    addTearDown(tester.view.reset);
    const strokes = [OneSigmaBackdrop.strokes];
    debugLiquidGlassReadsCopies = false;
    final reading = await drawOneSigma(
      tester,
      OneSigmaLook.regularLight,
      44,
      0,
      3,
      backdrops: strokes,
    );
    debugLiquidGlassReadsCopies = true;
    debugGlassPolicy = oneSigmaPolicy;
    final copy = await drawOneSigma(
      tester,
      OneSigmaLook.regularLight,
      44,
      0,
      3,
      backdrops: strokes,
    );
    final difference = oneSigmaDifference(
      reading,
      copy,
      44,
      OneSigmaBackdrop.strokes,
    );
    expect(difference.faceMean, lessThanOrEqualTo(1));
  }, skip: skipProperGlassTests);

  testWidgets('clear glass at slider 0 draws alike on both paths: neither '
      'blurs', (tester) async {
    addTearDown(tester.view.reset);
    final cell = await oneSigmaCell(tester, OneSigmaLook.clear, 63, 0, 3);
    for (final difference in cell.values) {
      expect(difference.faceMean, lessThanOrEqualTo(1));
    }
  }, skip: skipProperGlassTests);
}
