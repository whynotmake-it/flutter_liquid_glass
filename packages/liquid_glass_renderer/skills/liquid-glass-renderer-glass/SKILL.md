---
name: liquid-glass-renderer-glass
description: >-
  Use when adding, styling, moving or debugging glass drawn with the
  liquid_glass_renderer package (LiquidGlassLayer, LiquidGlass,
  LiquidGlassBlendGroup, LiquidGlassSettings, LiquidGlassTheme), or when
  glass draws as fake glass.
---

# Glass with liquid_glass_renderer

The renderer never animates. Motion belongs to the app or to a widget library
on top, such as `apple_liquid_glass`.

## Setup

- Full glass needs Impeller and Flutter GPU. Turn Flutter GPU on in the app,
  as `flutter run --enable-flutter-gpu` does for one run:
  - iOS and macOS: `<key>FLTEnableFlutterGPU</key><true/>` in
    `Runner/Info.plist`.
  - Android: a `meta-data` named
    `io.flutter.embedding.android.EnableFlutterGPU` with value `true` inside
    `<application>` of `AndroidManifest.xml`.
  - Windows: `project.set_enable_flutter_gpu(true);` in
    `windows/runner/main.cpp`.
  - Linux: `fl_dart_project_set_enable_flutter_gpu(project, TRUE);` in
    `linux/runner/my_application.cc`.
- Without Flutter GPU, on Skia or on the web, every layer draws fake glass and
  nothing throws. When glass looks flat, check what `precacheLiquidGlass()`
  returns.
- To draw full glass from the first frame, call `await precacheLiquidGlass()`
  before `runApp`. `warmUp: true` also creates the GPU pipelines in one
  offscreen frame per launch.

## Rules

- Glass shows what is painted behind it. Put the content and the glass in a
  `Stack`, the content first.
- A glass's `child` paints on top of the glass, clipped to the shape, and is
  never refracted. Content that should show through the glass goes under it.
- A layer is one glass. Its `settings` are the whole glass. A shape picks only
  its outline and its `tint`. Glass of another kind, such as clear next to
  regular, goes on a layer of its own.
- Put sibling shapes in one layer, which pays its per-layer work once. Keep
  layers no larger than their glass.
- The iOS 27 kinds (`LiquidGlassSettings.ios27Regular()`, `ios27Clear()` and
  the lifted lenses) take no numbers. For your own refraction, blur or
  shadows, use `LiquidGlassSettings.custom(colorModel: ...)`.
- The nearest `LiquidGlassTheme` gives the appearance, Increase Contrast, the
  Liquid Glass slider, Reduce Transparency and the fake-glass policy. Without
  a theme, the appearance and contrast follow `MediaQuery`. Flutter reports
  neither the slider nor Reduce Transparency, so pass them once, above the
  glass, with
  `LiquidGlassTheme.merge(sliderPosition: ..., reduceTransparency: ...)`.
- The shapes are `LiquidRoundedSuperellipse` (also `.capsule`, and `.vertical`
  with a top and a bottom radius), `LiquidOval` and `LiquidRoundedRectangle`.
  No shape takes a radius per corner.
- Any other closed outline is a field. Give `LiquidGlassLayer` a
  `field: LiquidGlassField.fromPath(path)` and one `LiquidGlass` whose box
  holds the path, as the star example below does. Use a field only where no
  shape or blend group draws the body.
  - The path is in the layer's coordinates, not the shape's.
  - The shape under the field still gives the look, the tint, the bounds and
    the clip of its `child`. Clip the content to the path yourself with a
    `ClipPath`.
  - A layer shades one field, so each custom body needs a layer of its own.
  - Compute the field when the path changes and keep it in a `State`, not in
    `build`: a 300 by 200 body takes about 6 ms in a debug build at the
    default `step` of 2. For an outline that moves every frame, use a coarser
    `step`, or fill `LiquidGlassField(samples: ...)` from your own description
    of the body.
- Shapes blend only inside a `LiquidGlassBlendGroup`, and every `LiquidGlass`
  inside one blends. Where more than 16 shapes blend or sit within a few
  pixels of each other, the extra ones are not drawn.
- A layer shades at most three looks exactly. A look is a size between 64 and
  160 points with a grey or a colored tint. Glass past three draws with the
  nearest look, and debug builds say so. Give such glass a layer of its own.
- Glass that moves every frame is `LiquidGlass.live(frame: ...)` on a
  `ValueListenable<LiquidGlassShapeFrame>`. Never rebuild the tree each frame
  to move glass.
- A touch glow is the frame's `glow`, a `LiquidGlassGlow` in the shape's own
  space, from its top left corner.
- Fake glass leaves out refraction and the lens. It is not cheaper than full
  glass. The theme's `fallback` says where it draws. The default,
  `LiquidGlassFallback.whereWeak`, also draws it on GPUs that draw full glass
  slowly. Pass `whereUnavailable` to keep full glass there, or `always` for
  fake glass everywhere.
- Frost a panel with `LiquidGlassBackdropFilter`, not Flutter's
  `BackdropFilter`. It draws from a copy too when the composer is installed
  (see the `liquid-glass-renderer-performance` skill).
- In a shader of your own (`LiquidGlassFilterEffect.shader`), do math in
  pixels at `highp`. On some mobile GPUs `mediump` is a 16-bit float with a
  largest value of 65504. A distance of more than about 256 pixels, squared,
  overflows there, and `flutter test` never shows it.
