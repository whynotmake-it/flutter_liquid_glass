import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:liquid_glass_renderer/src/painting/frost_dissolve.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';

/// What a `LiquidGlassBackdropFilterLayer` does to what lies under it.
///
/// A filter of what lies under the layer's clip ([LiquidGlassFilterEffect]),
/// or the band of a scroll edge ([LiquidGlassFrostBand.hard],
/// [LiquidGlassFrostBand.soft]): a frost with a fade over it, which glass
/// over the band draws in its own filter where the frame's composer is
/// installed.
@immutable
sealed class LiquidGlassBackdropEffect {
  const LiquidGlassBackdropEffect._();
}

/// A [LiquidGlassBackdropEffect] that filters what lies under its clip and
/// adds nothing over it, as `LiquidGlassBackdropFilter` and
/// `RenderLiquidGlassBackdropFilter` draw it: any image filter
/// ([LiquidGlassFilterEffect.image]), a blur and a color matrix the
/// renderer can draw with a shader of its own
/// ([LiquidGlassFilterEffect.frost]), or a fragment shader of the app's
/// ([LiquidGlassFilterEffect.shader]).
sealed class LiquidGlassFilterEffect extends LiquidGlassBackdropEffect {
  const LiquidGlassFilterEffect._() : super._();

  /// Any image [filter], which reads at most [reach] logical pixels past
  /// its clip: three sigmas for a blur, none for a color filter.
  ///
  /// `dart:ui` shows nothing of what a filter reads, so [reach] is the
  /// app's word for it: where the frame's composer draws the filter from a
  /// copy, the copy is made to cover [reach] past the clip, and a filter
  /// that reads further may find the copy ended there.
  const factory LiquidGlassFilterEffect.image(
    ui.ImageFilter filter, {
    required double reach,
  }) = LiquidGlassImageFilterEffect._;

  /// A Gaussian blur by [sigma] logical pixels along both axes, then
  /// [colorMatrix] as [ui.ColorFilter.matrix] takes it, or none.
  const factory LiquidGlassFilterEffect.frost({
    required double sigma,
    List<double>? colorMatrix,
  }) = LiquidGlassFrostFilterEffect._;

  /// The fragment shader of [program], written as [ui.ImageFilter.shader]
  /// takes one, which reads at most [reach] logical pixels past the
  /// filter's rect: see [LiquidGlassShaderFilterEffect] for the uniforms it
  /// declares. [floats] fill its uniforms from float index 6 on, and
  /// [images] its samplers from the second on.
  const factory LiquidGlassFilterEffect.shader(
    ui.FragmentProgram program, {
    required double reach,
    List<double> floats,
    List<ui.Image> images,
  }) = LiquidGlassShaderFilterEffect._;
}

/// A [LiquidGlassFilterEffect] that is any image filter
/// ([LiquidGlassFilterEffect.image]).
///
/// Where the frame's composer is installed, a [ui.ColorFilter] composited
/// with [ui.BlendMode.srcOver] filters a copy of what lies under the layer
/// in the frame while that moves, and draws an image of it while it rests,
/// as an app's shader does: it reads only the pixel it draws. Any other
/// filter filters a copy into an image of its own, drawn again every frame
/// what lies under the layer moves, a render pass and a snapshot on the
/// raster thread each time: over a list that scrolls, a
/// [LiquidGlassFilterEffect.shader] or a [LiquidGlassFilterEffect.frost] is
/// drawn from a copy in the frame instead.
final class LiquidGlassImageFilterEffect extends LiquidGlassFilterEffect {
  const LiquidGlassImageFilterEffect._(this.filter, {required this.reach})
    : assert(reach >= 0, 'A filter reads no less than its own pixel.'),
      super._();

  /// The filter.
  final ui.ImageFilter filter;

  /// How far past its clip, in logical pixels, [filter] reads what lies
  /// under it.
  final double reach;

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassImageFilterEffect &&
      other.filter == filter &&
      other.reach == reach;

  @override
  int get hashCode => Object.hash(filter, reach);

  @override
  String toString() => 'LiquidGlassFilterEffect.image($filter, reach: $reach)';
}

/// A Gaussian blur followed by a color matrix
/// ([LiquidGlassFilterEffect.frost]). Where the frame's composer is
/// installed, the renderer draws it from an unblurred copy at a fraction of
/// the screen's pixels, frosted by a shader as it is drawn, wherever a copy
/// serves and the frost is narrow enough for the shader; otherwise the copy
/// is filtered.
///
/// NEAR: the shader's taps over a smaller copy are not Impeller's blur.
final class LiquidGlassFrostFilterEffect extends LiquidGlassFilterEffect {
  const LiquidGlassFrostFilterEffect._({
    required this.sigma,
    this.colorMatrix,
    this._tileMode,
  }) : assert(sigma > 0, 'A frost blurs.'),
       assert(colorMatrix == null || colorMatrix.length == 20, '5 x 4 values.'),
       super._();

