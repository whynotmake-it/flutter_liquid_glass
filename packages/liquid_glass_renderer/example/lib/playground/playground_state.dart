import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer_example/loupe/liquid_glass_loupe.dart';
import 'package:liquid_glass_renderer_example/playground/backdrops.dart';
import 'package:liquid_glass_renderer_example/playground/presets.dart';

/// The glass specimens shown on the stage.
enum StageScene {
  controls('Controls'),
  blend('Blend'),
  colors('Colors'),
  loupe('Loupe');

  const StageScene(this.label);

  final String label;

  bool get usesBlending => this == blend || this == colors;
}

/// The material every shape on the stage is rendered with: the glass of the
/// stage's layer, and the appearance and slider position of the theme it
/// draws under.
@immutable
class GlassMaterial {
  const GlassMaterial({
    required this.style,
    required this.brightness,
    required this.sliderPosition,
    required this.settings,
    this.edited = false,
  });

  /// The glass of [style], untouched.
  factory GlassMaterial.preset({
    required GlassStyle style,
    required Brightness brightness,
    double sliderPosition = 0,
  }) => GlassMaterial(
    style: style,
    brightness: brightness,
    sliderPosition: sliderPosition,
    settings: withTestFrost(style.settings),
  );

  final GlassStyle style;
  final Brightness brightness;

  /// Position of the iOS 27 Liquid Glass slider, `0` Clear to `1` Tinted.
  final double sliderPosition;

  /// The glass of the stage's layer.
  final LiquidGlassSettings settings;

  /// Whether the inspector changed [settings] from the preset.
  final bool edited;

  /// The slider position the stage's glass draws at: the loupe follows none.
  double get drawnSliderPosition => style.followsSlider ? sliderPosition : 0;

  /// [settings] as the inspector edits them: custom glass, an iOS preset's
  /// optics around its face.
  LiquidGlassCustomSettings get custom => asCustom(settings);

  GlassMaterial withStyle(GlassStyle value) => GlassMaterial.preset(
    style: value,
    brightness: brightness,
    sliderPosition: sliderPosition,
  );

  GlassMaterial withBrightness(Brightness value) => GlassMaterial(
    style: style,
    brightness: value,
    sliderPosition: sliderPosition,
    settings: settings,
    edited: edited,
  );

  GlassMaterial withSliderPosition(double value) => GlassMaterial(
    style: style,
    brightness: brightness,
    sliderPosition: value,
    settings: settings,
    edited: edited,
  );

  GlassMaterial withSettings(LiquidGlassSettings value) => GlassMaterial(
    style: style,
    brightness: brightness,
    sliderPosition: sliderPosition,
    settings: value,
    edited: true,
  );

  GlassMaterial withColorModel(LiquidGlassColorModel model) =>
      withSettings(custom.copyWith(colorModel: model));

  GlassMaterial reset() => GlassMaterial.preset(
    style: style,
    brightness: brightness,
    sliderPosition: sliderPosition,
  );
}

/// [settings] as custom glass: an iOS 27 kind's optics around its face, or
/// custom glass as it is.
LiquidGlassCustomSettings asCustom(LiquidGlassSettings settings) =>
    switch (settings) {
      final LiquidGlassCustomSettings custom => custom,
      LiquidGlassIos27Settings(:final clear) => asCustom(
        LiquidGlassSettings.custom(
          colorModel: clear
              ? const LiquidGlassColorModel.ios27Clear()
              : const LiquidGlassColorModel.ios27Regular(),
          refractionFitsShape: !clear,
        ),
      ),
      LiquidGlassIos27LensSettings() => asCustom(
        const LiquidGlassSettings.custom(
          colorModel: LiquidGlassColorModel.ios27Lens(),
        ),
      ),
      LiquidGlassIos27LoupeSettings() => asCustom(
        const LiquidGlassSettings.custom(
          colorModel: LiquidGlassColorModel.ios27Clear(),
          refractionHeight: 8.075,
          refractionAmount: 25.5,
          refractionFitsShape: false,
          lens: LiquidGlassLens(aberration: 1.02, aberrationDepth: 11.475),
          blur: 0,
        ),
      ),
    };