- In an app on `apple_liquid_glass`, build glass from that package's widgets
  and `GlassSurface`, which follow the renderer the app picks. A
  `LiquidGlassLayer` does not.

## Testing glass

- Run tests that draw glass with
  `flutter test --enable-impeller --enable-flutter-gpu`. Without the flags
  every layer draws fake glass, and nothing fails until a golden differs.
- A golden of glass differs between machines. Render and compare it on one OS
  version and GPU, such as one CI image.
- `flutter test` draws with the software backend of flutter_tester, not with a
  device's GPU. Look at glass on a device of each backend the app ships: Metal
  on Apple platforms, Vulkan or OpenGL ES on Android.

## Examples

A glass pill over content. Every sample here imports Flutter's widgets and the
main library:

```dart
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

class GlassPill extends StatelessWidget {
  const GlassPill({required this.content, super.key});

  final Widget content;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: content),
        const Center(
          child: LiquidGlassLayer(
            child: LiquidGlass(
              shape: LiquidRoundedSuperellipse(radius: 28),
              child: SizedBox(width: 220, height: 56),
            ),
          ),
        ),
      ],
    );
  }
}
```

Two shapes that blend into one, on clear glass in the dark appearance:

```dart
Widget clearToolbar() => LiquidGlassTheme.merge(
  brightness: Brightness.dark,
  child: const LiquidGlassLayer(
    settings: LiquidGlassSettings.ios27Clear(),
    child: LiquidGlassBlendGroup(
      blend: 24,
      child: Row(
        children: [
          LiquidGlass(
            shape: LiquidOval(),
            child: SizedBox.square(dimension: 56),
          ),
          SizedBox(width: 8),
          LiquidGlass(
            shape: LiquidRoundedSuperellipse(radius: 28),
            child: SizedBox(width: 180, height: 56),
          ),
        ],
      ),
    ),
  ),
);
```

Glass of your own:

```dart
const customGlass = LiquidGlassLayer(
  settings: LiquidGlassSettings.custom(
    colorModel: LiquidGlassColorModel.direct(contourStrength: 0.08),
    refractionHeight: 8,
    refractionAmount: 34.5,
    lens: LiquidGlassLens(dispersion: -0.06),
    blur: 0,
    shadows: [
      LiquidGlassShadow(
        color: Color(0x24000000),
        offset: Offset(0, 6),
        blurRadius: 20,
      ),
    ],
  ),
  child: LiquidGlass(
    shape: LiquidRoundedRectangle(radius: 43),
    child: SizedBox(width: 116, height: 86),
  ),
);
```

A shape that glows where the finger is, with no rebuild per frame:

```dart
class GlowingButton extends StatefulWidget {
  const GlowingButton({super.key});

  @override
  State<GlowingButton> createState() => _GlowingButtonState();
}

class _GlowingButtonState extends State<GlowingButton> {
  static const _shape = LiquidRoundedSuperellipse(radius: 28);

  final _frame = ValueNotifier(const LiquidGlassShapeFrame(shape: _shape));

  void _glowAt(Offset? point) => _frame.value = LiquidGlassShapeFrame(
    shape: _shape,
    glow: point == null
        ? null
        : LiquidGlassGlow(center: point, sigma: 40, gain: 0.3, wash: 0.04),
  );

  @override
  void dispose() {
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    child: GestureDetector(
      onPanDown: (details) => _glowAt(details.localPosition),
      onPanUpdate: (details) => _glowAt(details.localPosition),
      onPanEnd: (_) => _glowAt(null),
      onPanCancel: () => _glowAt(null),
      child: LiquidGlass.live(
        frame: _frame,
        child: const SizedBox(width: 200, height: 56),
      ),
    ),
  );
}
```

A star of glass, its field computed once and its content clipped to the star:

```dart
import 'dart:math' as math;

Path starPath(Size size) {
  final center = size.center(Offset.zero);
  final outer = size.shortestSide / 2;
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final radius = i.isEven ? outer : outer / 2;
    final angle = -math.pi / 2 + i * math.pi / 5;
    final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
    i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
  }
  return path..close();
}

class StarGlass extends StatefulWidget {
  const StarGlass({required this.child, super.key});

  final Widget child;

  @override
  State<StarGlass> createState() => _StarGlassState();
}

class _StarGlassState extends State<StarGlass> {
  static const _size = Size(160, 160);
  late final Path _star = starPath(_size);
  late final LiquidGlassField _field = LiquidGlassField.fromPath(_star);

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: _size,
    child: LiquidGlassLayer(
      field: _field,
      child: LiquidGlass(
        shape: const LiquidRoundedRectangle(radius: 0),
        child: ClipPath(clipper: _PathClipper(_star), child: widget.child),
      ),
    ),
  );
}

class _PathClipper extends CustomClipper<Path> {
  _PathClipper(this.path);

  final Path path;

  @override
  Path getClip(Size size) => path;

  @override
  bool shouldReclip(_PathClipper oldClipper) => oldClipper.path != path;
}
```

Whether full glass draws on this device:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final support = await precacheLiquidGlass();
  if (support case LiquidGlassUnavailableSupport(:final reason)) {
    debugPrint('Fake glass: $reason');
  }
  runApp(const SizedBox());
}
```