  /// The blur's sigma, in logical pixels.
  final double sigma;

  /// The color matrix applied after the blur, row by row, as
  /// [ui.ColorFilter.matrix] takes it; null for none.
  final List<double>? colorMatrix;

  // What the backdrop blur reads past the backdrop's edge, as
  // [ui.ImageFilter.blur] takes it: fake glass mirrors it. A copy is frosted
  // inside the screen, where it reads its own edge.
  final ui.TileMode? _tileMode;

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassFrostFilterEffect &&
      other.sigma == sigma &&
      other._tileMode == _tileMode &&
      listEquals(other.colorMatrix, colorMatrix);

  @override
  int get hashCode => Object.hash(
    sigma,
    _tileMode,
    colorMatrix == null ? null : Object.hashAll(colorMatrix!),
  );

  @override
  String toString() =>
      'LiquidGlassFilterEffect.frost(sigma: $sigma'
      '${colorMatrix == null ? '' : ', colorMatrix: $colorMatrix'})';
}

/// A fragment shader of the app's ([LiquidGlassFilterEffect.shader]).
///
/// The shader is written as [ui.ImageFilter.shader] takes one, and declares
/// one uniform more after the size:
///
/// ```glsl
/// uniform vec2 uSize;       // the size of the input, set by the engine
/// uniform vec4 uRect;       // the filter's rect, set by the renderer
/// uniform float uStrength;  // the app's own uniforms, from float index 6
///
/// uniform sampler2D uInput; // what lies under the filter, set by the engine
/// ```
///
/// The input lies where the fragments do: the shader reads what lies under
/// a fragment at `FlutterFragCoord().xy / uSize`, and its neighbours as far
/// as [reach] around it. Where fragment zero lies differs from draw to draw,
/// so a shader that places anything, a grid or a ripple, places it against
/// `uRect`, the filter's rect in fragments (left, top, right, bottom), whose
/// size also says how many fragments a logical pixel holds.
///
/// NEAR: a boundary the shader places exactly on the middle of a fragment,
/// as `floor` of a cell count that comes out whole there, may fall on the
/// other side of it over a copy than over the backdrop, which number their
/// fragments in passes of their own. On a Mac, at 2 device pixels a point
/// with the filter a quarter point off whole points, such a cell row stood
/// a device pixel aside over a copy, in the frame and in its image alike;
/// off those middles the backdrop and both copies drew the same.
///
/// Without the frame's composer, and wherever no copy serves, the shader
/// filters the backdrop as a [ui.ImageFilter.shader] in a `BackdropFilter`
/// does, its rect taken on the screen. Where the composer is installed
/// (`installLiquidGlassComposer`, from `composer.dart`), a shader composited
/// with [ui.BlendMode.srcOver] filters a copy of what lies under it: in the
/// frame while what lies there moves, and from an image filtered once while
/// it rests and [floats] and [images] hold. Composited any other way, it
/// filters the backdrop. Where the engine has no shader filters (Impeller
/// is off), the layer draws its children alone.
final class LiquidGlassShaderFilterEffect extends LiquidGlassFilterEffect {
  const LiquidGlassShaderFilterEffect._(
    this.program, {
    required this.reach,
    this.floats = const [],
    this.images = const [],
  }) : assert(reach >= 0, 'A shader reads no less than its own fragment.'),
       super._();

  /// The fragment program the renderer makes its shaders from.
  final ui.FragmentProgram program;

  /// How far past the filter's rect, in logical pixels, the shader reads.
  final double reach;

  /// The shader's uniforms after `uSize` and `uRect`, from float index 6.
  final List<double> floats;

  /// The shader's samplers after the input, from the second.
  final List<ui.Image> images;

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassShaderFilterEffect &&
      identical(other.program, program) &&
      other.reach == reach &&
      listEquals(other.floats, floats) &&
      _sameImages(other.images, images);

  static bool _sameImages(List<ui.Image> a, List<ui.Image> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    identityHashCode(program),
    reach,
    Object.hashAll(floats),
    Object.hashAll(images.map(identityHashCode)),
  );

  @override
  String toString() =>
      'LiquidGlassFilterEffect.shader(${describeIdentity(program)}, '
      'reach: $reach, floats: $floats, images: ${images.length})';
}

