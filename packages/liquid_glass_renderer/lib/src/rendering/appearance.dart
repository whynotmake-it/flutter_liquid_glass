import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe.dart';
import 'package:liquid_glass_renderer/src/painting/ios27_measures.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/final_shader_variant.dart';
import 'package:liquid_glass_renderer/src/rendering/geometry_tiling.dart';

/// An appearance as glass of one size wears it ([WearAppearance.wear]): its
/// color model resolved for that size and its tint, its visibility the
/// drawn one ([drawnVisibility]).
@internal
@immutable
final class WornAppearance {
  /// The worn appearance of these values.
  const WornAppearance({
    required this.tint,
    required this.visibility,
    required this.colorModel,
  });

  /// The tint ([GlassAppearance.tint]).
  final Color tint;

  /// The drawn visibility, within zero to one.
  final double visibility;

  /// The color model at the size and under the tint.
  final WornColorModel colorModel;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WornAppearance &&
          other.tint == tint &&
          other.visibility == visibility &&
          other.colorModel == colorModel;

  @override
  int get hashCode => Object.hash(tint, visibility, colorModel);

  /// Untinted glass of the direct model that lights no rim, at full
  /// visibility.
  static const unlit = WornAppearance(
    tint: Color(0x00000000),
    visibility: 1,
    colorModel: WornColorModel.direct(brightness: Brightness.light),
  );

  @override
  String toString() => 'WornAppearance($tint, $visibility, $colorModel)';
}

/// Wears an appearance at a size: the one way glass asks what its size
/// makes of its look.
@internal
extension WearAppearance on GlassAppearance {
  /// This appearance as glass of [size] wears it.
  WornAppearance wear(Size size) => WornAppearance(
    tint: tint,
    visibility: drawnVisibility(visibility),
    colorModel: colorModel.wornAt(size.shortestSide, tint: tint),
  );

  /// This appearance where no shape wears it: its color model a panel's,
  /// whatever its tint.
  WornAppearance get wornByNone => WornAppearance(
    tint: tint,
    visibility: drawnVisibility(visibility),
    colorModel: colorModel.wornAt(double.infinity),
  );
}

/// The appearance glass shows: its [own], else its layer's [layerDefault],
/// in its [tint] where it has one, faded by the [visibility] around it.
@internal
GlassAppearance shownAppearance(
  GlassAppearance? own, {
  required GlassAppearance layerDefault,
  required double visibility,
  Color? tint,
}) {
  final worn = own ?? layerDefault;
  return fadedAppearance(
    tint == null ? worn : worn.copyWith(tint: tint),
    visibility,
  );
}

/// [appearance] faded by the [visibility] around it.
@internal
GlassAppearance fadedAppearance(
  GlassAppearance appearance,
  double visibility,
) => appearance.copyWith(visibility: appearance.visibility * visibility);

/// The appearances of a layer's shapes, by how they differ: not at all, by
/// tint alone, or otherwise; one kind of the final shader's look each.
@internal
@immutable
sealed class ShapeAppearances {
  const ShapeAppearances(this.all);

  /// How [appearances] differ; [fallback] stands for none.
  factory ShapeAppearances.of(
    List<WornAppearance> appearances,
    WornAppearance fallback,
  ) {
    final all = List<WornAppearance>.unmodifiable(appearances);
    final first = all.isEmpty ? fallback : all.first;
    if (all.every((appearance) => appearance == first)) {
      return OneAppearance(first, all);
    }
    final tinted = all.every(
      (appearance) =>
          appearance.visibility == first.visibility &&
          appearance.colorModel == first.colorModel,
    );
    return tinted ? TintedAppearances(all) : MixedAppearances(all, fallback);
  }

  /// The shapes' appearances, in paint order.
  final List<WornAppearance> all;

  /// The kind of look the final shader draws them with.
  FinalShaderKind get kind;

  /// The appearances the glass shades: the one, or each shape's.
  List<WornAppearance> get shaded => all;

