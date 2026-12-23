import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import '../shared.dart';

const nativeFaceKey = ValueKey('face');
const nativeFaceView = Size(260, 190);

/// How far a channel of the face glass draws may stand from the native one.
const nativeFaceTolerance = 2;

/// The red, green and blue at the centre of the [nativeFaceKey] boundary.
Future<List<int>> nativeFaceCentre(WidgetTester tester) async {
  final image = await boundaryImage(tester, find.byKey(nativeFaceKey));
  final (:r, :g, :b, a: _) = image.rgbaAt(image.width ~/ 2, image.height ~/ 2);
  return [r, g, b];
}

/// The red, green and blue levels, 0 to 255, of [color].
List<int> nativeFaceLevels(Color color) => [
  (color.r * 255).round(),
  (color.g * 255).round(),
  (color.b * 255).round(),
];

/// The most a channel of the [drawn] levels stands from [native]'s.
int nativeFaceMiss(List<int> drawn, Color native) {
  final wanted = nativeFaceLevels(native);
  var miss = 0;
  for (var channel = 0; channel < 3; channel++) {
    final channelMiss = (drawn[channel] - wanted[channel]).abs();
    if (channelMiss > miss) miss = channelMiss;
  }
  return miss;
}

/// One case of [nativeFaceCases] and the [drawn] levels of its face, as a
/// test reports a miss.
String nativeFaceReport(NativeFaceCase face, List<int> drawn) {
  final (brightness, size, slider, page, native, tint) = face;
  return '${brightness?.name ?? 'clear'} ${size.height} pt at slider '
      '$slider over $page under $tint: drew $drawn, '
      'native ${nativeFaceLevels(native)}';
}

/// The native face [nativeFaces] holds for these values.
Color nativeFaceOf(
  Brightness brightness,
  Size size,
  double slider,
  Color page,
) => nativeFaces
    .singleWhere(
      (face) =>
          face.$1 == brightness &&
          face.$2 == size &&
          face.$3 == slider &&
          face.$4 == page,
    )
    .$5;