/// What an image filter, a frost or a band comes to: the image filter that
/// reads the backdrop, the frost a shader may draw over a copy instead, the
/// app's color filter, which reads only the pixel it draws, and how far past
/// its clip, in logical pixels, a filter with no such frost reads.
@internal
typedef ResolvedBackdropFilter = ({
  ui.ImageFilter filter,
  LiquidGlassFrostFilterEffect? frost,
  ui.ColorFilter? color,
  double reach,
});

/// The color matrix that leaves a color as it is.
@internal
const identityColorMatrix = <double>[
  1, 0, 0, 0, 0, //
  0, 1, 0, 0, 0, //
  0, 0, 1, 0, 0, //
  0, 0, 0, 1, 0, //
];

// The image filter of each frost, made once: a new filter object is a new
// backdrop read for a layer that holds it.
final _frostFilters = Expando<ui.ImageFilter>('frost filters');

ui.ImageFilter _frostFilter(LiquidGlassFrostFilterEffect frost) =>
    _frostFilters[frost] ??= () {
      if (!kReleaseMode) GlassWork.filters++;
      final blur = ui.ImageFilter.blur(
        sigmaX: frost.sigma,
        sigmaY: frost.sigma,
        tileMode: frost._tileMode,
      );
      final matrix = frost.colorMatrix;
      if (matrix == null) return blur;
      return ui.ImageFilter.compose(
        outer: ui.ColorFilter.matrix(matrix),
        inner: blur,
      );
    }();

/// What a filter effect comes to; null for an app's shader, whose filter
/// depends on where it lies.
@internal
ResolvedBackdropFilter? resolveFilterEffect(LiquidGlassFilterEffect effect) =>
    switch (effect) {
      LiquidGlassImageFilterEffect(:final filter, :final reach) => (
        filter: filter,
        frost: null,
        color: filter is ui.ColorFilter ? filter : null,
        reach: reach,
      ),
      final LiquidGlassFrostFilterEffect frost => (
        filter: _frostFilter(frost),
        frost: frost,
        color: null,
        reach: 0,
      ),
      LiquidGlassShaderFilterEffect() => null,
    };

/// The frost a shader may draw for [effect] on a screen of
/// [devicePixelRatio]: a frost itself, a band's at half resolution, and
/// none for any other effect or a band that does not blur. Cheap, as a
/// value: the filter it comes to is made only by [resolveBackdropEffect].
@internal
LiquidGlassFrostFilterEffect? backdropFrostOf(
  LiquidGlassBackdropEffect effect, {
  required double devicePixelRatio,
}) => switch (effect) {
  final LiquidGlassFrostFilterEffect frost => frost,
  final LiquidGlassFrostBand band when band.blurs => backdropFrost(
    sigma: ImpellerBlur.halfResolution(
      band.sigma / ImpellerBlur.deliveredFraction,
      devicePixelRatio,
    ),
    colorMatrix: band.colorMatrix,
  ),
  _ => null,
};

/// The filter of a read of a band's backdrop where its mask narrows its blur
/// ([LiquidGlassFrostBand.taper]): the blur by [share] of its sigma with its
/// color matrix, on a screen of [devicePixelRatio], reading nothing past
/// [bounds] and weighing what it reads inside as a whole; null for a share
/// that blurs nothing of a band with no matrix.
@internal
ui.ImageFilter? narrowBackdropFilterOf(
  LiquidGlassFrostBand band,
  double share, {
  required double devicePixelRatio,
  required Rect bounds,
}) {
  final sigma = band.sigma * share;
  final matrix = band.colorMatrix;
  if (sigma <= 0) return matrix == null ? null : ui.ColorFilter.matrix(matrix);
  return _boundedFrost(sigma, matrix, devicePixelRatio, bounds);
}

/// The filter of the read of a band's backdrop that its fill is mixed in
/// from: what lies under it blurred by the fill's sigma, through its color
/// matrix, read as [narrowBackdropFilterOf] reads.
@internal
ui.ImageFilter fillBackdropFilterOf(
  LiquidGlassFrostBand band, {
  required double devicePixelRatio,
  required Rect bounds,
}) => _boundedFrost(
  band.fill.sigma,
  band.colorMatrix,
  devicePixelRatio,
  bounds,
);

// Impeller's blur by [sigma] logical pixels, as much more as it falls short,
// that reads nothing past [bounds], through [matrix] where there is one. Its
// tile mode is set: a blur left to the backdrop's own is made again without
// its bounds when the engine gives it one.
ui.ImageFilter _boundedFrost(
  double sigma,
  List<double>? matrix,
  double devicePixelRatio,
  Rect bounds,
) {
  if (!kReleaseMode) GlassWork.filters++;
  final asked = ImpellerBlur.halfResolution(
    ImpellerBlur.askedFor(sigma),
    devicePixelRatio,
  );
  final blur = ui.ImageFilter.blur(
    sigmaX: asked,
    sigmaY: asked,
    tileMode: ui.TileMode.decal,
    bounds: bounds,
  );
  if (matrix == null) return blur;
  return ui.ImageFilter.compose(
    outer: ui.ColorFilter.matrix(matrix),
    inner: blur,
  );
}