  /// The appearance the glass's face is made from: the one, the first of
  /// appearances that differ by tint alone, or the layer's own where they
  /// differ otherwise.
  WornAppearance get face;

  @override
  bool operator ==(Object other) =>
      other is ShapeAppearances &&
      other.runtimeType == runtimeType &&
      other.face == face &&
      listEquals(other.all, all);

  @override
  int get hashCode => Object.hash(runtimeType, face, Object.hashAll(all));
}

/// Appearances that are all one.
@internal
final class OneAppearance extends ShapeAppearances {
  /// The appearances [all], each [face], or none.
  const OneAppearance(this.face, super.all);

  @override
  final WornAppearance face;

  @override
  FinalShaderKind get kind => FinalShaderKind.single;

  @override
  List<WornAppearance> get shaded => [face];
}

/// Appearances that differ by tint alone.
@internal
final class TintedAppearances extends ShapeAppearances {
  /// The appearances [all].
  const TintedAppearances(super.all);

  @override
  WornAppearance get face => all.first;

  @override
  FinalShaderKind get kind => FinalShaderKind.tint;
}

/// Appearances that differ by more than their tint.
@internal
final class MixedAppearances extends ShapeAppearances {
  /// The appearances [all], beside the layer's own [face].
  const MixedAppearances(super.all, this.face);

  @override
  final WornAppearance face;

  @override
  FinalShaderKind get kind => FinalShaderKind.material;
}

/// The iOS 27 recipes of [appearances], then of [fallback] where a slot is
/// left, in shader slot order.
///
/// Where the appearances wear more than the slots
/// ([overflowsColorModelSlots]), each kind of glass (a look but for its
/// size) takes a slot first, in their order, and sizes fill the slots left:
/// the looks without a slot draw with the slot nearest them
/// (colorModelCode).
@internal
List<RecipeLook> colorModelSlots(
  List<WornAppearance> appearances,
  WornAppearance fallback,
) {
  final recipes = _distinctRecipes(appearances);
  final slots = recipes.length <= colorModelSlotCount
      ? recipes
      : <RecipeLook>[];
  if (recipes.length > colorModelSlotCount) {
    for (final look in recipes) {
      if (slots.length < colorModelSlotCount &&
          !slots.any((slot) => _sameKind(slot, look))) {
        slots.add(look);
      }
    }
    for (final look in recipes) {
      if (slots.length < colorModelSlotCount && !slots.contains(look)) {
        slots.add(look);
      }
    }
  }
  if (fallback.colorModel case WornRecipe(:final look)
      when slots.length < colorModelSlotCount && !slots.contains(look)) {
    slots.add(look);
  }
  return List.unmodifiable(slots);
}

/// Whether [appearances] wear more iOS 27 recipes than the final shader has
/// slots for ([colorModelSlots]).
@internal
bool overflowsColorModelSlots(List<WornAppearance> appearances) =>
    _distinctRecipes(appearances).length > colorModelSlotCount;

List<RecipeLook> _distinctRecipes(List<WornAppearance> appearances) => [
  ...{
    for (final appearance in appearances)
      if (appearance.colorModel case WornRecipe(:final look)) look,
  },
];

bool _sameKind(RecipeLook a, RecipeLook b) =>
    a.variant == b.variant &&
    a.brightness == b.brightness &&
    a.greyTint == b.greyTint &&
    a.highContrast == b.highContrast &&
    a.lift == b.lift;

