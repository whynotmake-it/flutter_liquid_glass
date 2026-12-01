import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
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
/// Where the frame's composer is installed, a copy of what lies under the
/// layer is filtered as the backdrop would be, into an image of its own; the
/// renderer draws no part of it with a shader of its own. That image is drawn
/// again every frame what lies under the layer moves, a render pass and a
/// snapshot on the raster thread each time: over a list that scrolls, a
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
/// reads the backdrop, the frost a shader may draw over a copy instead, and
/// how far past its clip, in logical pixels, a filter with no such frost
/// reads.
@internal
typedef ResolvedBackdropFilter = ({
  ui.ImageFilter filter,
  LiquidGlassFrostFilterEffect? frost,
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
        reach: reach,
      ),
      final LiquidGlassFrostFilterEffect frost => (
        filter: _frostFilter(frost),
        frost: frost,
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
    sigma: ImpellerBlur.halfResolution(band.sigma, devicePixelRatio),
    colorMatrix: band.colorMatrix,
  ),
  _ => null,
};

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
    required this.fade,
    required this.presence,
  }) : assert(sigma >= 0, 'A band blurs by no less than nothing.'),
       assert(
         edge == AxisDirection.up || edge == AxisDirection.down,
         'A band lies along the top or the bottom edge.',
       ),
       super._();

  /// A hard band, a navigation bar's, along the [edge] of the screen
  /// ([AxisDirection.up] or [AxisDirection.down]): what lies under it
  /// blurred by [sigma] logical pixels, saturated by [saturation] and
  /// lightened by [lighten], all of it faded toward [fade], and a
  /// hairline of [line], one device pixel wide, along its side away from
  /// [edge]. [presence] is how much of the band shows.
  const factory LiquidGlassFrostBand.hard({
    required double sigma,
    required AxisDirection edge,
    required Color fade,
    required Color line,
    required double saturation,
    required double lighten,
    double presence,
  }) = LiquidGlassHardFrostBand._;

  /// A soft band along the [edge] of the screen ([AxisDirection.up] or
  /// [AxisDirection.down]): what lies under it blurred by [sigma] logical
  /// pixels and faded toward [fade], whole from [edge] to [fadeStart] of
  /// the way across the band and gone at its far side, its frost dissolving
  /// with the fade. [presence] is how much of the band shows.
  const factory LiquidGlassFrostBand.soft({
    required double sigma,
    required AxisDirection edge,
    required Color fade,
    required double fadeStart,
    double presence,
  }) = LiquidGlassSoftFrostBand._;

  /// The blur of what lies under the band, in logical pixels.
  ///
  /// NEAR: drawn up to 12 % wider where that lets Impeller blur at half
  /// resolution.
  final double sigma;

  /// The edge of the screen the band lies along: [AxisDirection.up] or
  /// [AxisDirection.down].
  final AxisDirection edge;

  /// The color the band fades what lies under it toward, straight.
  final Color fade;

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

  bool get _top => edge == AxisDirection.up;
}

/// The hard [LiquidGlassFrostBand], a navigation bar's
/// ([LiquidGlassFrostBand.hard]).
final class LiquidGlassHardFrostBand extends LiquidGlassFrostBand {
  const LiquidGlassHardFrostBand._({
    required super.sigma,
    required super.edge,
    required super.fade,
    required this.line,
    required this.saturation,
    required this.lighten,
    super.presence = 1,
  }) : super._();

  /// The hairline along the band's side away from [edge], straight.
  final Color line;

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
    final paint = Paint()..color = fade;
    canvas.drawRect(band, paint);
    paint.color = Color.alphaBlend(line, fade);
    canvas.drawRect(strip, paint);
  }

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassHardFrostBand &&
      other.sigma == sigma &&
      other.edge == edge &&
      other.fade == fade &&
      other.line == line &&
      other.saturation == saturation &&
      other.lighten == lighten &&
      other.presence == presence;

  @override
  int get hashCode =>
      Object.hash(sigma, edge, fade, line, saturation, lighten, presence);

  @override
  String toString() =>
      'LiquidGlassFrostBand.hard(sigma: $sigma, edge: $edge, '
      'fade: $fade, line: $line, saturation: $saturation, '
      'lighten: $lighten, presence: $presence)';
}

/// The soft [LiquidGlassFrostBand], which dissolves into what lies under it
/// ([LiquidGlassFrostBand.soft]).
final class LiquidGlassSoftFrostBand extends LiquidGlassFrostBand {
  const LiquidGlassSoftFrostBand._({
    required super.sigma,
    required super.edge,
    required super.fade,
    required this.fadeStart,
    super.presence = 1,
  }) : super._();

  /// Where the fade starts to dissolve, as a fraction of the way across the
  /// band from [edge]: the fade and the frost are whole up to it and gone
  /// at the band's far side.
  final double fadeStart;

  @override
  void paintOver(
    Canvas canvas,
    Rect rect, {
    required double devicePixelRatio,
  }) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: _top ? Alignment.topCenter : Alignment.bottomCenter,
        end: _top ? Alignment.bottomCenter : Alignment.topCenter,
        colors: [fade, fade, fade.withValues(alpha: 0)],
        stops: [0, fadeStart, 1],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassSoftFrostBand &&
      other.sigma == sigma &&
      other.edge == edge &&
      other.fade == fade &&
      other.fadeStart == fadeStart &&
      other.presence == presence;

  @override
  int get hashCode => Object.hash(sigma, edge, fade, fadeStart, presence);

  @override
  String toString() =>
      'LiquidGlassFrostBand.soft(sigma: $sigma, edge: $edge, '
      'fade: $fade, fadeStart: $fadeStart, presence: $presence)';
}

/// What the renderer draws of a band.
@internal
extension DrawnFrostBand on LiquidGlassFrostBand {
  /// Whether the band blurs what lies under it: at any pixel ratio, since
  /// the half resolution blur only ever raises a sigma.
  bool get blurs => sigma > 0;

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
    LiquidGlassHardFrostBand(:final line) => line,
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

  /// The rows, in the coordinates of [clip], where the fade and the frost
  /// of a band over [clip] are whole and gone; null for a band that is
  /// whole all over.
  ({double whole, double gone})? fadeRows(Rect clip) {
    final band = this;
    if (band is! LiquidGlassSoftFrostBand) return null;
    final start = clip.height * band.fadeStart;
    return _top
        ? (whole: clip.top + start, gone: clip.bottom)
        : (whole: clip.bottom - start, gone: clip.top);
  }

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