/// What [effect] comes to on a screen of [devicePixelRatio], which a band's
/// frost depends on; null for an app's shader.
@internal
ResolvedBackdropFilter? resolveBackdropEffect(
  LiquidGlassBackdropEffect effect, {
  required double devicePixelRatio,
}) => switch (effect) {
  final LiquidGlassFilterEffect effect => resolveFilterEffect(effect),
  final LiquidGlassFrostBand band => switch (backdropFrostOf(
    band,
    devicePixelRatio: devicePixelRatio,
  )) {
    final frost? => resolveFilterEffect(frost),
    null => (
      filter: ui.ColorFilter.matrix(band.colorMatrix ?? identityColorMatrix),
      frost: null,
      color: null,
      reach: 0,
    ),
  },
};

/// Whether [effect], composited with [ui.BlendMode.srcOver], leaves what
/// lies under it as it was: a band that does not blur and whose color
/// matrix only fades it, as a scroll edge under Reduce Transparency is.
@internal
bool backdropEffectLeavesBackdrop(LiquidGlassBackdropEffect effect) =>
    switch (effect) {
      final LiquidGlassFrostBand band =>
        !band.blurs && _onlyFades(band.colorMatrix ?? identityColorMatrix),
      _ => false,
    };

// Whether [matrix] keeps every color channel as it is, its alpha scaled by
// at most a constant: drawn over what it filters, it shows that again.
bool _onlyFades(List<double> matrix) {
  for (var row = 0; row < 4; row++) {
    for (var column = 0; column < 5; column++) {
      final value = matrix[row * 5 + column];
      if (row == 3 && column == 3) continue;
      if (value != (row == column ? 1 : 0)) return false;
    }
  }
  return true;
}

/// A frost by [sigma] logical pixels and [colorMatrix], as
/// [LiquidGlassFilterEffect.frost] builds it, under its own type.
@internal
LiquidGlassFrostFilterEffect backdropFrost({
  required double sigma,
  List<double>? colorMatrix,
  ui.TileMode? tileMode,
}) => LiquidGlassFrostFilterEffect._(
  sigma: sigma,
  colorMatrix: colorMatrix,
  tileMode: tileMode,
);

/// A frost as a layer whose coordinates are scaled draws it on the screen.
@internal
extension ScaledFrost on LiquidGlassFrostFilterEffect {
  /// The frost a layer scaled by [scale] draws: [scale] times as wide.
  LiquidGlassFrostFilterEffect scaledBy(double scale) => scale == 1
      ? this
      : LiquidGlassFrostFilterEffect._(
          sigma: sigma * scale,
          colorMatrix: colorMatrix,
          tileMode: _tileMode,
        );
}

/// How a [LiquidGlassFrostBand]'s blur narrows as its mask falls: the share
/// of the band's sigma it keeps where the mask is at 0, 1/4, 1/2 and 3/4,
/// linearly between them, and all of it where the mask is whole.
@immutable
final class LiquidGlassFrostTaper {
  /// A taper through [atZero], [atQuarter], [atHalf] and [atThreeQuarters],
  /// each from 0 to 1.
  const LiquidGlassFrostTaper({
    required this.atZero,
    required this.atQuarter,
    required this.atHalf,
    required this.atThreeQuarters,
  });

  /// A blur that narrows in proportion to the mask.
  static const followsMask = LiquidGlassFrostTaper(
    atZero: 0,
    atQuarter: 0.25,
    atHalf: 0.5,
    atThreeQuarters: 0.75,
  );

  /// The share of the sigma kept where the mask is gone.
  final double atZero;

  /// The share of the sigma kept where the mask is at a quarter.
  final double atQuarter;

  /// The share of the sigma kept where the mask is at half.
  final double atHalf;

  /// The share of the sigma kept where the mask is at three quarters.
  final double atThreeQuarters;

  /// The four stops, from where the mask is gone.
  List<double> get stops => [atZero, atQuarter, atHalf, atThreeQuarters];

  /// The share of the sigma kept where the mask is at [mask], 0 to 1.
  double at(double mask) {
    final along = clampDouble(mask, 0, 1) * 4;
    final stops = [...this.stops, 1.0];
    final stop = math.min(along.floor(), 3);
    return stops[stop] + (stops[stop + 1] - stops[stop]) * (along - stop);
  }

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassFrostTaper &&
      other.atZero == atZero &&
      other.atQuarter == atQuarter &&
      other.atHalf == atHalf &&
      other.atThreeQuarters == atThreeQuarters;

