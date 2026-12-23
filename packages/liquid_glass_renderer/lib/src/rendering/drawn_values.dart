import 'dart:math' as math;
import 'dart:ui' show clampDouble;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:meta/meta.dart';

/// The values of [LiquidGlassLens] the shaders take: each clamped to the range
/// the renderer draws.
extension DrawnLens on LiquidGlassLens {
  /// [shrink] clamped to the range [LiquidGlassLens.shrink] gives.
  double get drawnShrink => shrink.clamp(0.0, 0.75);

  /// [pull] where it reaches anywhere, else `0`; never negative.
  double get drawnPull => pullDepth > 0 ? math.max(0, pull) : 0;

  /// [aberration] where it shows anywhere, else `0`; never negative.
  double get drawnAberration =>
      aberrationDepth > 0 ? math.max(0, aberration) : 0;
}

/// The values of [GlassOptics] the shaders take: each setting clamped
/// to the range the renderer draws, and what the passes derive from them.
extension DrawnSettings on GlassOptics {
  /// The bevel width; never negative, and none under Reduce Transparency.
  double get drawnRefractionHeight =>
      reduceTransparency ? 0 : math.max(0, refractionHeight);

  /// The edge displacement; never negative, and none under Reduce
  /// Transparency.
  double get drawnRefractionAmount =>
      reduceTransparency ? 0 : math.max(0, refractionAmount);
}

/// A [LiquidShape] as the shaders take it.
extension DrawnShape on LiquidShape {
  /// The corner radius in logical pixels, the top corners' of a
  /// [LiquidRoundedSuperellipse]; `0` for an oval.
  double get cornerRadius => switch (this) {
    LiquidRoundedSuperellipse(:final topRadius) => topRadius,
    LiquidRoundedRectangle(:final radius) => radius,
    LiquidOval() => 0,
  };

  /// The radius of the two bottom corners in logical pixels: [cornerRadius]
  /// except on a [LiquidRoundedSuperellipse] with bottom corners of its own.
  double get bottomCornerRadius => switch (this) {
    LiquidRoundedSuperellipse(:final bottomRadius) => bottomRadius,
    _ => cornerRadius,
  };

  /// The corners of a rounded box of [size] that holds this outline at
  /// [size]: an oval's half size, else circles of the smaller corner radius,
  /// at most half the shorter side, inside which a superellipse's corners
  /// lie.
  Radius fenceCornersIn(Size size) => switch (this) {
    LiquidOval() => Radius.elliptical(size.width / 2, size.height / 2),
    _ => Radius.circular(
      math.min(
        math.min(cornerRadius, bottomCornerRadius),
        size.shortestSide / 2,
      ),
    ),
  };

  /// Whether the bottom corners differ from the top ones: the one rule that
  /// tells a [LiquidRoundedSuperellipse] drawn as two halves from one drawn
  /// whole.
  bool get isPair => bottomCornerRadius != cornerRadius;

  /// The kind of shape the shaders tell this one by.
  RawShapeType get rawType => switch (this) {
    LiquidRoundedSuperellipse() =>
      isPair ? RawShapeType.squirclePair : RawShapeType.squircle,
    LiquidOval() => RawShapeType.ellipse,
    LiquidRoundedRectangle() => RawShapeType.roundedRectangle,
  };
}

/// A [WornColorModel] as fake glass draws it.
extension DrawnColorModel on WornColorModel {
  /// The single surface tint fake glass paints for [tint].
  ///
  /// Fake glass cannot read the backdrop's luminance in its analytic surface
  /// shader, so a recipe's tint takes the middle of its ramp. The face
  /// itself is the backdrop color filter's, so it is not part of this color.
  Color approximateSurfaceTint(Color tint) {
    final model = this;
    if (model is! WornRecipe) return tint;
    if (tint.a <= 0) return const Color(0x00000000);
    final law = model.look.tintLaw;
    double middle(double c) => clampDouble(
      (math.max(law.lowFloor, law.lowScale * c + law.lowBias) +
              law.highScale * c +
              law.highBias) /
          2,
      0,
      1,
    );
    return Color.from(
      alpha: tint.a,
      red: middle(tint.r),
      green: middle(tint.g),
      blue: middle(tint.b),
    );
  }
}

