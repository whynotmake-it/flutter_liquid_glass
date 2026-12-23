import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/final_shader_variant.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

const _key = ValueKey('variant');
const _view = Size(300, 200);
const _gray = Color(0xFF7A8290);

Widget _scene(List<GlassAppearance?> appearances) => Directionality(
  textDirection: TextDirection.ltr,
  child: RepaintBoundary(
    key: _key,
    child: SizedBox.fromSize(
      size: _view,
      child: ColoredBox(
        color: _gray,
        child: RawGlassLayer(
          settings: const GlassOptics.ios27Regular(),
          // A paint over a solid color, not a backdrop filter: flutter_tester
          // renders only a process's first backdrop filter reliably.
          backdrop: const LiquidGlassBackdrop.solid(_gray),
          child: Stack(
            children: [
              for (final (i, appearance) in appearances.indexed)
                Positioned(
                  left: 20.0 + i * 140,
                  top: 50,
                  width: 120,
                  height: 90,
                  child: RawGlass(
                    shape: const LiquidRoundedSuperellipse(radius: 30),
                    appearance: appearance,
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  ),
);

void main() {
  test('the tint kind has a variant per model family, the others their '
      'general one and the band variants', () {
    final names = {for (final v in FinalShaderVariant.all) v.name};
    expect(names, hasLength(FinalShaderVariant.all.length));
    expect(FinalShaderVariant.all, hasLength(10));
    for (final v in FinalShaderVariant.all) {
      if (v.kind != FinalShaderKind.tint && !v.band) {
        expect(v.models, FinalShaderModels.all, reason: v.name);
      }
    }
    final material =
        FinalShaderVariant.all[FinalShaderVariant.indexOf(
          FinalShaderKind.material,
          FinalShaderModels.direct,
        )];
    expect(material.models, FinalShaderModels.all);
  });

  test('every variant blurs its copy but those that draw a band', () {
    for (final variant in FinalShaderVariant.all) {
      expect(variant.blurs, !variant.band, reason: variant.name);
    }
    expect(
      [
        for (final v in FinalShaderVariant.all)
          if (v.band && !v.shape) v.bandUnder,
      ],
      [false, true],
      reason: 'a band beside glass, and a band under glass that fills',
    );
  });

  test('every variant of one appearance has one for one shape', () {
    final atlas = FinalShaderVariant.all.where(
      (v) => v.kind == FinalShaderKind.single && !v.shape,
    );
    final shape = FinalShaderVariant.all.where((v) => v.shape);
    expect(
      {for (final v in shape) (v.kind, v.models, v.band, v.bandUnder)},
      {for (final v in atlas) (v.kind, v.models, v.band, v.bandUnder)},
    );
    for (final v in atlas) {
      final index = v.band
          ? FinalShaderVariant.bandIndexOf(
              v.kind,
              v.models,
              shape: true,
              under: v.bandUnder,
            )!
          : FinalShaderVariant.indexOf(v.kind, v.models, shape: true);
      final twin = FinalShaderVariant.all[index];
      expect(
        (twin.shape, twin.models, twin.band, twin.bandUnder),
        (true, v.models, v.band, v.bandUnder),
      );
    }
  });

  test(
    'a variant that reads an atlas lights all of a shared read or none',
    () {
      // The plan lets a read several glass share light glowSlotCount glows.
      for (final variant in FinalShaderVariant.all) {
        if (variant.shape) {
          expect(variant.glowSlots, 1, reason: variant.name);
        } else {
          expect(
            variant.glowSlots,
            anyOf(0, glowSlotCount),
            reason: variant.name,
          );
        }
      }
    },
  );

  test('a band is drawn wherever a variant draws one', () {
    for (final kind in FinalShaderKind.values) {
      for (final models in FinalShaderModels.values) {
        for (final shape in [false, if (kind == FinalShaderKind.single) true]) {
          final drawn = FinalShaderVariant.all.any(
            (v) =>
                v.band &&
                v.kind == kind &&
                v.models == models &&
                v.shape == shape,
          );
          final index = FinalShaderVariant.bandIndexOf(
            kind,
            models,
            shape: shape,
          );
          expect(index != null, drawn, reason: '$kind $models');
          if (index != null) {
            expect(FinalShaderVariant.all[index].band, isTrue);
          }
        }
      }
    }
  });

  test('each variant file is its source, which defines the codes it '
      'names', () {
    for (final v in FinalShaderVariant.all) {
      expectGeneratedFile('$shaderSources${v.name}.frag', v.source);
      for (final value in v.defines.values) {
        if (int.tryParse(value) == null) {
          expect(v.source, contains('#define $value '), reason: v.name);
        }
      }
    }
  });

  final direct =
      const GlassAppearance(
        colorModel: Ios27RegularLook(
          brightness: Brightness.light,
        ),
      ).copyWith(
        colorModel: const GlassColorModel.direct(
          brightness: Brightness.light,
        ),
      );
  for (final (name, appearances, oneRecipe) in [
    ('one iOS 27 model', [null, null], true),
    ('the direct model', [direct, direct], false),
    ('mixed models', [null, direct], false),
  ]) {
    testWidgets('a layer of $name draws with the general variant of its kind, '
        'and beside a band only with one recipe', (tester) async {
      useView(tester, _view);
      await tester.pumpWidget(_scene(appearances));
      await tester.pump();
      final layer = glassLayerOf(tester);
      final kind = appearances.toSet().length > 1
          ? FinalShaderKind.material
          : FinalShaderKind.single;
      expect(
        identical(
          layer.debugBackdropShader,
          layer.finalShaders[FinalShaderVariant.indexOf(
            kind,
            FinalShaderModels.all,
          )],
        ),
        isTrue,
      );
      expect(layer.bandVariant != null, oneRecipe);
    }, skip: skipProperGlassTests);
  }
}