  @override
  int get hashCode => Object.hash(atZero, atQuarter, atHalf, atThreeQuarters);

  @override
  String toString() =>
      'LiquidGlassFrostTaper(atZero: $atZero, atQuarter: $atQuarter, '
      'atHalf: $atHalf, atThreeQuarters: $atThreeQuarters)';
}

/// A wide blur a [LiquidGlassFrostBand] mixes into its own, as iOS 27's
/// scroll edge does: each channel moves toward the fill by [lighten] where
/// the fill is lighter and by [darken] where it is darker, then the fill
/// covers [cover] of the result.
@immutable
final class LiquidGlassFrostFill {
  /// A fill blurred by [sigma] logical pixels, mixed in by [lighten],
  /// [darken] and [cover], each from 0 to 1.
  const LiquidGlassFrostFill({
    required this.sigma,
    required this.lighten,
    required this.darken,
    required this.cover,
  }) : assert(sigma >= 0, 'A fill blurs by no less than nothing.');

  /// No fill.
  static const none = LiquidGlassFrostFill(
    sigma: 0,
    lighten: 0,
    darken: 0,
    cover: 0,
  );

  /// The blur of the fill, in logical pixels.
  final double sigma;

  /// How far a channel moves toward the fill where the fill is lighter.
  final double lighten;

  /// How far a channel moves toward the fill where the fill is darker.
  final double darken;

  /// How much of the result the fill covers.
  final double cover;

  /// Whether the fill changes what the band shows.
  bool get fills => sigma > 0 && (lighten > 0 || darken > 0 || cover > 0);

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassFrostFill &&
      other.sigma == sigma &&
      other.lighten == lighten &&
      other.darken == darken &&
      other.cover == cover;

  @override
  int get hashCode => Object.hash(sigma, lighten, darken, cover);

  @override
  String toString() =>
      'LiquidGlassFrostFill(sigma: $sigma, lighten: $lighten, '
      'darken: $darken, cover: $cover)';
}

/// The band of a scroll edge: what lies under it frosted, and a fade over
/// the frost, along the top or the bottom edge of the screen.
///
/// The layer's children lie over the frost. Whoever holds the layer paints
/// the band's fade as its child ([paintOver]), faded by [presence]. Where
/// the frame's composer is installed and glass lies over the band, the glass
/// draws the frost and the fade in its own filter and the children are left
/// out.
sealed class LiquidGlassFrostBand extends LiquidGlassBackdropEffect {
  const LiquidGlassFrostBand._({
    required this.sigma,
    required this.edge,
    required this.fadeColor,
    required this.presence,
    this.taper = LiquidGlassFrostTaper.followsMask,
    this.fill = LiquidGlassFrostFill.none,
  }) : assert(sigma >= 0, 'A band blurs by no less than nothing.'),
       assert(
         edge == AxisDirection.up || edge == AxisDirection.down,
         'A band lies along the top or the bottom edge.',
       ),
       super._();

  /// A hard band, a navigation bar's, along the [edge] of the screen
  /// ([AxisDirection.up] or [AxisDirection.down]): what lies under it
  /// blurred, with [fill] mixed in, saturated by [saturation] and
  /// lightened by [lighten], all of it faded toward [fadeColor], and a hairline
  /// of [lineColor], one device pixel wide, along its side away from [edge].
  ///
  /// The band's mask is whole from [edge] to [frostStart] of the way across
  /// the band, then eases down to [frostFloor] at the far side. The blur
  /// narrows with it, as [taper] says, from [sigma] logical pixels where the
  /// mask is whole; the fill, the saturation, the lightening and the fade
  /// hold all across. [presence] is how much of the band shows.
  const factory LiquidGlassFrostBand.hard({
    required double sigma,
    required AxisDirection edge,
    required Color fadeColor,
    required Color lineColor,
    required double saturation,
    required double lighten,
    double frostStart,
    double frostFloor,
    LiquidGlassFrostTaper taper,
    LiquidGlassFrostFill fill,
    double presence,
  }) = LiquidGlassHardFrostBand._;

  /// A soft band along the [edge] of the screen ([AxisDirection.up] or
  /// [AxisDirection.down]): what lies under it blurred, with [fill] mixed
  /// in, and faded toward [fadeColor].
  ///
  /// The band's mask is whole from [edge] to [fadeStart] of the way across
  /// the band and gone from [fadeEnd] of the way on, on one ease. The blur
  /// narrows with it, as [taper] says, from [sigma] logical pixels where the
  /// mask is whole; the fill and the fade fall with the mask, and what lies
  /// under the band shows as it is where the mask is gone. [presence] is
  /// how much of the band shows.
  const factory LiquidGlassFrostBand.soft({
    required double sigma,
    required AxisDirection edge,
    required Color fadeColor,
    required double fadeStart,
    double fadeEnd,
    LiquidGlassFrostTaper taper,
    LiquidGlassFrostFill fill,
    double presence,
  }) = LiquidGlassSoftFrostBand._;

