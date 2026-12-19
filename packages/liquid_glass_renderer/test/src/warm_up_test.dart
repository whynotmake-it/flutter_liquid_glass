import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/final_shader_variant.dart';
import 'package:liquid_glass_renderer/src/rendering/full_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';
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
          if (!_copyPrograms.contains(program)) program,
      ]),
    );
    // Every final shader alone and over each frost sigma, the band's frost,
    // the fake glass filters twice each; two shadows per glass shape.
    final finals = FinalShaderVariant.all.length;
    expect(debugWarmUpDraws?.filters, greaterThan(finals * 5));
    expect(debugWarmUpDraws?.copies, 0);
    expect(debugWarmUpDraws?.shadows, 6);

    debugWarmUpDraws = null;
    await tester.runAsync(() => precacheLiquidGlass(warmUp: true));
    expect(debugWarmUpDraws, isNull, reason: 'the pipelines exist');
  }, skip: skipProperGlassTests);
}

// Drawn only where the installed planning draws copies
// (`GlassPlanning.warmUp`).
final _copyPrograms = {
  for (final program in [
    ShaderProgram.backdropFrost,
    ShaderProgram.backdropFrostSquare,
    ShaderProgram.backdropFrostAxis,
    ShaderProgram.copyLevels,
    ShaderProgram.copyLevelsCover,
    ShaderProgram.copyLevelsRows,
    ShaderProgram.copyLevelsFillRows,
    ShaderProgram.copyLevelsFillRowsCover,
    ShaderProgram.backdropBand,
  ])
    program.key,
};