// The face of native iOS 27 glass at its center over a plain color:
// captures of `glassEffect` and `.buttonStyle(.glass)` on the iOS 27
// simulator for dark glass, and on an iPhone 16 Pro, whose slider is at 0.1,
// for light glass over anything but black (the simulator caps the luminance
// of light glass).
const nativePanel = Size(210, 150);
const nativeToolbar = Size(224, 94);
const nativeControl = Size(148, 63);
const nativeFaces = <(Brightness, Size, double, Color, Color)>[
  (Brightness.dark, nativePanel, 0, Color(0xFF000000), Color(0xFF202020)),
  (Brightness.dark, nativePanel, 0, Color(0xFF333333), Color(0xFF494949)),
  (Brightness.dark, nativePanel, 0, Color(0xFF737373), Color(0xFF747474)),
  (Brightness.dark, nativePanel, 0, Color(0xFF999999), Color(0xFF858585)),
  (Brightness.dark, nativePanel, 0, Color(0xFFDDDDDD), Color(0xFF939393)),
  (Brightness.dark, nativePanel, 0, Color(0xFFFFFFFF), Color(0xFF929292)),
  (Brightness.dark, nativePanel, 0, Color(0xFFEF4444), Color(0xFFFE4747)),
  (Brightness.dark, nativePanel, 0, Color(0xFF22C55E), Color(0xFF12AE4B)),
  (Brightness.dark, nativePanel, 0, Color(0xFF3B82F6), Color(0xFF367FF6)),
  (Brightness.dark, nativePanel, 0.5, Color(0xFFFFFFFF), Color(0xFF797979)),
  (Brightness.dark, nativePanel, 0.5, Color(0xFF737373), Color(0xFF6F6F6F)),
  (Brightness.dark, nativePanel, 0.5, Color(0xFFEF4444), Color(0xFFF44444)),
  (Brightness.dark, nativePanel, 1, Color(0xFFFFFFFF), Color(0xFF555555)),
  (Brightness.dark, nativePanel, 1, Color(0xFF737373), Color(0xFF494949)),
  (Brightness.dark, nativePanel, 1, Color(0xFF3B82F6), Color(0xFF264F92)),
  (Brightness.dark, nativeToolbar, 0, Color(0xFFFFFFFF), Color(0xFF9C9C9C)),
  (Brightness.dark, nativeToolbar, 0.5, Color(0xFFFFFFFF), Color(0xFF898989)),
  (Brightness.dark, nativeToolbar, 1, Color(0xFFFFFFFF), Color(0xFF575757)),
  (Brightness.dark, nativeControl, 0, Color(0xFFFFFFFF), Color(0xFFB9B9B9)),
  (Brightness.dark, nativeControl, 0.5, Color(0xFFFFFFFF), Color(0xFFB9B9B9)),
  (Brightness.dark, nativeControl, 1, Color(0xFFFFFFFF), Color(0xFF6C6C6C)),
  (Brightness.light, nativePanel, 0.1, Color(0xFF000000), Color(0xFF6E6E6E)),
  (Brightness.light, nativePanel, 0.1, Color(0xFF333333), Color(0xFF8F8F8F)),
  (Brightness.light, nativePanel, 0.1, Color(0xFF737373), Color(0xFFB8B8B8)),
  (Brightness.light, nativePanel, 0.1, Color(0xFF999999), Color(0xFFD0D0D0)),
  (Brightness.light, nativePanel, 0.1, Color(0xFFDDDDDD), Color(0xFFF5F5F5)),
  (Brightness.light, nativePanel, 0.1, Color(0xFFFFFFFF), Color(0xFFFFFFFF)),
  (Brightness.light, nativePanel, 0.1, Color(0xFFEF4444), Color(0xFFFF8888)),
  (Brightness.light, nativePanel, 0.1, Color(0xFF22C55E), Color(0xFF45FF8B)),
  (Brightness.light, nativePanel, 0.1, Color(0xFF3B82F6), Color(0xFF73C6FF)),
  (Brightness.light, nativeControl, 0, Color(0xFF000000), Color(0xFF666666)),
  (Brightness.light, nativeControl, 0.5, Color(0xFF000000), Color(0xFF858585)),
  (Brightness.light, nativeControl, 1, Color(0xFF000000), Color(0xFFB3B3B3)),
];

// The same under a tint, on the simulator: `.tint(#007AFF)` at full and at
// 40 % opacity on a regular panel, and at full opacity on a clear one, where
// both appearances draw alike.
const nativeBlue = Color(0xFF007AFF);
const nativeBlue40 = Color(0x66007AFF);
const nativeTintedFaces = <(Brightness?, Color, Color, Color)>[
  (Brightness.light, nativeBlue, Color(0xFF000000), Color(0xFF0057C2)),
  (Brightness.light, nativeBlue, Color(0xFF737373), Color(0xFF0069E1)),
  (Brightness.light, nativeBlue, Color(0xFFFFFFFF), Color(0xFF007AFF)),
  (Brightness.light, nativeBlue, Color(0xFFEF4444), Color(0xFF0063D7)),
  (Brightness.light, nativeBlue40, Color(0xFF000000), Color(0xFF3E618C)),
  (Brightness.light, nativeBlue40, Color(0xFF333333), Color(0xFF5278A5)),
  (Brightness.light, nativeBlue40, Color(0xFF737373), Color(0xFF6B95C5)),
  (Brightness.light, nativeBlue40, Color(0xFF3B82F6), Color(0xFF419DF3)),
  (Brightness.light, nativeBlue40, Color(0xFFEF4444), Color(0xFF9975A3)),
  (Brightness.light, nativeBlue40, Color(0xFFF97316), Color(0xFF998E7D)),
  (Brightness.dark, nativeBlue, Color(0xFF000000), Color(0xFF0079FF)),
  (Brightness.dark, nativeBlue, Color(0xFF737373), Color(0xFF1081FC)),
  (Brightness.dark, nativeBlue, Color(0xFFFFFFFF), Color(0xFF1684FB)),
  (Brightness.dark, nativeBlue, Color(0xFFF97316), Color(0xFF1282FC)),
  (Brightness.dark, nativeBlue40, Color(0xFF000000), Color(0xFF134479)),
  (Brightness.dark, nativeBlue40, Color(0xFF333333), Color(0xFF2F5E91)),
  (Brightness.dark, nativeBlue40, Color(0xFF737373), Color(0xFF4C7AAB)),
  (Brightness.dark, nativeBlue40, Color(0xFFFFFFFF), Color(0xFF618DBC)),
  (Brightness.dark, nativeBlue40, Color(0xFF3B82F6), Color(0xFF2780F9)),
  (Brightness.dark, nativeBlue40, Color(0xFFEF4444), Color(0xFF9E5E90)),
  (Brightness.dark, nativeBlue40, Color(0xFFF97316), Color(0xFF96736C)),
  (null, nativeBlue, Color(0xFF000000), Color(0xFF0047A6)),
  (null, nativeBlue, Color(0xFF737373), Color(0xFF0060D2)),
  (null, nativeBlue, Color(0xFFDDDDDD), Color(0xFF0077FA)),
  (null, nativeBlue, Color(0xFFEF4444), Color(0xFF005DCC)),
];