  /// The sigma, in logical pixels, of the Gaussian that blurs what lies
  /// under the band where its mask is whole.
  ///
  /// Where shader filters run, the blur narrows with the band's mask: drawn
  /// from levels of a copy of the band where the frame's composer is
  /// installed, else from up to three of Impeller's blurs of what lies under
  /// it, mixed row by row. Elsewhere the mask is how much of one blur shows.
  /// Impeller's blurs are asked for as much more as they fall short of the
  /// sigma asked.
  ///
  /// NEAR: where Impeller blurs it, drawn up to 12 % wider where that lets
  /// Impeller blur at half resolution.
  final double sigma;

  /// How the blur narrows from [sigma] as the band's mask falls.
  final LiquidGlassFrostTaper taper;

  /// The wide blur mixed into the band's own.
  final LiquidGlassFrostFill fill;

  /// The edge of the screen the band lies along: [AxisDirection.up] or
  /// [AxisDirection.down].
  final AxisDirection edge;

  /// The color the band fades what lies under it toward, straight.
  ///
  /// A hard band's fade holds all across the band, where only its frost
  /// falls with the mask; a soft band's falls with the mask, as its frost
  /// and its fill do.
  final Color fadeColor;

  /// How much of the band shows, 0 to 1.
  final double presence;

  /// Paints what the band lays over its frost in [rect], the layer's clip:
  /// the fade, and a hard band's hairline, one pixel of [devicePixelRatio]
  /// wide.
  ///
  /// It paints the band whole, whatever its [presence]: the draws do not
  /// overlap, so an opacity layer of the presence fades them as one.
  void paintOver(
    Canvas canvas,
    Rect rect, {
    required double devicePixelRatio,
  });

  /// The fade [paintOver] lays over [rect], in [color] rather than
  /// [fadeColor]: at each point of [rect] the alpha of [color] the band fades
  /// what lies under it by.
  ///
  /// For a mask that fades the content a band lies over without drawing a
  /// color, such as content over glass, whose background the band would
  /// show: what lies under the content then shows through as far as the
  /// band fades toward it.
  ui.Shader fadeShader(Rect rect, Color color);

  bool get _top => edge == AxisDirection.up;
}

/// The hard [LiquidGlassFrostBand], a navigation bar's
/// ([LiquidGlassFrostBand.hard]).
final class LiquidGlassHardFrostBand extends LiquidGlassFrostBand {
  const LiquidGlassHardFrostBand._({
    required super.sigma,
    required super.edge,
    required super.fadeColor,
    required this.lineColor,
    required this.saturation,
    required this.lighten,
    this.frostStart = 1,
    this.frostFloor = 1,
    super.taper,
    super.fill,
    super.presence = 1,
  }) : assert(
         frostStart >= 0 && frostStart <= 1,
         'A frost starts to dissolve within its band.',
       ),
       assert(
         frostFloor >= 0 && frostFloor <= 1,
         'A mask falls to between none and all of itself.',
       ),
       super._();

  /// The color of the hairline along the band's side away from [edge],
  /// straight. It holds whatever the mask, as the fade does.
  final Color lineColor;

  /// Where the band's mask starts to fall, as a fraction of the way across
  /// the band from [edge]: it is whole up to it.
  ///
  /// Only the frost falls with a hard band's mask, its blur narrowing as
  /// [taper] says; the fill, the saturation, the lightening, the fade and
  /// the hairline hold all across.
  final double frostStart;

  /// The band's mask at its side away from [edge], where it has fallen from
  /// [frostStart] on: 1 for a mask whole all across.
  final double frostFloor;

  /// The saturation of what lies under the band.
  final double saturation;

  /// How much lighter what lies under the band is drawn, added as a
  /// fraction of full intensity.
  final double lighten;

  @override
  void paintOver(
    Canvas canvas,
    Rect rect, {
    required double devicePixelRatio,
  }) {
    // The hairline takes its own strip, already blended over the fade, so
    // the two draws do not overlap: an opacity layer above them then hands
    // its alpha to each draw instead of drawing them in a layer of its own.
    final (start, end) = lineRows(rect, devicePixelRatio);
    final strip = Rect.fromLTRB(rect.left, start, rect.right, end);
    final band = _top
        ? Rect.fromLTRB(rect.left, rect.top, rect.right, start)
        : Rect.fromLTRB(rect.left, end, rect.right, rect.bottom);
    canvas
      ..drawRect(band, Paint()..color = fadeColor)
      ..drawRect(
        strip,
        Paint()..color = Color.alphaBlend(lineColor, fadeColor),
      );
  }

