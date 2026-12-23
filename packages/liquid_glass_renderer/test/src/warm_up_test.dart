import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/composer_install.dart';
import 'package:liquid_glass_renderer/src/composer/copy_warm_up.dart';
import 'package:liquid_glass_renderer/src/rendering/final_shader_variant.dart';
import 'package:liquid_glass_renderer/src/rendering/full_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/warm_up.dart';

import 'shared.dart';

void main() {
  testWidgets('precache draws every glass pipeline once', (tester) async {
    debugWarmUpDraws = null;
    await tester.runAsync(precacheLiquidGlass);
    expect(debugWarmUpDraws, isNull, reason: 'warm-up is opt-in');
    await tester.runAsync(() => precacheLiquidGlass(warmUp: true));
    expect(
      debugWarmUpDraws?.programs,
      unorderedEquals([
        for (final program in FullGlass.programs)
          if (debugGlassComposerInstalled || !_copyPrograms.contains(program))
            program,
      ]),
    );
    // Every final shader alone and over each frost sigma, the band's frost,
    // the fake glass filters twice each; every final shader over a plain
    // copy, and three over copies drawn through each of their passes and
    // each program of their levels; two shadows per glass shape.
    final finals = FinalShaderVariant.all.length;
    expect(debugWarmUpDraws?.filters, greaterThan(finals * 5));
    expect(
      debugWarmUpDraws?.copies,
      debugGlassComposerInstalled ? finals + 3 : 0,
    );
    expect(debugWarmUpDraws?.shadows, 6);

    debugWarmUpDraws = null;
    await tester.runAsync(() => precacheLiquidGlass(warmUp: true));
    expect(debugWarmUpDraws, isNull, reason: 'the pipelines exist');
  }, skip: skipProperGlassTests);

  testWidgets(
    'a composer installed after the warm-up warms its copies too',
    (tester) async {
      addTearDown(installLiquidGlassComposer);
      debugUninstallGlassComposer();
      await tester.runAsync(() => precacheLiquidGlass(warmUp: true));
      debugWarmUpDraws = null;
      await tester.runAsync(() {
        installLiquidGlassComposer();
        return precacheLiquidGlass(warmUp: true);
      });
      expect(
        debugWarmUpDraws?.copies,
        FinalShaderVariant.all.length + 3,
        reason: 'the warm-up runs again with what the composer adds',
      );
    },
    skip: skipProperGlassTests,
    tags: 'composer',
  );
}

final _copyPrograms = {for (final program in copyPrograms) program.key};