/// A [WornLook] as glass draws it.
extension DrawnLook on WornLook {
  /// The law its tint follows ([GlassLook.tintLaw]).
  TintLaw get tintLaw => look.tintLaw(greyTint: greyTint);
}

/// The recipe of [look] under the platform's settings [system]
/// ([GlassLook.recipeAt]).
GlassRecipe recipeOf(WornLook look, GlassSystem system) {
  final key = (look, system);
  final cached = _recipes[key];
  if (cached != null) return cached;
  if (_recipes.length >= 64) _recipes.clear();
  return _recipes[key] = look.look.recipeAt(look.side, system);
}

final _recipes = <(WornLook, GlassSystem), GlassRecipe>{};

/// The floats of one slot of the final shader's uRecipes for [look] under
/// [system], by [RecipeLane], its widths in device pixels at
/// [devicePixelRatio].
///
/// The rim highlight's line takes its full amount, 1, and its diffuse glow
/// the diffuse amount of it; each mask is biased by one over its amount
/// less two. The dark specular's band runs from its inset inside
/// the edge to its outset past it.
List<double> recipeLanes(
  WornLook look, {
  required GlassSystem system,
  required double devicePixelRatio,
}) {
  final key = (look, system, devicePixelRatio);
  final cached = _recipeLanes[key];
  if (cached != null) return cached;
  if (_recipeLanes.length >= 64) _recipeLanes.clear();
  final dpr = devicePixelRatio;
  final recipe = recipeOf(look, system);
  final face = recipe.face;
  final fill = face.fill;
  final bleed = recipe.bleed;
  final highlight = recipe.rimHighlight;
  final specular = recipe.darkSpecular;
  final ring = recipe.ringShadow;
  final law = look.tintLaw;
  final lanes = laneBlock(RecipeLane.values, {
    RecipeLane.face: [face.black, face.white, face.saturation],
    RecipeLane.faceRollOff: [face.rollOff],
    RecipeLane.faceFill: [
      fill.r * fill.a,
      fill.g * fill.a,
      fill.b * fill.a,
      fill.a,
    ],
    RecipeLane.bleed: [bleed.black, bleed.white, bleed.saturation],
    RecipeLane.bleedOpacity: [
      if (bleed.onBright >= 0.5) -bleed.opacity else bleed.opacity,
    ],
    RecipeLane.tintRamp: [
      law.lowScale,
      law.lowBias,
      law.highScale,
      law.highBias,
    ],
    RecipeLane.brighten: [
      highlight.black,
      highlight.white,
      highlight.saturation,
    ],
    RecipeLane.highlightOpacity: [highlight.opacity],
    RecipeLane.highlightWidth: [highlight.width * dpr],
    RecipeLane.highlightDiffuseWidth: [highlight.diffuseWidth * dpr],
    RecipeLane.highlightCurvature: [highlight.curvature],
    RecipeLane.tintLumaWeight: [law.lumaWeight],
    RecipeLane.highlightSpread: [
      math.cos(highlight.spread),
      math.cos(highlight.spread * highlight.diffuseSpread),
    ],
    RecipeLane.highlightDiffuseBias: [
      1 / (rimLightAmount * highlight.diffuseAmount) - 2,
    ],
    RecipeLane.tintFloor: [law.lowFloor],
    RecipeLane.specularBias: [
      if (specular.draws) 1 / specular.amount - 2 else 0,
    ],
    RecipeLane.specularWidth: [if (specular.draws) specular.width * dpr else 0],
    RecipeLane.specularColorBias: [
      if (specular.draws) specular.colorBias else 0,
    ],
    RecipeLane.specularSpread: [math.cos(specular.spread)],
    RecipeLane.ringOpacity: [if (ring.draws) ring.opacity else 0],
    RecipeLane.ringOffset: [ring.offset * dpr],
    RecipeLane.ringStroke: [ring.strokeWidth * dpr],
    RecipeLane.ringInverseRadius: [
      if (ring.draws) 1 / (ring.blurRadius * dpr) else 0,
    ],
    RecipeLane.specularInset: [specular.inset * dpr],
  });
  return _recipeLanes[key] = lanes;
}