  // The hard band fades what lies under it evenly, its hairline included.
  @override
  ui.Shader fadeShader(Rect rect, Color color) =>
      ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [color, color]);

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassHardFrostBand &&
      other.sigma == sigma &&
      other.edge == edge &&
      other.fadeColor == fadeColor &&
      other.lineColor == lineColor &&
      other.saturation == saturation &&
      other.lighten == lighten &&
      other.frostStart == frostStart &&
      other.frostFloor == frostFloor &&
      other.taper == taper &&
      other.fill == fill &&
      other.presence == presence;

  @override
  int get hashCode => Object.hash(
    sigma,
    edge,
    fadeColor,
    lineColor,
    saturation,
    lighten,
    frostStart,
    frostFloor,
    taper,
    fill,
    presence,
  );

  @override
  String toString() =>
      'LiquidGlassFrostBand.hard(sigma: $sigma, edge: $edge, '
      'fadeColor: $fadeColor, lineColor: $lineColor, saturation: $saturation, '
      'lighten: $lighten, frostStart: $frostStart, '
      'frostFloor: $frostFloor, taper: $taper, fill: $fill, '
      'presence: $presence)';
}

/// The soft [LiquidGlassFrostBand], which dissolves into what lies under it
/// ([LiquidGlassFrostBand.soft]).
final class LiquidGlassSoftFrostBand extends LiquidGlassFrostBand {
  const LiquidGlassSoftFrostBand._({
    required super.sigma,
    required super.edge,
    required super.fadeColor,
    required this.fadeStart,
    this.fadeEnd = 1,
    super.taper,
    super.fill,
    super.presence = 1,
  }) : assert(
         fadeStart <= fadeEnd,
         'A band dissolves after it starts to.',
       ),
       super._();

  /// Where the band's mask starts to fall, as a fraction of the way across
  /// the band from [edge]: the mask is whole up to it.
  ///
  /// Everything a soft band draws falls with its mask: the frost, the fill
  /// and the fade, so what lies under the band shows as it is where the
  /// mask is gone.
  final double fadeStart;

  /// Where the band's mask is gone, as a fraction of the way across the band
  /// from [edge].
  final double fadeEnd;

  @override
  void paintOver(
    Canvas canvas,
    Rect rect, {
    required double devicePixelRatio,
  }) {
    canvas.drawRect(rect, Paint()..shader = fadeShader(rect, fadeColor));
  }

  @override
  ui.Shader fadeShader(Rect rect, Color color) =>
      frostDissolveOf(this, rect).gradient(color);

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassSoftFrostBand &&
      other.sigma == sigma &&
      other.edge == edge &&
      other.fadeColor == fadeColor &&
      other.fadeStart == fadeStart &&
      other.fadeEnd == fadeEnd &&
      other.taper == taper &&
      other.fill == fill &&
      other.presence == presence;

  @override
  int get hashCode => Object.hash(
    sigma,
    edge,
    fadeColor,
    fadeStart,
    fadeEnd,
    taper,
    fill,
    presence,
  );

  @override
  String toString() =>
      'LiquidGlassFrostBand.soft(sigma: $sigma, edge: $edge, '
      'fadeColor: $fadeColor, fadeStart: $fadeStart, fadeEnd: $fadeEnd, '
      'taper: $taper, fill: $fill, presence: $presence)';
}

/// What the renderer draws of a band.
@internal
extension DrawnFrostBand on LiquidGlassFrostBand {
  /// Whether the band blurs what lies under it: at any pixel ratio, since
  /// the half resolution blur only ever raises a sigma.
  bool get blurs => sigma > 0;

  /// The share of [LiquidGlassFrostBand.sigma] the band blurs by where its
  /// mask is at [mask], 0 to 1.
  double taperAt(double mask) => taper.at(mask);

  /// The least the band's mask falls to: its floor where it dissolves, 1
  /// where it is whole all across.
  double get leastMask => switch (this) {
    LiquidGlassHardFrostBand(:final frostStart, :final frostFloor) =>
      frostStart >= 1 ? 1 : frostFloor,
    LiquidGlassSoftFrostBand(:final fadeStart) => fadeStart >= 1 ? 1 : 0,
  };