/// Everything the playground can change, split into independent notifiers so
/// that each part of the UI only rebuilds for the values it shows.
class PlaygroundState {
  PlaygroundState({Brightness? brightness})
    : material = ValueNotifier(
        GlassMaterial.preset(
          style: GlassStyle.regular,
          brightness: brightness ?? Brightness.light,
        ),
      );

  final ValueNotifier<GlassMaterial> material;

  late final SelectedValue<GlassStyle> style = material.select(
    (material) => material.style,
  );

  /// Whether the stage draws fake glass, a blurred backdrop under a painted
  /// surface ([LiquidGlassFallback.always]).
  final fake = ValueNotifier<bool>(false);

  final scene = ValueNotifier<StageScene>(StageScene.controls);

  final backdrop = ValueNotifier<Backdrop>(
    _useTestBackground ? Backdrop.grid : Backdrop.photos,
  );

  /// How much the loupes enlarge the backdrop. The iOS 27 text loupe
  /// measures 1.25.
  final loupeScale = ValueNotifier<double>(1.25);

  /// Connects the loupes to the backdrop they magnify.
  final loupeLink = LiquidGlassLoupeLink();

  /// The iOS 27 text loupe, floating above the point it shows, and a round
  /// magnifier centered on its point.
  final loupes = [
    LoupeSpec(
      size: const Size(116, 86),
      offset: const Offset(-40, -70),
      focalPointOffset: const Offset(0, 75),
    ),
    LoupeSpec(
      size: const Size.square(150),
      offset: const Offset(70, 80),
      shape: const LiquidOval(),
    ),
  ];

  /// Distance in logical pixels at which grouped shapes start to merge.
  final blend = ValueNotifier<double>(24);

  void dispose() {
    style.dispose();
    material.dispose();
    fake.dispose();
    scene.dispose();
    backdrop.dispose();
    blend.dispose();
    loupeScale.dispose();
    for (final loupe in loupes) {
      loupe.offset.dispose();
    }
  }
}

/// A draggable loupe on the stage.
class LoupeSpec {
  LoupeSpec({
    required this.size,
    required Offset offset,
    this.shape,
    this.focalPointOffset = Offset.zero,
  }) : offset = ValueNotifier(offset);

  final Size size;

  /// The lens shape, or `null` for the loupe's default capsule.
  final LiquidShape? shape;

  /// Offset from the lens center to the point it magnifies.
  final Offset focalPointOffset;

  /// Offset of the lens center from the center of the stage.
  final ValueNotifier<Offset> offset;
}

/// A value derived from another listenable that only notifies when the
/// derived value changes.
class SelectedValue<T> extends ValueNotifier<T> {
  SelectedValue(this._source, this._selector)
    : super(_selector(_source.value)) {
    _source.addListener(_update);
  }

  final ValueListenable<Object?> _source;
  final T Function(Object? value) _selector;

  void _update() => value = _selector(_source.value);

  @override
  void dispose() {
    _source.removeListener(_update);
    super.dispose();
  }
}

extension SelectValueListenable<S> on ValueListenable<S> {
  /// Listens to the part of this value picked by [selector]. Dispose the
  /// result when done.
  SelectedValue<T> select<T>(T Function(S value) selector) =>
      SelectedValue(this, (value) => selector(value as S));
}

/// Replaces the blur of [settings] in deterministic harness runs.
LiquidGlassSettings withTestFrost(LiquidGlassSettings settings) =>
    _useTestBackground
    ? asCustom(settings).copyWith(blur: _testBlur.toDouble())
    : settings;

/// Deterministic grid backdrop and frost for screenshots and harness runs.
const _useTestBackground = bool.fromEnvironment(
  'LIQUID_GLASS_EXAMPLE_TEST_BACKGROUND',
);
const _testBlur = int.fromEnvironment('LIQUID_GLASS_EXAMPLE_TEST_BLUR');