final _recipeLanes = <(WornLook, GlassSystem, double), List<double>>{};

/// How far glass wearing [model] under [system] draws outside its shape, in
/// logical pixels: the direct model's contour, or the recipe's dark
/// specular.
double outsideReachOf(WornColorModel model, GlassSystem system) =>
    switch (model) {
      WornRecipe(:final look) => recipeOf(look, system).darkSpecular.reach,
      WornDirect(:final rim) => rim.contourWidth,
    };

/// How far the edges the recipes of [looks] draw reach, in logical pixels:
/// into the glass, its rim highlight, its ring shadow's band two sigmas
/// past the moved outline and a lifted lens's dark specular, and out of it,
/// its dark specular band.
({double inward, double outward}) recipeEdges(
  List<WornLook> looks,
  GlassSystem system,
) {
  var inward = 0.0;
  var outward = 0.0;
  for (final look in looks) {
    final recipe = recipeOf(look, system);
    final ring = recipe.ringShadow;
    if (ring.draws) {
      inward = math.max(
        inward,
        ring.offset + ring.strokeWidth + 2 * ring.blurRadius,
      );
    }
    final highlight = recipe.rimHighlight;
    if (highlight.draws) {
      inward = math.max(
        inward,
        math.max(highlight.width, highlight.diffuseWidth),
      );
    }
    final specular = recipe.darkSpecular;
    inward = math.max(inward, specular.inset);
    outward = math.max(outward, specular.reach);
  }
  return (inward: inward, outward: outward);
}

/// A [WornAppearance] as a layer draws it.
extension DrawnAppearance on WornAppearance {
  /// Whether glass in this appearance shows at all.
  bool get shows => visibility > 0;
}

/// A glow that draws: one with a wash or a spot.
extension type const DrawnGlow._(LiquidGlassGlow _glow)
    implements LiquidGlassGlow {
  /// [glow] where it draws, else null.
  static DrawnGlow? of(LiquidGlassGlow? glow) {
    if (glow == null) return null;
    final drawn = DrawnGlow._(glow);
    return drawn.drawsWash || drawn.drawsSpot ? drawn : null;
  }

  /// Whether the spot brightens anything: it has a gain and a sigma.
  bool get drawsSpot => gain > 0 && sigma > 0;

  /// Whether the wash raises the channels.
  bool get drawsWash => wash > 0;
}

/// A shape a final shader draw lights: its glow, from its own coordinates
/// into the layer by `toLayer`, its `size` in its own coordinates and its
/// `visibility`.
@internal
typedef GlowingShape = ({
  DrawnGlow glow,
  Matrix4 toLayer,
  Size size,
  LiquidShape outline,
  double visibility,
});

/// The touch glows a draw of the final shader lights, one slot of
/// [GlowLane]s each, in paint order.
@internal
@immutable
final class DrawnGlows {
  const DrawnGlows._(this.floats);

  /// The glows of [shapes] in a matte of the layer's logical pixels times
  /// [devicePixelRatio], each fenced to the outline a glow's picture clips
  /// to: its box with the corners of [DrawnShape.fenceCornersIn], or only
  /// the box where the shape turns or skews.
  ///
  /// The spot's radius goes in as its falloff `log2(e) / (2 sigma^2)` per
  /// squared device pixel, so the shader's Gaussian is one exp2 with no
  /// divide.
  factory DrawnGlows.of(
    Iterable<GlowingShape> shapes, {
    required double devicePixelRatio,
  }) {
    final dpr = devicePixelRatio;
    final floats = <double>[];
    for (final (:glow, :toLayer, :size, :outline, :visibility) in shapes) {
      final m = toLayer.storage;
      final stretch = math.sqrt((m[0] * m[5] - m[1] * m[4]).abs());
      final sigma = glow.sigma * stretch * dpr;
      final spot = glow.drawsSpot && sigma > 0;
      final center = MatrixUtils.transformPoint(toLayer, glow.center) * dpr;
      final box = MatrixUtils.transformRect(toLayer, Offset.zero & size);
      final corners = m[1] == 0 && m[4] == 0
          ? outline.fenceCornersIn(size)
          : Radius.zero;
      floats.addAll(
        laneBlock(GlowLane.values, {
          GlowLane.spot: [
            center.dx,
            center.dy,
            if (spot) math.log2e / (2 * sigma * sigma) else 0,
            if (spot) glow.gain else 0,
          ],
          GlowLane.fence: [
            box.center.dx * dpr,
            box.center.dy * dpr,
            box.width / 2 * dpr + _antialiasedEdgeRoom,
            box.height / 2 * dpr + _antialiasedEdgeRoom,
          ],
          GlowLane.wash: [if (glow.drawsWash) glow.wash * visibility else 0],
          GlowLane.visibility: [visibility],
          GlowLane.corners: [
            corners.x * m[0].abs() * dpr + _antialiasedEdgeRoom,
            corners.y * m[5].abs() * dpr + _antialiasedEdgeRoom,
          ],
        }),
      );
    }
    return DrawnGlows._(List.unmodifiable(floats));
  }