// The slot of [slots] that [look] draws with: its own, or the one whose
// recipe lies nearest it, compared from what shows most: brightness,
// regular or clear, the lens's lift, contrast and a grey tint, then size.
int _slotOf(RecipeLook look, List<RecipeLook> slots) {
  final own = slots.indexOf(look);
  if (own >= 0 || slots.isEmpty) return own < 0 ? 0 : own;
  List<num> distance(RecipeLook slot) => [
    if (slot.brightness == look.brightness) 0 else 1,
    if (slot.variant == look.variant) 0 else 1,
    if (slot.lift == look.lift) 0 else 1,
    (slot.highContrast == look.highContrast ? 0 : 1) +
        (slot.greyTint == look.greyTint ? 0 : 1),
    (slot.shortSide - look.shortSide).abs(),
  ];
  bool nearer(List<num> a, List<num> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return a[i] < b[i];
    }
    return false;
  }

  var nearest = 0;
  var nearestDistance = distance(slots.first);
  for (var i = 1; i < slots.length; i++) {
    final next = distance(slots[i]);
    if (nearer(next, nearestDistance)) {
      nearest = i;
      nearestDistance = next;
    }
  }
  return nearest;
}

/// The recipes glass of [appearances] draws, or [fallback]'s where there
/// are none.
@internal
List<RecipeLook> drawnRecipes(
  List<WornAppearance> appearances,
  WornAppearance fallback,
) => [
  for (final appearance in appearances.isEmpty ? [fallback] : appearances)
    if (appearance.colorModel case WornRecipe(:final look)) look,
];

/// The shader's model code for [model]: 0 direct, else its slot, from 1: a
/// recipe without a slot of its own takes the slot nearest it.
@internal
double colorModelCode(WornColorModel model, List<RecipeLook> slots) =>
    switch (model) {
      WornDirect() => 0,
      WornRecipe(:final look) => (_slotOf(look, slots) + 1).toDouble(),
    };

/// The color models [shaded] needs: the direct model alone, one iOS 27
/// recipe in the first slot, or any.
@internal
FinalShaderModels colorModelFamily(List<WornAppearance> shaded) {
  final first = shaded.first.colorModel;
  bool sameAsFirst(WornAppearance appearance) =>
      switch ((appearance.colorModel, first)) {
        (WornDirect(), WornDirect()) => true,
        (WornRecipe(:final look), WornRecipe(look: final firstLook)) =>
          look == firstLook,
        _ => false,
      };
  if (!shaded.every(sameAsFirst)) return FinalShaderModels.all;
  return switch (first) {
    WornDirect() => FinalShaderModels.direct,
    WornRecipe() => FinalShaderModels.ios27,
  };
}

/// The looks of a buffer's shapes, one appearance a shape, their color
/// models in the slots [colorModels] holds (colorModelSlots); [tintOnly]
/// where only their tints differ.
@internal
ShapeLooks shapeLooks(
  List<WornAppearance> appearances, {
  required List<RecipeLook> colorModels,
  required bool tintOnly,
}) {
  return ShapeLooks([
    for (final appearance in appearances)
      ...laneBlock(LookLane.values, {
        LookLane.tint: [
          appearance.tint.r,
          appearance.tint.g,
          appearance.tint.b,
          appearance.tint.a,
        ],
        LookLane.saturation: [appearance.colorModel.transfer.saturation],
        LookLane.transmissionGamma: [
          appearance.colorModel.transfer.transmissionGamma,
        ],
        LookLane.vibrancy: [appearance.colorModel.transfer.vibrancy],
        LookLane.visibilityAndModel: [
          lookVisibilityAndModel(
            appearance.visibility,
            colorModelCode(appearance.colorModel, colorModels),
          ),
        ],
      }),
  ], tintOnly: tintOnly);
}

/// What an iOS 27 recipe takes that a shape's look decides: the variant,
/// the scheme, the shape's shorter side in points, whether its tint is a
/// grey, which takes a tint law of its own, the Increase Contrast setting,
/// and whether the glass is a lifted lens.
@internal
typedef RecipeLook = ({
  GlassVariant variant,
  Brightness brightness,
  double shortSide,
  bool greyTint,
  bool highContrast,
  GlassLift lift,
});

