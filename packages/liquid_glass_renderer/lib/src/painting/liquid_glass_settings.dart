import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_lens.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';

/// The whole glass of one `LiquidGlassLayer`: its kind, optics, blur, face,
/// rim, shadows and lens. Every shape on the layer is this glass; a shape
/// picks only its tint.
///
/// A layer reads what lies under it once, so everything here is drawn
/// layer-wide, which is why the type goes to the layer and not to a shape.
/// Glass that should differ in anything here goes on a layer of its own, as
/// iOS 27 draws glass of another style in a container of its own: regular
/// and clear glass never fuse there, while a tint stays a member's own.
///
/// The `ios27*` kinds take no free numbers: they draw that glass as iOS 27
/// does under the system state of the nearest `LiquidGlassTheme`, worn at
/// the size of each shape. [LiquidGlassSettings.custom] is the one
/// door to glass iOS does not draw.
///
/// Values are immutable and compare by value: a live layer writes a new one
/// every frame (`LiquidGlassLayerFrame`).
@immutable
sealed class LiquidGlassSettings {
  const LiquidGlassSettings._();

  /// iOS 27 regular glass (`Glass.regular`: toolbars, tab bars, `.glass`
  /// buttons): the 20 pt / 60 pt bevel fitted to small shapes, iOS's blur
  /// and fill for the slider position, the regular face, and, where
  /// [castsShadow], the shadow iOS 27 casts under regular glass, each worn
  /// at the shape's short side. The default of every layer.
  const factory LiquidGlassSettings.ios27Regular({bool castsShadow}) =
      LiquidGlassIos27Settings._regular;

  /// iOS 27 `Glass.clear`: the full 20 pt / 60 pt bevel on glass from 93
  /// points on its short side, narrowing with smaller glass, the clear blur
  /// (none at slider 0), the clear face, and no shadow.
  const factory LiquidGlassSettings.ios27Clear() =
      LiquidGlassIos27Settings._clear;

  /// The selection lens iOS lifts out of a held tab bar or segmented
  /// control, [lift] of the way from rest (0) to fully lifted (1).
  ///
  /// As it lifts, its edge bends what lies under it toward the middle by
  /// 0.15 of its short side over a bevel of 0.1 of it, it pulls in its
  /// surroundings by up to 9 points over 36, and it parts colours at its
  /// rim by 1/19 of its short side, fading over 0.2 of it; a large lens
  /// rests clear. Every length is worn at the lens's short side, as the glass
  /// draws it. Its face is the held lens's; it casts no shadow, its ring and
  /// drop shadows being the widget's to draw.
  ///
  /// The renderer animates nothing: a widget writes [lift] every frame
  /// through `LiquidGlassLayer.live`.
  const factory LiquidGlassSettings.ios27Lens({required double lift}) =
      LiquidGlassIos27LensSettings._selection;

  /// A held switch's thumb, [lift] of the way lifted: it rests bending what
  /// lies under it by 50 points and blurred by 6, lifts clear, bending by
  /// 0.3 of its short side over a bevel of 0.18 of it, pulls in its
  /// surroundings as [LiquidGlassSettings.ios27Lens] does, parts no colours,
  /// and wears the small lens's face.
  const factory LiquidGlassSettings.ios27SwitchThumb({required double lift}) =
      LiquidGlassIos27LensSettings._switchThumb;

  /// A held slider's thumb, [lift] of the way lifted:
  /// [LiquidGlassSettings.ios27SwitchThumb] that pulls nothing in.
  const factory LiquidGlassSettings.ios27SliderThumb({required double lift}) =
      LiquidGlassIos27LensSettings._sliderThumb;

  /// The loupe iOS raises over a text field's caret, [open] of the way from
  /// closed (0) to open (1).
  ///
  /// It wears the glass of its open size, 85 points on its short side, at
  /// every size it grows through and every flex: its edge bends what lies
  /// under it straight in by 25.5 points over a bevel of 8.075, it parts
  /// colours at its rim by 1.02 points, fading over 11.475, and it blurs
  /// nothing. Its face lifts white by 3 % in the light appearance and black
  /// to 6 % in the dark one; it draws a ring shadow and casts no shadow of
  /// its own. Increase Contrast and Reduce Transparency leave it as it is
  /// but for the bevel, which Reduce Transparency takes away; Reduce Motion
  /// takes away the bevel and the parted colours
  /// (`LiquidGlassThemeData.reduceMotion`). The bend and the parting grow
  /// with [open], so a loupe that opens out of a caret's rect reads nothing
  /// from far beside it.
  ///
  /// Measured on the iOS 27.2 simulator.
  ///
  /// The renderer animates nothing: a widget writes [open] every frame
  /// through `LiquidGlassLayer.live`.
  const factory LiquidGlassSettings.ios27Loupe({required double open}) =
      LiquidGlassIos27LoupeSettings._;

