import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/atlas_shaders.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';
import 'package:meta/meta.dart';

/// What a final shader variant reads its geometry and appearance from.
@internal
enum FinalShaderKind {
  /// The geometry atlas, one appearance.
  single('', AtlasLooks.none),

  /// The atlas and the tint beside it: appearances that differ only by tint.
  tint('_tint', AtlasLooks.tint),

  /// The atlas and every look beside it: any appearances.
  material('_material', AtlasLooks.all);

  const FinalShaderKind(this.suffix, this.looks);

  /// The file name part of the kind.
  final String suffix;

  /// What it reads beside the atlas.
  final AtlasLooks looks;
}

/// The color models a final shader variant shades.
@internal
enum FinalShaderModels {
  /// Every model, blended by weight.
  all(''),

  /// One recipe model, in the first color model slot.
  recipe('_recipe'),

  /// The direct model alone.
  direct('_direct');

  const FinalShaderModels(this.suffix);

  /// The file name part of the models.
  final String suffix;
}

/// One compiled specialization of the final glass shader.
///
/// Each kind draws with its general variant, which shades every color
/// model, and glass of one shape with its twin that works the shape out
/// itself: variants that shaded one color model family alone won under 1 %
/// of the GPU time a frame on a Pixel 6a. The tint kind keeps a variant for one
/// recipe and one for the direct model, which light glows in the shader:
/// with glow slots the general tint variant takes 61 work registers on a
/// Mali-G78, 64 on a Mali-G52, and spills 16 bytes, so it lights none.
///
/// Every variant blurs a copy it reads by depth from the levels beside it
/// (copy_levels.glsl), except the variants that draw a scroll edge beside the
/// glass, which take 64 work registers on a Mali-G78 with that read: they
/// draw glass that blurs nothing inside, as the bars a scroll edge leads.
/// Glass that fills of its own draws the band under itself too, in variants
/// of their own ([bandUnder]), so the band variant of glass that fills
/// nothing keeps its 32.
@immutable
final class FinalShaderVariant {
  const FinalShaderVariant._(
    this.kind,
    this.models, {
    this.band = false,
    this.bandUnder = false,
    this.shape = false,
  }) : assert(band || !bandUnder, 'The band under the glass is a band.');

  /// Where the variant reads its geometry and appearance from.
  final FinalShaderKind kind;

  /// The color models it shades.
  final FinalShaderModels models;

  /// Whether the variant also draws a scroll edge beside the glass.
  final bool band;

  /// Whether the variant draws the scroll edge under the glass as well: the
  /// glass refracts what the band draws, filled from its fill level as the
  /// band draws over it, as glass that fills of its own over a band does.
  final bool bandUnder;

  /// Whether the variant works the geometry of glass that is one shape out
  /// at each fragment, where the others read an atlas (ComputedGeometry).
  final bool shape;

  /// Whether the variant blurs the copy it reads by depth: every variant
  /// but those that draw a scroll edge.
  bool get blurs => !band;

  /// Whether the variant parts colors (uBackdropAberration). Its six reads
  /// take the 32-register variants to 46 registers and more on the
  /// Mali-G78, so only the variants that shade every color model do.
  bool get aberrates => models == FinalShaderModels.all;

  /// Whether the face in the middle of the glass has a fixed shape, which
  /// the variant takes in a few 16-bit operations: one recipe model and one
  /// appearance, and no band under the glass, which covers its middle too.
  bool get plainInterior =>
      models == FinalShaderModels.recipe &&
      kind == FinalShaderKind.single &&
      !bandUnder;

  /// How many lit shapes the variant lights by their touch glows (uGlows,
  /// glass_glow.glsl). A glass's glows past them are painted over it.
  ///
  /// Measured on a Mali-G78: with any glow, the tint variant of every color
  /// model spills and the band variant that reads an atlas leaves 32
  /// registers, so they light none. The atlas variant that draws the band
  /// under the glass lights none either: glass that may join a band takes
  /// the slots of both band variants, so a pressed bar button keeps the glow
  /// painted over it.
  int get glowSlots => switch (this) {
    FinalShaderVariant(
      kind: FinalShaderKind.tint,
      models: FinalShaderModels.all,
    ) ||
    FinalShaderVariant(band: true, shape: false) => 0,
    FinalShaderVariant(shape: true) => 1,
    _ => glowSlotCount,
  };

  /// What the variant's file defines for liquid_glass_final_render_core.glsl.
  Map<String, String> get defines {
    String flag(bool value) => value ? '1' : '0';
    return {
      'KIND': 'KIND_${kind.name.toUpperCase()}',
      'COLOR_MODELS': 'COLOR_MODELS_${models.name.toUpperCase()}',
      'COMPUTED_SHAPE': flag(shape),
      'BLUR': flag(blurs),
      'FROST_BAND': flag(band),
      'BAND_UNDER': flag(bandUnder),
      'ABERRATION': flag(aberrates),
      'PLAIN_INTERIOR': flag(plainInterior),
      'GLOW_SLOTS': '$glowSlots',
    };
  }