/// The rim the direct model lights ([GlassColorModel.direct]); none
/// for an iOS 27 recipe, whose rim is its own.
@internal
@immutable
final class DirectRim {
  /// A rim of these strengths.
  const DirectRim({
    required this.glintStrength,
    required this.contourStrength,
    required this.contourDirectionality,
    required this.bevelShadowStrength,
  });

  /// No rim.
  static const none = DirectRim(
    glintStrength: 0,
    contourStrength: 0,
    contourDirectionality: 0,
    bevelShadowStrength: 0,
  );

  /// [GlassDirectColorModel.glintStrength].
  final double glintStrength;

  /// [GlassDirectColorModel.contourStrength].
  final double contourStrength;

  /// [GlassDirectColorModel.contourDirectionality].
  final double contourDirectionality;

  /// [GlassDirectColorModel.bevelShadowStrength].
  final double bevelShadowStrength;

  /// The width of the dark contour in logical pixels; `0` without one.
  double get contourWidth => contourStrength > 0 ? GlassRim.contourWidth : 0;

  /// Whether the inner bevel shadow is drawn.
  bool get drawsBevelShadow =>
      bevelShadowStrength >= GlassRim.leastBevelShadowStrength;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DirectRim &&
          other.glintStrength == glintStrength &&
          other.contourStrength == contourStrength &&
          other.contourDirectionality == contourDirectionality &&
          other.bevelShadowStrength == bevelShadowStrength;

  @override
  int get hashCode => Object.hash(
    glintStrength,
    contourStrength,
    contourDirectionality,
    bevelShadowStrength,
  );
}

/// How glass carries what it shows through the direct path's colour: the
/// saturation, display-referred transfer and backdrop-aware chroma lift the
/// lanes take.
@internal
typedef DirectTransfer = ({
  double saturation,
  double transmissionGamma,
  double vibrancy,
});

/// A [GlassColorModel] as glass of one size and tint wears it
/// ([WearColorModel.wornAt]): the constants the shaders take.
@internal
@immutable
sealed class WornColorModel {
  const WornColorModel();

  /// The direct model of these numbers.
  const factory WornColorModel.direct({
    required Brightness brightness,
    double saturation,
    double transmissionGamma,
    double vibrancy,
    DirectRim rim,
  }) = WornDirect;

  /// The iOS 27 recipe of [look] (`GlassRecipe.of`).
  const factory WornColorModel.recipe(RecipeLook look) = WornRecipe;

  /// How the glass carries what it shows through.
  DirectTransfer get transfer;

  /// The variant and scheme of iOS 27 glass whose blur and fill the glass
  /// takes: the recipe's, or regular glass of the direct model's scheme.
  ({GlassVariant variant, Brightness brightness}) get blurredAs;
}

/// The direct model as glass wears it.
@internal
final class WornDirect extends WornColorModel {
  /// The direct model of these numbers.
  const WornDirect({
    required this.brightness,
    this.saturation = 1,
    this.transmissionGamma = 1,
    this.vibrancy = 0,
    this.rim = DirectRim.none,
  });

  /// Saturation applied to transmitted backdrop content.
  final double saturation;

  /// Display-referred transfer applied per channel to transmitted content.
  final double transmissionGamma;

  /// Backdrop-aware chroma lift.
  final double vibrancy;

  /// The scheme whose regular glass blurs and fills it.
  final Brightness brightness;

  /// The rim the model lights.
  final DirectRim rim;

  @override
  DirectTransfer get transfer => (
    saturation: saturation,
    transmissionGamma: transmissionGamma,
    vibrancy: vibrancy,
  );

  @override
  ({GlassVariant variant, Brightness brightness}) get blurredAs =>
      (variant: GlassVariant.regular, brightness: brightness);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WornDirect &&
          other.saturation == saturation &&
          other.transmissionGamma == transmissionGamma &&
          other.vibrancy == vibrancy &&
          other.rim == rim &&
          other.brightness == brightness;

  @override
  int get hashCode =>
      Object.hash(saturation, transmissionGamma, vibrancy, rim, brightness);