  /// The band a layer scaled by [scale] draws: its blur and its fill's
  /// [scale] times as wide.
  LiquidGlassFrostBand scaledBy(double scale) {
    if (scale == 1) return this;
    final fill = LiquidGlassFrostFill(
      sigma: this.fill.sigma * scale,
      lighten: this.fill.lighten,
      darken: this.fill.darken,
      cover: this.fill.cover,
    );
    return switch (this) {
      LiquidGlassHardFrostBand(
        :final lineColor,
        :final saturation,
        :final lighten,
        :final frostStart,
        :final frostFloor,
      ) =>
        LiquidGlassHardFrostBand._(
          sigma: sigma * scale,
          edge: edge,
          fadeColor: fadeColor,
          lineColor: lineColor,
          saturation: saturation,
          lighten: lighten,
          frostStart: frostStart,
          frostFloor: frostFloor,
          taper: taper,
          fill: fill,
          presence: presence,
        ),
      LiquidGlassSoftFrostBand(:final fadeStart, :final fadeEnd) =>
        LiquidGlassSoftFrostBand._(
          sigma: sigma * scale,
          edge: edge,
          fadeColor: fadeColor,
          fadeStart: fadeStart,
          fadeEnd: fadeEnd,
          taper: taper,
          fill: fill,
          presence: presence,
        ),
    };
  }

  /// Whether the band's fill falls with its mask, as a soft band's does; a
  /// hard band's holds all across.
  bool get fillFollowsMask => this is LiquidGlassSoftFrostBand;

  /// How much of its fill the band mixes in where its mask is at [mask].
  double fillAt(double mask) => fillFollowsMask ? clampDouble(mask, 0, 1) : 1;

  /// How far a channel moves toward the fill where its mask is at [mask],
  /// the fill's cover included: where the fill is lighter, then where it is
  /// darker. What is shown is the channel plus the fill's difference from
  /// it times the one the difference's sign picks.
  (double, double) fillWeightsAt(double mask) {
    final g = fillAt(mask);
    final cover = fill.cover * g;
    double moved(double by) => by * g + cover - by * g * cover;
    return (moved(fill.lighten), moved(fill.darken));
  }

  /// The saturation of what lies under the band.
  double get drawnSaturation => switch (this) {
    LiquidGlassHardFrostBand(:final saturation) => saturation,
    LiquidGlassSoftFrostBand() => 1,
  };

  /// The intensity added, as a fraction of full intensity.
  double get drawnLighten => switch (this) {
    LiquidGlassHardFrostBand(:final lighten) => lighten,
    LiquidGlassSoftFrostBand() => 0,
  };

  /// The hairline, straight; transparent where the band has none.
  Color get drawnLine => switch (this) {
    LiquidGlassHardFrostBand(:final lineColor) => lineColor,
    LiquidGlassSoftFrostBand() => const Color(0x00000000),
  };

  /// The color matrix of the band's frost, as [ui.ColorFilter.matrix] takes
  /// it; null where it changes nothing.
  List<double>? get colorMatrix {
    final saturation = drawnSaturation;
    final lighten = drawnLighten;
    if (saturation == 1 && lighten == 0 && presence == 1) return null;
    return saturationMatrix(saturation, bias: lighten, alpha: presence);
  }

  /// The rows, in the coordinates of [clip], where the frost of a band over
  /// [clip] is whole and where it has dissolved to its floor, and the
  /// floor: 0 for a soft band, whose fade dissolves with it; null for a
  /// band whose frost is whole all over.
  ({double whole, double gone, double floor})? dissolveRows(Rect clip) {
    final (start, end, floor) = switch (this) {
      LiquidGlassSoftFrostBand(:final fadeStart, :final fadeEnd) => (
        fadeStart,
        fadeEnd,
        0.0,
      ),
      LiquidGlassHardFrostBand(:final frostStart, :final frostFloor) => (
        frostStart,
        1.0,
        frostFloor,
      ),
    };
    if (floor >= 1 || start >= 1) return null;
    final whole = clip.height * start;
    final gone = clip.height * end;
    return _top
        ? (whole: clip.top + whole, gone: clip.top + gone, floor: floor)
        : (whole: clip.bottom - whole, gone: clip.bottom - gone, floor: floor);
  }

  /// Whether the fade dissolves with the frost: a soft band's does, a hard
  /// band's stays whole.
  bool get fadeDissolves => this is LiquidGlassSoftFrostBand;

  /// The rows, in the coordinates of [clip], of the hairline of a band over
  /// [clip] at [devicePixelRatio]; both the same row where there is none.
  (double, double) lineRows(Rect clip, double devicePixelRatio) {
    if (this is! LiquidGlassHardFrostBand) return (0, 0);
    final pixel = 1 / devicePixelRatio;
    return _top
        ? (clip.bottom - pixel, clip.bottom)
        : (clip.top, clip.top + pixel);
  }
}