  /// No glow.
  static const DrawnGlows none = DrawnGlows._([]);

  /// The slots' floats, [GlowLane]s in whole vec4s.
  final List<double> floats;

  /// How many shapes it lights.
  int get count => floats.length ~/ _slotFloats;

  static final int _slotFloats = laneBlockFloats(GlowLane.values);

  /// These glows, then [other]'s.
  DrawnGlows followedBy(DrawnGlows other) => other.count == 0
      ? this
      : count == 0
      ? other
      : DrawnGlows._(List.unmodifiable([...floats, ...other.floats]));

  /// These glows moved by [offset], in device pixels.
  DrawnGlows translated(Offset offset) {
    if (offset == Offset.zero || count == 0) return this;
    final moved = [...floats];
    final spot = laneOffset(GlowLane.values, GlowLane.spot);
    final fence = laneOffset(GlowLane.values, GlowLane.fence);
    for (var at = 0; at < moved.length; at += _slotFloats) {
      for (final lane in [spot, fence]) {
        moved[at + lane] += offset.dx;
        moved[at + lane + 1] += offset.dy;
      }
    }
    return DrawnGlows._(List.unmodifiable(moved));
  }

  @override
  bool operator ==(Object other) =>
      other is DrawnGlows && listEquals(other.floats, floats);

  @override
  int get hashCode => Object.hashAll(floats);
}

const double _antialiasedEdgeRoom = 1;

/// The slider position of [GlassOptics] as glass draws it.
@internal
extension DrawnSlider on GlassOptics {
  /// [GlassOptics.sliderPosition] on one of the steps iOS's Liquid
  /// Glass slider takes ([snapSlider]), which every law of the slider reads.
  double get drawnSliderPosition => snapSlider(sliderPosition);

  /// The slider as glass draws it and [GlassOptics.reduceTransparency].
  GlassSystem get drawnSystem => (
    slider: drawnSliderPosition,
    reduceTransparency: reduceTransparency,
  );
}

/// What glass blurs by: [GlassOptics.blur] under the platform's
/// settings as glass draws them, the part of the settings real glass and
/// fake glass both blur from.
@internal
typedef GlassBlurBy = ({double? blur, GlassSystem system});

/// The blur of glass wearing a color model.
@internal
extension WornBlur on GlassBlurBy {
  /// [glassBlurSigma] of glass wearing [model].
  double blurSigmaAt(
    WornColorModel model,
    double devicePixelRatio, {
    double? shapeShortSide,
  }) => glassBlurSigma(
    blur: blur,
    system: system,
    blursAs: model.blursAs,
    devicePixelRatio: devicePixelRatio,
    shapeShortSide: shapeShortSide,
  );

  /// Whether glass wearing [model] blurs at all ([glassBlurs]).
  bool blursWearing(WornColorModel model) =>
      glassBlurs(blur: blur, system: system, blursAs: model.blursAs);
}

/// What [GlassOptics] blurs by.
@internal
extension SettingsBlur on GlassOptics {
  /// [GlassOptics.blur] under [DrawnSlider.drawnSystem].
  GlassBlurBy get blurBy => (blur: blur, system: drawnSystem);
}