  @override
  String toString() =>
      'WornDirect($saturation, $transmissionGamma, $vibrancy, $brightness)';
}

/// An iOS 27 recipe as glass wears it: its face does the colour, so it
/// carries what the glass shows through as it is.
@internal
final class WornRecipe extends WornColorModel {
  /// The recipe of [look].
  const WornRecipe(this.look);

  /// What the recipe takes.
  final RecipeLook look;

  /// The transfer that leaves what the glass shows as it is.
  static const DirectTransfer identity = (
    saturation: 1,
    transmissionGamma: 1,
    vibrancy: 0,
  );

  @override
  DirectTransfer get transfer => identity;

  @override
  ({GlassVariant variant, Brightness brightness}) get blurredAs =>
      (variant: look.variant, brightness: look.brightness);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is WornRecipe && other.look == look;

  @override
  int get hashCode => look.hashCode;

  @override
  String toString() => 'WornRecipe($look)';
}

/// Wears a color model at a size.
@internal
extension WearColorModel on GlassColorModel {
  /// The model as glass whose shorter side is [shortSide] points and whose
  /// tint is [tint] wears it.
  ///
  /// iOS 27 glass up to a control's side ([ios27SizeRamp]) wears one
  /// recipe and glass from a panel's another, so shapes that share a layer
  /// mostly share one; between the two each size wears its own. From a
  /// panel's side on only the rim highlight's spread still widens, by at
  /// most 3.3 degrees up to [recipeSizes]' steady side, so such glass wears
  /// that one's: panels of one layer keep one recipe slot and the shader of one
  /// look. A grey tint takes another law than a colour. A lifted lens wears
  /// one recipe at every size.
  WornColorModel wornAt(double shortSide, {Color? tint}) {
    final grey =
        tint != null &&
        tint.a > 0 &&
        (tint.r - tint.g).abs() < 1 / 510 &&
        (tint.g - tint.b).abs() < 1 / 510;
    final side = shortSide >= ios27SizeRamp.panel
        ? recipeSizes.steady
        : math.max(shortSide, recipeSizes.control);
    switch (this) {
      case final GlassDirectColorModel direct:
        return _wearDirect(direct);
      case GlassIos27ClearColorModel(
        :final brightness,
        :final highContrast,
      ):
        return _wear((
          variant: GlassVariant.clear,
          brightness: brightness,
          shortSide: side,
          greyTint: grey,
          highContrast: highContrast,
          lift: GlassLift.resting,
        ));
      case GlassIos27RegularColorModel(
        :final brightness,
        :final highContrast,
      ):
        return _wear((
          variant: GlassVariant.regular,
          brightness: brightness,
          shortSide: side,
          greyTint: grey,
          highContrast: highContrast,
          lift: GlassLift.resting,
        ));
      case GlassIos27LensColorModel(:final brightness, :final small):
        return _wear((
          variant: GlassVariant.regular,
          brightness: brightness,
          shortSide: recipeSizes.control,
          greyTint: grey,
          highContrast: false,
          lift: small ? GlassLift.smallLens : GlassLift.lens,
        ));
    }
  }

  static WornColorModel _wear(RecipeLook look) {
    final side = look.shortSide;
    if (side > recipeSizes.control && side < recipeSizes.steady) {
      return WornColorModel.recipe(look);
    }
    return _worn[look] ??= WornColorModel.recipe(look);
  }

  static WornColorModel _wearDirect(GlassDirectColorModel direct) =>
      WornColorModel.direct(
        saturation: direct.saturation,
        transmissionGamma: direct.transmissionGamma,
        vibrancy: direct.vibrancy,
        brightness: direct.brightness,
        rim: DirectRim(
          glintStrength: direct.glintStrength,
          contourStrength: direct.contourStrength,
          contourDirectionality: direct.contourDirectionality,
          bevelShadowStrength: direct.bevelShadowStrength,
        ),
      );

  static final _worn = <RecipeLook, WornColorModel>{};
}