  /// The variant's file: its [defines] over the core.
  String get source => [
    '// Copyright 2025, Tim Lehmann for whynotmake.it',
    '//',
    '// Generated from FinalShaderVariant by',
    '// test/src/final_shader_variant_test.dart: do not edit.',
    '',
    '#version 460 core',
    '',
    for (final kind in FinalShaderKind.values)
      '#define KIND_${kind.name.toUpperCase()} ${kind.index}',
    for (final models in FinalShaderModels.values)
      '#define COLOR_MODELS_${models.name.toUpperCase()} ${models.index}',
    for (final MapEntry(:key, :value) in defines.entries) '#define $key $value',
    '#include "liquid_glass_final_render_core.glsl"',
    '',
  ].join('\n');

  /// The shader's file name without its extension.
  String get name =>
      'liquid_glass_final_render${shape ? '_shape' : ''}${kind.suffix}'
      '${models.suffix}${band ? '_band' : ''}${bandUnder ? '_under' : ''}';

  /// The asset key of the compiled shader.
  String get assetKey => ShaderCompiler.hook.keyOf(name);

  /// The asset keys of [all], in its order.
  static final List<String> assetKeys = [
    for (final variant in all) variant.assetKey,
  ];

  /// Every variant, in the order a layer holds their shaders: the ones
  /// that read an atlas, then their twins for one shape, which has one
  /// appearance.
  static final List<FinalShaderVariant> all = [
    for (final kind in FinalShaderKind.values) ..._of(kind, shape: false),
    ..._of(FinalShaderKind.single, shape: true),
  ];

  static List<FinalShaderVariant> _of(
    FinalShaderKind kind, {
    required bool shape,
  }) => [
    FinalShaderVariant._(kind, FinalShaderModels.all, shape: shape),
    if (kind == FinalShaderKind.tint) ...[
      FinalShaderVariant._(kind, FinalShaderModels.recipe),
      FinalShaderVariant._(kind, FinalShaderModels.direct),
    ],
    if (kind == FinalShaderKind.single) ...[
      FinalShaderVariant._(
        kind,
        FinalShaderModels.recipe,
        band: true,
        shape: shape,
      ),
      FinalShaderVariant._(
        kind,
        FinalShaderModels.recipe,
        band: true,
        bandUnder: true,
        shape: shape,
      ),
    ],
  ];

  /// The index in [all] of the cheapest variant that draws [kind] with
  /// [models] and parts colors when [aberrates], its general variant where
  /// none shades [models] alone; with [shape] the one that works one shape
  /// out itself, which is of [FinalShaderKind.single].
  static int indexOf(
    FinalShaderKind kind,
    FinalShaderModels models, {
    bool shape = false,
    bool aberrates = false,
  }) {
    assert(
      !shape || kind == FinalShaderKind.single,
      'One shape has one appearance.',
    );
    final index =
        _indices[_code(
          kind,
          models,
          band: false,
          shape: shape,
          aberrates: aberrates,
        )];
    assert(index >= 0, 'No final shader for $kind $models.');
    return index;
  }

  /// The index in [all] of the variant that draws [kind] with [models]
  /// beside the scroll edge's band leading its read, and under the glass
  /// where [under], as [indexOf] picks, or null where none does. It blurs
  /// nothing inside the glass.
  static int? bandIndexOf(
    FinalShaderKind kind,
    FinalShaderModels models, {
    bool shape = false,
    bool aberrates = false,
    bool under = false,
  }) {
    final index =
        _indices[_code(
          kind,
          models,
          band: true,
          under: under,
          shape: shape,
          aberrates: aberrates,
        )];
    return index < 0 ? null : index;
  }

  // Every answer of [indexOf], worked out once: glass asks for its variant
  // several times a frame.
  static final List<int> _indices = [
    for (final kind in FinalShaderKind.values)
      for (final models in FinalShaderModels.values)
        for (final under in const [false, true])
          for (final aberrates in const [false, true])
            for (final band in const [false, true])
              for (final shape in const [false, true])
                _find(
                  kind,
                  models,
                  band: band,
                  under: under,
                  shape: shape,
                  aberrates: aberrates,
                ),
  ];

  static int _code(
    FinalShaderKind kind,
    FinalShaderModels models, {
    required bool band,
    required bool shape,
    required bool aberrates,
    bool under = false,
  }) =>
      (kind.index * FinalShaderModels.values.length + models.index) * 16 +
      (under ? 8 : 0) +
      (aberrates ? 4 : 0) +
      (band ? 2 : 0) +
      (shape ? 1 : 0);

  static int _find(
    FinalShaderKind kind,
    FinalShaderModels models, {
    required bool band,
    required bool under,
    required bool shape,
    required bool aberrates,
  }) {
    bool draws(FinalShaderVariant variant, FinalShaderModels shaded) =>
        variant.kind == kind &&
        variant.models == shaded &&
        variant.band == band &&
        variant.bandUnder == under &&
        variant.shape == shape &&
        (variant.aberrates || !aberrates);
    final index = all.indexWhere((variant) => draws(variant, models));
    if (index >= 0) return index;
    return all.indexWhere(
      (variant) => draws(variant, FinalShaderModels.all),
    );
  }
}