/// A case of [nativeFaceCases]: brightness (null for clear glass), size,
/// slider, page, the native face and the tint.
typedef NativeFaceCase = (Brightness?, Size, double, Color, Color, Color?);

/// Every case of [nativeFaces] and of [nativeTintedFaces], the tinted
/// ones on a panel at slider 0.
final nativeFaceCases = <NativeFaceCase>[
  for (final (brightness, size, slider, page, native) in nativeFaces)
    (brightness, size, slider, page, native, null),
  for (final (brightness, tint, page, native) in nativeTintedFaces)
    (brightness, nativePanel, 0.0, page, native, tint),
];

Widget nativeFaceScene(
  Brightness? brightness,
  Size size,
  double slider,
  Color page, {
  Color? tint,
  bool solid = true,
}) => nativeFaceGlass(
  brightness == null
      ? GlassOptics.ios27Clear(sliderPosition: slider)
      : GlassOptics.ios27Regular(
          sliderPosition: slider,
        ),
  switch ((brightness, tint)) {
    (null, null) => const GlassAppearance(
      colorModel: Ios27ClearLook(
        brightness: Brightness.light,
      ),
    ),
    (null, final tint?) => GlassAppearance(
      colorModel: const Ios27ClearLook(
        brightness: Brightness.light,
      ),
      tint: tint,
    ),
    (final brightness?, null) => GlassAppearance(
      colorModel: Ios27RegularLook(
        brightness: brightness,
      ),
    ),
    (final brightness?, final tint?) => GlassAppearance(
      colorModel: Ios27RegularLook(
        brightness: brightness,
      ),
      tint: tint,
    ),
  },
  size,
  page,
  solid: solid,
);

/// Glass of [size] in [appearance] centred over [page]: over a solid
/// backdrop of the page where [solid], else reading what lies under it.
Widget nativeFaceGlass(
  GlassOptics settings,
  GlassAppearance appearance,
  Size size,
  Color page, {
  bool solid = true,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: RepaintBoundary(
    key: nativeFaceKey,
    child: ColoredBox(
      color: page,
      child: Center(
        child: RawGlassLayer(
          settings: settings,
          // Painted without a backdrop filter, so flutter_tester draws
          // every render in this process, not only the first.
          backdrop: solid
              ? LiquidGlassBackdrop.solid(page)
              : const LiquidGlassBackdrop.read(),
          child: RawGlass(
            shape: const LiquidRoundedSuperellipse(radius: 30),
            appearance: appearance,
            child: SizedBox.fromSize(size: size),
          ),
        ),
      ),
    ),
  ),
);