  /// Glass of your own: [colorModel]'s face under these optics, which iOS 27
  /// does not draw unless the numbers happen to be its own.
  ///
  /// A [blur] left null blurs as [colorModel] does (the direct model as
  /// regular glass); a number blurs as `ImageFilter.blur` of that sigma and
  /// fills nothing. [shadows] are cast as given, at every size. The system
  /// state (appearance, contrast, slider, Reduce Transparency) still comes
  /// from the theme.
  const factory LiquidGlassSettings.custom({
    required LiquidGlassColorModel colorModel,
    double refractionHeight,
    double refractionAmount,
    bool refractionFitsShape,
    LiquidGlassLens lens,
    double? blur,
    List<LiquidGlassShadow> shadows,
  }) = LiquidGlassCustomSettings._;
}

/// iOS 27 regular or clear glass ([LiquidGlassSettings.ios27Regular],
/// [LiquidGlassSettings.ios27Clear]).
final class LiquidGlassIos27Settings extends LiquidGlassSettings {
  const LiquidGlassIos27Settings._regular({this.castsShadow = true})
    : clear = false,
      super._();

  const LiquidGlassIos27Settings._clear()
    : clear = true,
      castsShadow = false,
      super._();

  /// Whether this is `Glass.clear`.
  final bool clear;

  /// Whether every shape casts the shadow iOS 27 casts under regular glass:
  /// a faint contact shadow up to 64 points on the shorter side, the full one
  /// from 160. Clear glass casts none.
  final bool castsShadow;

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassIos27Settings &&
      other.clear == clear &&
      other.castsShadow == castsShadow;

  @override
  int get hashCode => Object.hash(LiquidGlassIos27Settings, clear, castsShadow);

  @override
  String toString() => clear
      ? 'LiquidGlassSettings.ios27Clear()'
      : 'LiquidGlassSettings.ios27Regular('
            '${castsShadow ? '' : 'castsShadow: false'})';
}

/// One of the lenses iOS lifts out of a held control
/// ([LiquidGlassSettings.ios27Lens], [LiquidGlassSettings.ios27SwitchThumb],
/// [LiquidGlassSettings.ios27SliderThumb]): a closed set.
final class LiquidGlassIos27LensSettings extends LiquidGlassSettings {
  const LiquidGlassIos27LensSettings._selection({required this.lift})
    : small = false,
      pulls = true,
      super._();

  const LiquidGlassIos27LensSettings._switchThumb({required this.lift})
    : small = true,
      pulls = true,
      super._();

  const LiquidGlassIos27LensSettings._sliderThumb({required this.lift})
    : small = true,
      pulls = false,
      super._();

  /// How far the lens is lifted, from 0 at rest to 1, drawn past either end
  /// as that end.
  final double lift;

  /// Whether the lens is a switch's or a slider's thumb.
  final bool small;

  /// Whether the lens pulls in its surroundings as it lifts.
  final bool pulls;

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassIos27LensSettings &&
      other.lift == lift &&
      other.small == small &&
      other.pulls == pulls;

  @override
  int get hashCode =>
      Object.hash(LiquidGlassIos27LensSettings, lift, small, pulls);

  @override
  String toString() {
    final name = !small
        ? 'ios27Lens'
        : pulls
        ? 'ios27SwitchThumb'
        : 'ios27SliderThumb';
    return 'LiquidGlassSettings.$name(lift: $lift)';
  }
}

/// The loupe iOS raises over a text field's caret
/// ([LiquidGlassSettings.ios27Loupe]).
final class LiquidGlassIos27LoupeSettings extends LiquidGlassSettings {
  const LiquidGlassIos27LoupeSettings._({required this.open}) : super._();

  /// How far the loupe is open, from 0 closed to 1, drawn past either end
  /// as that end.
  final double open;

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassIos27LoupeSettings && other.open == open;

  @override
  int get hashCode => Object.hash(LiquidGlassIos27LoupeSettings, open);

  @override
  String toString() => 'LiquidGlassSettings.ios27Loupe(open: $open)';
}

/// Glass of your own ([LiquidGlassSettings.custom]).
final class LiquidGlassCustomSettings extends LiquidGlassSettings {
  const LiquidGlassCustomSettings._({
    required this.colorModel,
    this.refractionHeight = 20,
    this.refractionAmount = 60,
    this.refractionFitsShape = true,
    this.lens = LiquidGlassLens.none,
    this.blur,
    this.shadows = const [],
  }) : super._();

