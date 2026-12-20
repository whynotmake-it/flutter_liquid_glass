import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

enum GalleryRenderer(final String title) {
  liquid('Liquid'),
  fake('Fake'),
  flat('Flat');

  GlassRenderer get renderer => switch (this) {
    liquid => const LiquidGlassRenderer(),
    fake => const FakeGlassRenderer(),
    flat => const FlatGlassRenderer(),
  };
}

enum GalleryAccent(final String title, final Color color) {
  blue('Blue', GlassColors.systemBlue),
  purple(
    'Purple',
    GlassDynamicColor.withBrightness(
      color: Color(0xFFAF52DE),
      darkColor: Color(0xFFBF5AF2),
    ),
  ),
  pink(
    'Pink',
    GlassDynamicColor.withBrightness(
      color: Color(0xFFFF2D55),
      darkColor: Color(0xFFFF375F),
    ),
  ),
  orange('Orange', GlassColors.systemOrange),
  green('Green', GlassColors.systemGreen),
  teal(
    'Teal',
    GlassDynamicColor.withBrightness(
      color: Color(0xFF00C3D0),
      darkColor: Color(0xFF00D2E0),
    ),
  );

  /// The light color, for what reads a color outside the glass theme.
  Color get light => switch (color) {
    GlassDynamicColor(:final color) => color,
    _ => color,
  };
}

/// Where the gallery's tab scaffold stands its tabs.
enum GalleryTabLayout(final String title, final GlassTabLayoutPolicy policy) {
  automatic('Automatic', GlassTabLayoutPolicy.automatic()),
  desktop('Desktop', GlassTabLayoutPolicy.desktop()),
}

/// What the gallery tells its layouts the window is, over what the device
/// reports, so each layout can be tried on any device.
enum GalleryPose(final String title) {
  device('As the device reports'),
  duoColumn('iPhone Duo with its column'),
  halfOpen('Half open as a book'),
  iPadWindow('iPad window'),
  desktopWindow('Desktop window'),
}

@immutable
class const GallerySettings({
  final GalleryRenderer renderer = GalleryRenderer.liquid,

  /// Null follows the platform.
  final Brightness? brightness,
  final GalleryAccent accent = GalleryAccent.blue,
  final bool reduceTransparency = false,
  final bool showBorders = false,
  final bool crossFade = false,

  /// The Liquid Glass slider's position, or null to follow the system's.
  final double? glassTint,

  /// Whether the frames a second and the time of a frame show over the app.
  final bool frameMeter = false,
  final GalleryTabLayout tabLayout = GalleryTabLayout.automatic,
  final GalleryPose pose = GalleryPose.device,
}) {
  GallerySettings copyWith({
    GalleryRenderer? renderer,
    Brightness? Function()? brightness,
    GalleryAccent? accent,
    bool? reduceTransparency,
    bool? showBorders,
    bool? crossFade,
    double? Function()? glassTint,
    bool? frameMeter,
    GalleryTabLayout? tabLayout,
    GalleryPose? pose,
  }) => GallerySettings(
    renderer: renderer ?? this.renderer,
    brightness: brightness == null ? this.brightness : brightness(),
    accent: accent ?? this.accent,
    reduceTransparency: reduceTransparency ?? this.reduceTransparency,
    showBorders: showBorders ?? this.showBorders,
    crossFade: crossFade ?? this.crossFade,
    glassTint: glassTint == null ? this.glassTint : glassTint(),
    frameMeter: frameMeter ?? this.frameMeter,
    tabLayout: tabLayout ?? this.tabLayout,
    pose: pose ?? this.pose,
  );
}

class const GallerySettingsScope({
  required ValueNotifier<GallerySettings> super.notifier,
  required super.child,
  super.key,
}) extends InheritedNotifier<ValueNotifier<GallerySettings>> {
  static ValueNotifier<GallerySettings> of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<GallerySettingsScope>()!
      .notifier!;

  static void update(
    BuildContext context,
    GallerySettings Function(GallerySettings settings) change,
  ) {
    final notifier = context
        .getInheritedWidgetOfExactType<GallerySettingsScope>()!
        .notifier!;
    notifier.value = change(notifier.value);
  }
}
