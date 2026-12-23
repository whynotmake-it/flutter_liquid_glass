import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer_example/loupe/liquid_glass_loupe.dart';

/// The glass styles the playground starts from.
///
/// Each style is one glass, the [LiquidGlassSettings] of the stage's layer:
/// iOS 27 regular or clear glass, or the loupe's glass of its own. The
/// appearance and the slider come from the theme around the stage.
enum GlassStyle {
  regular('Regular'),
  clear('Clear'),
  loupe('Loupe');

  const GlassStyle(this.label);

  final String label;

  /// Whether the glass follows the Liquid Glass slider: the loupe does not.
  bool get followsSlider => this != loupe;

  /// The glass of the style.
  LiquidGlassSettings get settings => switch (this) {
    regular => const LiquidGlassSettings.ios27Regular(),
    clear => const LiquidGlassSettings.ios27Clear(),
    loupe => loupeSettings,
  };
}

/// The glass of the iOS 27 text loupe: a clear, unfrosted lens with a narrow
/// bevel.
const loupeSettings = LiquidGlassLoupe.defaultSettings;