  /// The face and rim of the glass, and its blur where [blur] is null.
  final LiquidGlassColorModel colorModel;

  /// Width of the refracting bevel in logical pixels, measured inward from
  /// the silhouette.
  ///
  /// Glass is modeled as a flat face with a rounded bevel of this width.
  /// Only the bevel refracts; the face beyond it shows the backdrop
  /// undisplaced. Apple calls this the refraction height; iOS 27 glass
  /// measures `20`, Apple's text loupe `8.075`. See [refractionFitsShape] for
  /// how small shapes limit it.
  final double refractionHeight;

  /// How far inside the silhouette, in logical pixels, the outermost pixel
  /// of the glass samples the backdrop.
  ///
  /// The displacement falls off across the bevel as a quarter circle,
  /// `refractionAmount * (1 - sqrt(1 - x * x))` with `x` going from `1` at
  /// the silhouette to `0` at [refractionHeight], so the bevel joins the
  /// face without a crease. The ratio to [refractionHeight] sets how
  /// rod-like the rim reads: above `1`, content near the rim is mirrored.
  /// iOS 27 glass measures `60`, Apple's text loupe `25.5`. `0` disables
  /// refraction.
  final double refractionAmount;

  /// Whether small shapes shrink the bevel to fit.
  ///
  /// When `true`, as on iOS 27 regular glass, the bevel is at most a quarter
  /// of the shape's short side and the rim samples no deeper than the shape's
  /// center line, and glass more than 64 logical pixels across also bends the
  /// backdrop partly toward its center near its corners. When `false`, as on
  /// iOS 27 clear glass, the bevel is at most 0.36 of the short side and the
  /// rim samples up to 0.65 of it inside. iOS 27 glass measures these on
  /// both kinds (a 70 pt shape: regular bevel 17.5 and depth 35, clear bevel
  /// 20 at most and depth 45.5). Shapes of a `LiquidGlassBlendGroup` share
  /// one lens, sized by the smallest of them.
  final bool refractionFitsShape;

  /// What the glass does as a lens to what lies under it: its pull, shrink,
  /// colour parting and dispersion, about the middle of the layer's glass.
  final LiquidGlassLens lens;

  /// How far the glass blurs what it shows, as the sigma of a Gaussian in
  /// logical pixels, or null for [colorModel]'s blur and fill, which follow
  /// the slider, the size of the glass and the display. A number blurs the
  /// whole face as `ImageFilter.blur` of that sigma draws on Impeller and
  /// fills nothing; `0` does not blur.
  final double? blur;

  /// The shadows every shape of the layer casts.
  final List<LiquidGlassShadow> shadows;

  /// A copy with the given values replaced. A [blur] given replaces this
  /// one; glass that blurs as its face does is made anew.
  LiquidGlassCustomSettings copyWith({
    LiquidGlassColorModel? colorModel,
    double? refractionHeight,
    double? refractionAmount,
    bool? refractionFitsShape,
    LiquidGlassLens? lens,
    double? blur,
    List<LiquidGlassShadow>? shadows,
  }) => LiquidGlassCustomSettings._(
    colorModel: colorModel ?? this.colorModel,
    refractionHeight: refractionHeight ?? this.refractionHeight,
    refractionAmount: refractionAmount ?? this.refractionAmount,
    refractionFitsShape: refractionFitsShape ?? this.refractionFitsShape,
    lens: lens ?? this.lens,
    blur: blur ?? this.blur,
    shadows: shadows ?? this.shadows,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LiquidGlassCustomSettings &&
          other.colorModel == colorModel &&
          other.refractionHeight == refractionHeight &&
          other.refractionAmount == refractionAmount &&
          other.refractionFitsShape == refractionFitsShape &&
          other.lens == lens &&
          other.blur == blur &&
          listEquals(other.shadows, shadows);

  @override
  int get hashCode => Object.hash(
    colorModel,
    refractionHeight,
    refractionAmount,
    refractionFitsShape,
    lens,
    blur,
    Object.hashAll(shadows),
  );

  @override
  String toString() =>
      'LiquidGlassSettings.custom(colorModel: $colorModel, '
      'refractionHeight: $refractionHeight, '
      'refractionAmount: $refractionAmount, '
      'refractionFitsShape: $refractionFitsShape, lens: $lens, blur: $blur'
      '${shadows.isEmpty ? '' : ', shadows: $shadows'})';
}
