# Liquid Glass Renderer

[![Pub Version](https://img.shields.io/pub/v/liquid_glass_renderer)](https://pub.dev/packages/liquid_glass_renderer)
[![Code Coverage](./coverage.svg)](./test/)
[![lints by lintervention][lintervention_badge]][lintervention_link]

iOS 27-style Liquid Glass for Flutter: refraction through a rounded bevel,
frost, tint, a directional glint, a dark contour, and shapes that melt into each
other. It is fitted against captures of Apple's own glass, and it ships presets
for the regular and clear materials, including the Settings Liquid Glass
slider.

It reproduces the look with Flutter's own rendering; it does not use Apple's
private material APIs.

| Light | Dark |
| --- | --- |
| ![Tab bar in light mode](doc/readme/bottom-bar-light.jpg) | ![Tab bar in dark mode](doc/readme/bottom-bar-dark.jpg) |
| ![Toolbar buttons in light mode](doc/readme/controls-light.jpg) | ![Toolbar buttons in dark mode](doc/readme/controls-dark.jpg) |

> **1.0 beta: the renderer was rewritten.**
>
> 1.0 replaces the whole API of `0.2.x`, and the beta changes much of the
> `1.0.0-dev` releases' API: `dart fix --apply` makes the renames, and
> [Upgrading](#upgrading-from-100-dev2-or-dev3) lists the rest. There are no
> deprecations; see the [changelog](CHANGELOG.md) for what moved where. Full
> glass needs Impeller and the Flutter GPU API, which is still in preview.
> The API may still change before 1.0. Profile your real screens on physical
> devices before shipping.

## Contents

- [Requirements](#requirements)
- [Quick start](#quick-start)
- [The widgets](#the-widgets)
- [Blending shapes](#blending-shapes)
- [Custom outlines](#custom-outlines)
- [The glass of a layer](#the-glass-of-a-layer)
- [Tint and color](#tint-and-color)
- [Refraction](#refraction)
- [Glint](#glint)
- [Visibility](#visibility)
- [Fake glass](#fake-glass)
- [Backdrop filters](#backdrop-filters)
- [Glass on glass](#glass-on-glass)
- [Performance](#performance)
- [Example playground](#example-playground)
- [Agent skills](#agent-skills)
- [Upgrading from 1.0.0-dev.2 or dev.3](#upgrading-from-100-dev2-or-dev3)

## Requirements

- The Flutter version `pubspec.yaml` names, or newer.
- Impeller and Flutter GPU for full glass. Impeller is on by default on
  every platform but the web; Flutter GPU is off. Pass `--enable-flutter-gpu`
  to `flutter run`, or turn it on in the app: `FLTEnableFlutterGPU` in
  `Info.plist` (iOS, macOS), the
  `io.flutter.embedding.android.EnableFlutterGPU` meta-data in
  `AndroidManifest.xml`, `project.set_enable_flutter_gpu(true)` in
  `windows/runner/main.cpp` and `fl_dart_project_set_enable_flutter_gpu` in
  `linux/runner/my_application.cc`. The example app shows iOS, macOS and
  Android.
- iOS, Android and macOS are the platforms the renderer is tested on.
  Windows and Linux draw full glass: `apple_liquid_glass`'s gallery tour, on
  this renderer, runs on both. Web builds compile and render
  [fake glass](#fake-glass).

Wherever full glass is unavailable, layers draw fake glass automatically.

```sh
flutter pub add liquid_glass_renderer
```

## Quick start

Glass samples the pixels behind it, so put your content and the glass in a
`Stack`:

```dart
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

class GlassPill extends StatelessWidget {
  const GlassPill({super.key});

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        Positioned.fill(child: MyContent()),
        Center(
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

A layer given no settings draws iOS 27 regular glass in the platform's
appearance. [The glass of a layer](#the-glass-of-a-layer) shows how to choose
the glass yourself.

Shaders and the GPU pipeline load on first use, so the first glass on screen
paints fake glass for a frame or two. Optionally load them before `runApp`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await precacheLiquidGlass();
  runApp(const MyApp());
}
```

Awaiting precache trades startup time for having glass resources ready when
the UI mounts.
It does not eliminate all first-use GPU work; omit it if showing an initial
fallback is preferable to delaying startup.

The first glass frame also creates the GPU pipelines that glass draws with. On
a mid-range Android phone, that stalls the frame the first time an installed
app shows glass. Later launches load the pipelines from the disk cache.
`precacheLiquidGlass(warmUp: true)` creates them offscreen during the
precache instead, at the cost of one offscreen frame on every launch.

### Is full glass available?

Layers fall back to fake glass by themselves. To know before you build them,
for example to pick an opaque look on a weak GPU, read the
`LiquidGlassSupport` that `precacheLiquidGlass()` returns:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final support = await precacheLiquidGlass();
  if (support case LiquidGlassUnavailableSupport(:final reason)) {
    debugPrint('Fake glass: $reason');
  }
  runApp(MyApp(fullGlass: support is LiquidGlassAvailableSupport));
}
```

A `LiquidGlassSupport` is one of three:

- `LiquidGlassAvailableSupport`: every full-glass program and the Flutter GPU
  geometry bundle loaded, so layers draw full glass. Its `deviceClass` is the
  kind of GPU, a `LiquidGlassDeviceClass`: `capable` (Vulkan, Metal on a Mac
  or an Apple GPU from the A13, or OpenGL ES on a desktop), `gles` (Impeller's
  OpenGL ES fallback on an Android device without a usable Vulkan driver,
  where full glass costs more frame time) or `appleBeforeA13`.
- `LiquidGlassUnavailableSupport`: full glass does not draw, and `reason`
  says why: the engine has no shader filters (Skia or the web), or full glass
  did not load, for example because Flutter GPU is not enabled.
- `LiquidGlassPendingSupport`: full glass has not loaded yet.
  `precacheLiquidGlass()` never returns it; `liquidGlassSupport`, a
  `ValueListenable` of the same answer for code that would rather listen than
  await, holds it until the precache or the first glass layer has loaded full
  glass.

## The widgets

| Widget | What it does |
| --- | --- |
| `LiquidGlassLayer` | One glass: draws every glass shape below it together, from one read of what lies under it. Its `LiquidGlassSettings` are the whole look. |
| `LiquidGlass` | One glass shape with a tint of its own. Its child paints on top of the glass, clipped to the shape. |
| `LiquidGlassBlendGroup` | Melts the `LiquidGlass` shapes inside it into one surface. |
| `LiquidGlassVisibility` | Fades the glass in a subtree in and out. |
| `LiquidGlassTheme` | What the system asks of the glass below (appearance, Increase Contrast, the Liquid Glass slider, Reduce Transparency) and where it draws fake glass. |
| `LiquidGlassSettings` | The glass of a layer: iOS 27 regular or clear glass, a lifted lens, or glass of your own. |

`LiquidGlass` draws where the tree puts it:

| Where it sits | Where it draws |
| --- | --- |
| Under a `LiquidGlassLayer` | On that layer, beside the layer's other shapes. There must be a layer above it. |
| Under a `LiquidGlassBlendGroup` | In the group: it blends with the group's other shapes. |
| In the child of another `LiquidGlass` | On a layer of its own, with the glass of the layer around it, see [Glass on glass](#glass-on-glass). |

A shape that should be other glass goes in a `LiquidGlassLayer` of its own,
as iOS 27 draws glass of another style in a container of its own.

`LiquidGlass.live(frame: ...)` is a shape whose geometry, tint, visibility and
glow follow a `ValueListenable<LiquidGlassShapeFrame>`, for glass that moves
every frame; `LiquidGlassLayer.live(frame: ...)` does the same for a layer's
glass, as a lifted lens writes its lift. Each new frame goes straight into the render objects
without a rebuild. Hit testing follows the box the widget was laid out in.

Put sibling shapes in one layer. A layer draws all its shapes together and
pays its per-layer work once. [Performance](#performance) says what glass
costs.

Shapes are `LiquidRoundedSuperellipse` (squircles and capsules), `LiquidOval`
and `LiquidRoundedRectangle`. A rounded rectangle has one corner radius. A
superellipse has one radius, or one for its two top corners and another for
its two bottom corners with `LiquidRoundedSuperellipse.vertical`. Two shapes
of one kind lerp into each other.

A shape casts the shadows of its glass, and the renderer cuts them out behind
the translucent glass: iOS 27 regular glass casts the shadow iOS 27 gives
glass of its size (`LiquidGlassSettings.ios27Regular(castsShadow: false)`
casts none), clear glass and lifted lenses cast none, and glass of your own
casts the `LiquidGlassShadow`s it lists:

```dart
LiquidGlassLayer(
  settings: const LiquidGlassSettings.custom(
    colorModel: LiquidGlassColorModel.ios27Regular(),
    shadows: [
      LiquidGlassShadow(
        color: Color(0x24000000),
        offset: Offset(0, 6),
        blurRadius: 20,
      ),
    ],
  ),
  child: const LiquidGlass(
    shape: LiquidRoundedSuperellipse(radius: 28),
    child: SizedBox(width: 220, height: 56),
  ),
)
```

The renderer animates nothing. Touch glows, squash and stretch and other
motion belong to the widget library on top: it moves glass with
`LiquidGlass.live` frames and lights it with the `LiquidGlassGlow` each frame
carries (`LiquidGlassShapeFrame.glow`).

The main import holds what every app needs: the values in `painting.dart` and
the widgets in `widgets.dart`. A package that builds on the renderer imports
`rendering.dart` by name: the render objects and layers glass draws with.
`composer.dart` holds the frame's composer, which draws glass and backdrop
filters from copies of what lies under them, and `LiquidGlassFrameReport`, which
tells what a frame's glass took (see [Performance](#performance)).

## Blending shapes

| Light | Dark |
| --- | --- |
| ![A button and a toolbar melting together](doc/readme/blend-light.jpg) | ![The same in dark mode](doc/readme/blend-dark.jpg) |

Shapes in a `LiquidGlassBlendGroup` join like drops of water once they come
within `blend` logical pixels of each other (default `20`). Straight edges that
touch stay straight; only the gap between them rounds, as in iOS 27's
`GlassEffectContainer`.

```dart
LiquidGlassLayer(
  child: LiquidGlassBlendGroup(
    blend: 24,
    child: Row(
      children: const [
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
)
```

A layer renders any number of shapes, as long as no more than 16 of them blend
or sit within a few pixels of each other, whether or not they have appearances
of their own. A field takes the looks of its body from at most 16 shapes.
Shapes of the same layer that sit outside the group don't blend with it.

## Custom outlines

A layer can shade a body of any outline in place of its shapes' own: give it
the body's signed distance field. `LiquidGlassField.fromPath` computes one
from any closed `Path`, in the layer's coordinates:

```dart
late final Path star = Path()..addPolygon(points, true);
late final LiquidGlassField field = LiquidGlassField.fromPath(star);

@override
Widget build(BuildContext context) {
  return LiquidGlassLayer(
    field: field,
    child: Stack(
      children: [
        Positioned.fromRect(
          rect: star.getBounds(),
          child: const LiquidGlass(
            shape: LiquidRoundedRectangle(radius: 0),
            child: SizedBox.expand(),
          ),
        ),
      ],
    ),
  );
}
```

The shape under the field still supplies the appearance, the shadow, the
content clip and the bounds of the glass, which must contain the body. A layer
shades one field, so every custom body takes a layer of its own. Compute a
field when its path changes and keep it, not once a frame: a 300 x 200 body
takes about 6 ms in a debug build at the default step of 2. A widget that
knows its outline analytically can fill a `LiquidGlassField` itself instead.

## The glass of a layer

A layer is one glass. Its `settings` say which, in one value, and every shape
on the layer is that glass:

| `LiquidGlassSettings` | The glass |
| --- | --- |
| `ios27Regular()` (the default) | iOS 27 regular glass (`.regular`: toolbars, tab bars, `.glass` buttons), with the shadow iOS 27 gives it |
| `ios27Clear()` | iOS 27 `.clear` glass, which casts no shadow |
| `ios27Lens(lift:)`, `ios27SwitchThumb(lift:)`, `ios27SliderThumb(lift:)` | The lens iOS lifts out of a held tab bar or segmented control, switch or slider, `lift` of the way lifted |
| `custom(colorModel:, ...)` | Glass of your own: refraction, a lens, a fixed blur, shadows |

The iOS 27 kinds take no numbers of yours: they draw that glass as iOS 27
does, worn at the size of each shape. Glass that should differ in anything
the settings hold goes on a layer of its own, as iOS 27 draws glass of
another style in a container of its own: regular and clear glass never fuse
there.

What the system asks of the glass comes from the nearest `LiquidGlassTheme`:
the appearance, Increase Contrast, the Liquid Glass slider, Reduce
Transparency, and where to draw fake glass. Where no theme gives the
appearance or the contrast, glass follows the platform's (`MediaQuery`).
Flutter reports neither the slider nor Reduce Transparency, so pass them
once, above your glass:

```dart
LiquidGlassTheme.merge(
  sliderPosition: glassSlider,
  reduceTransparency: reduceTransparency,
  child: app,
)
```

`LiquidGlassTheme.merge` lays the values it gives over the theme above it,
so a subtree can change one of them; `LiquidGlassTheme(data: ...)` replaces
the theme above whole:

```dart
LiquidGlassTheme.merge(
  brightness: Brightness.dark,
  child: LiquidGlassLayer(
    settings: const LiquidGlassSettings.ios27Clear(),
    child: const LiquidGlass(
      shape: LiquidRoundedSuperellipse(radius: 28),
      child: SizedBox(width: 220, height: 56),
    ),
  ),
)
```

The kinds are fitted to Apple's glass at toolbar and button size. They are a
starting point: Apple also varies its glass with the control's role, size and
accessibility settings.

### Reduce Transparency

Under the Reduce Transparency accessibility setting iOS 27 keeps its glass but
draws it otherwise: no refraction, a wide blur (35 points on a control's glass
to 50 on a panel's), a nearly flat face, no ring shadow. Pass the setting as
the theme's `reduceTransparency`; the renderer does not read the system value.

### The Liquid Glass slider

iOS 27 has a Liquid Glass slider in Settings, from Clear (`0`) to Tinted
(`1`). Pass its position as the theme's `sliderPosition`. The renderer does
not read the system setting; your app decides. Everything fitted to iOS 27
follows it:

- **Wash.** Regular glass makes its neutral wash more opaque, and dark glass
  denser.
- **Blur.** The blur of the glass, regular or clear, with its milky fill:
  both follow the slider, and the blur also grows with the glass's short
  side. Custom glass with no fixed `blur` blurs as its face does (the direct
  model as regular glass), so its blur follows the slider too.

The edges don't change: neither the rim highlight or the direct model's
glint, nor the dark edge. Neither do clear glass's face and the direct
model's. A fixed `blur` never changes: `blur: 12` is 12 logical pixels at
every position and size, with no fill.

### Glass of your own

`LiquidGlassSettings.custom` is the one door to glass iOS does not draw. It
takes a face (`LiquidGlassColorModel`: the direct model, or an iOS 27 face
under optics of your own), the refraction, a lens, a fixed blur and shadows:

```dart
LiquidGlassLayer(
  settings: const LiquidGlassSettings.custom(
    colorModel: LiquidGlassColorModel.direct(contourStrength: 0.08),
    refractionHeight: 8,
    refractionAmount: 34.5,
    lens: LiquidGlassLens(dispersion: -0.06),
    blur: 0,
  ),
  child: const LiquidGlass(
    shape: LiquidRoundedRectangle(radius: 43),
    child: SizedBox(width: 116, height: 86),
  ),
)
```

Custom glass still draws under the theme: the appearance, contrast, slider
and Reduce Transparency reach it as they reach iOS glass.

## Tint and color

| Light | Dark |
| --- | --- |
| ![Tinted glass melting together](doc/readme/colors-light.jpg) | ![The same over a night backdrop](doc/readme/colors-dark.jpg) |

A tint is a shape's own: its color, and with its alpha how strongly it shows.
Neighbors in a blend group cross-fade their tints where they meet, from the
same backdrop sample, as iOS 27 fuses tinted members of one glass:

```dart
const LiquidGlass(
  tint: Color(0xFF0A84FF),
  shape: LiquidOval(),
  child: SizedBox.square(dimension: 72),
)
```

iOS 27 regular glass turns one tint color and its opacity into tones that
depend on the brightness of the backdrop, like Apple's single-tint API. Clear
glass is the same in light and dark.

For full control, give custom glass the direct face and tune each transfer
yourself:

```dart
const LiquidGlassSettings.custom(
  colorModel: LiquidGlassColorModel.direct(
    saturation: 1.4,
    transmissionGamma: 0.9,
    vibrancy: 0.15,
  ),
)
```

A layer whose shapes share one tint keeps a smaller shader path.

## Refraction

Glass is modeled as a flat face with a rounded bevel along its edge. Only the
bevel refracts; the face shows the backdrop undisplaced. iOS 27 glass bends
as iOS 27 does; custom glass takes its own numbers:

- `refractionHeight`: the bevel width in logical pixels.
- `refractionAmount`: how far inside the silhouette the outermost pixel samples
  the backdrop. The displacement falls off across the bevel as
  a quarter circle. Above a ratio of 1 to `refractionHeight`, content near the
  rim is mirrored, as on Apple's glass. `0` turns refraction off.
- `refractionFitsShape` (default `true`): small shapes shrink the lens like
  iOS 27 regular glass. The bevel is at most a quarter of the short side, and
  the rim samples no deeper than the center line. iOS 27 clear glass bends as
  with `false`.

### Lenses

Custom glass's `lens: LiquidGlassLens(...)` holds what it does as a lens to
what lies under it. Every value defaults to `0`, which does none of it.

- `shrink`: shrinks what the whole face shows. `0` keeps its size and `0.08`
  shows it at 92%. It never enlarges, so the glass never pixelates the
  backdrop. All glass in a layer shrinks about the center of the layer's
  glass; give a shape its own layer to shrink it about itself.
- `pull` and `pullDepth`: the edge reads the backdrop up to `pull` logical
  pixels outside the glass, falling to nothing `pullDepth` from the edge.
  Glass deeper than that shows its middle in place and at its own size, where
  `shrink` shows all of it smaller.
- `dispersion`: splits the colors in the refracted edge. Red moves by
  `1 + dispersion / 2` and blue by `1 - dispersion / 2` times the edge
  displacement; negative values bend blue more, as real glass does. iOS 27
  regular and clear glass show none, which is also the cheapest to render.
- `aberration` and `aberrationDepth`: parts the colors of everything the glass
  shows, not only of the bevel: red shows what lies up to `aberration` logical
  pixels one way and blue what lies as far the other way, along the direction
  iOS 27 parts them in (the dartdoc of `LiquidGlassLens.aberration` gives it), in
  full at the edge and fading to nothing `aberrationDepth` from it. Glass that
  parts colors draws with a larger shader variant.

The lifted iOS 27 lenses (`LiquidGlassSettings.ios27Lens`, `ios27SwitchThumb`,
`ios27SliderThumb`) pull and part colors as iOS 27's do for their lift and size.

The backdrop is always sampled bilinearly, so refracted lines move smoothly
instead of snapping to whole pixels.

### Magnifiers

`LiquidGlassLens.shrink` never magnifies, because enlarging a captured backdrop makes
it blurry. The [example playground](#example-playground) shows how to build an
iOS 27 text loupe instead: it re-renders the content under the lens at the
magnified resolution and draws a `LiquidGlass` on a layer of its own on top,
so text stays sharp. The loupe is example code, not part of the package; copy
[`example/lib/loupe/liquid_glass_loupe.dart`](example/lib/loupe/liquid_glass_loupe.dart)
if you need one.

| Light | Dark |
| --- | --- |
| ![A text loupe and a round magnifier over an article](doc/readme/loupe-light.jpg) | ![The same loupes in dark mode](doc/readme/loupe-dark.jpg) |

## Glint

The glint is the thin bright line along the rim, on the two walls facing
along the light. It recolors the glass instead of adding white: glass over color glints in that
color.

iOS 27 glass draws its own rim. The direct face of custom glass
(`LiquidGlassColorModel.direct`) sets its own: `glintStrength` is the glint's
strength, by default as soft as the rim of iOS 27 glass. The line is a
hairline, equally bright on both walls, and fades around corners as on iOS 27.

Two more strengths shape the direct model's rim: `contourStrength` is the thin
dark contour just outside the silhouette (`contourDirectionality` concentrates
it where the glint fades), and `bevelShadowStrength` is the faint inner shadow
the rim casts on the face. Their defaults are regular glass's in the theme's
appearance.

### HDR

The glint aims at a color brighter than SDR white. Full glass writes that value
unclamped, so whether it reaches the display depends on the surface Flutter
renders into:

- **iOS**: set `FLTEnableWideGamut` to `true` in `Info.plist`. The surface then
  holds values up to about 1.25, so the brightest part of the glint is
  compressed. Flutter's layer doesn't request extended dynamic range, so the
  values above 1.0 only reach the display once the app sets
  `wantsExtendedDynamicRangeContent` on the Flutter view's `CAMetalLayer`; the
  example app does this in its app delegate.
- **macOS**: with `FLTEnableWideGamut` on capable hardware, the surface keeps
  the full range.
- **Android**: 8-bit surfaces, so the glint is SDR.

Fake glass writes the same glint headroom into an opaque surface. It reaches
above SDR white on the same extended-range surfaces; elsewhere it clamps to
white like the real renderer.

## Visibility

Visibility is per shape, not a layer setting. A live shape's frame carries its
own (`LiquidGlassShapeFrame.visibility`), and `LiquidGlassVisibility` fades
the glass in a subtree:

```dart
LiquidGlassVisibility(
  visibility: animation.value,
  child: const Row(
    children: [
      LiquidGlass(shape: LiquidOval(), child: SizedBox.square(dimension: 56)),
      LiquidGlass(shape: LiquidOval(), child: SizedBox.square(dimension: 56)),
    ],
  ),
)
```

As visibility falls, the glass dissolves: refraction goes to zero, lighting and
blur fade, and the shape's child fades with it. Children stay mounted and
interactive. Nested scopes multiply (`0.5` inside `0.4` gives `0.2`). A layer
whose shapes are all invisible stops sampling the backdrop.

Don't fade glass with `Opacity` or `FadeTransition` between the layer and its
shapes; that only fades the children. A fade above a whole `LiquidGlassLayer`
works where the layer is all the fade paints. A fade over more, such as two
layers or a layer beside a title, makes Impeller draw it into an offscreen pass
that starts empty, and glass inside reads that empty pass, as Flutter's
`BackdropFilter` does there: real glass shows a flat plate, fake glass no blur.
With the composer installed (see [Performance](#performance)) glass reads a
copy of what lies under the fade instead, so any fade works, except over a
platform view or a `BackdropFilter`, where glass reads its backdrop itself. A
fade that stays part way draws that copy into a new image in every frame that
changes it, so dim glass for longer with `LiquidGlassVisibility`.

## Fake glass

| Full glass | Fake glass |
| --- | --- |
| ![Full glass tab bar](doc/readme/bottom-bar-light.jpg) | ![The same tab bar in fake glass](doc/readme/bottom-bar-fake-light.jpg) |
| ![Full glass tab bar in dark mode](doc/readme/bottom-bar-dark.jpg) | ![The same tab bar in fake glass in dark mode](doc/readme/bottom-bar-fake-dark.jpg) |

Full glass bends the backdrop at the rim; fake glass keeps everything else. It
draws with a backdrop filter instead of the Flutter GPU pipeline. It keeps the
blur, the tint, the face, the glint, the contour, the inner shadow,
visibility and shadows, and leaves out refraction, the lens (`pull`,
`shrink`, `aberration` and `dispersion`), and the direct face's vibrancy.

Where a layer draws fake glass is the theme's `fallback`, a soft limit:

| `LiquidGlassFallback` | Fake glass |
| --- | --- |
| `whereWeak` (the default) | Also on GPUs that draw full glass slowly: OpenGL ES on Android, Apple GPUs before the A13 |
| `whereUnavailable` | Only where full glass cannot draw: full glass on every device that can show it |
| `always` | Everywhere: to test that path, or for an app's own reasons |

Fake glass always draws where full glass cannot (Skia, the web, no Flutter
GPU) and while it loads; no policy draws full glass there.
`LiquidGlassFallback.drawsFullGlass(support)` answers what a policy draws on a
device, for code that builds something else around the glass.

Fake glass is not a cheaper mode: it pays for the same backdrop readback and
blur as full glass (see below).

## Backdrop filters

`LiquidGlassBackdropFilter` frosts or filters what lies under it within its
own bounds and paints its child over that, as a `BackdropFilter` in a
`ClipRect` does:

```dart
ClipRRect(
  borderRadius: BorderRadius.circular(24),
  child: LiquidGlassBackdropFilter(
    effect: LiquidGlassFilterEffect.frost(sigma: 20),
    child: const SizedBox(width: 280, height: 120),
  ),
)
```

`LiquidGlassFilterEffect.frost` blurs and then applies an optional color
matrix; `LiquidGlassFilterEffect.image` takes any `ImageFilter` and how far
past its clip it reads (three sigmas for a blur). A clip above
the widget, such as the `ClipRRect` here, cuts it further, where a
`BackdropFilter` filters everything inside the clip around it.

Without the composer it is that backdrop filter, pixel for pixel. With the
composer installed (see [Performance](#performance)) a frost is drawn from a
copy of the layers under it, as glass is, so a frame of glass and frosted
panels keeps clear of Impeller's offscreen pass. The copy's frost is near
Impeller's blur, not equal to it: on a Mac it lay within 5 levels of 255 of
the backdrop filter, 0.6 on average.

### Your own shaders

A fragment shader written for `ImageFilter.shader` goes through the same
copies:

```dart
final program = await FragmentProgram.fromAsset('shaders/ripple.frag');

final ripple = LiquidGlassBackdropFilter(
  effect: LiquidGlassFilterEffect.shader(
    program,
    reach: 8, // how far past its rect it reads, in logical pixels
    floats: [time], // its own uniforms, from float index 6
  ),
  child: const SizedBox(width: 280, height: 120),
);
```

The shader declares one uniform more than `ImageFilter.shader` asks for,
right after the size:

```glsl
uniform vec2 uSize;       // the input's size, set by the engine
uniform vec4 uRect;       // the filter's rect in fragments, set by the renderer
uniform float uTime;      // your own, from float index 6

uniform sampler2D uInput; // what lies under the filter, set by the engine
```

It reads what lies under a fragment at `FlutterFragCoord().xy / uSize`.
Where fragment zero lies differs between the backdrop, a copy in the frame
and an image of a copy, so anything the shader places, a grid or the middle
of a ripple, it places against `uRect`. Without the composer the effect is a
`BackdropFilter` of that shader. With it, the shader filters a copy in the
frame while what lies under it moves, and an image of the copy, filtered
once, while it rests. On a Mac, at 1 and 2 device pixels a point, all three
drew what Flutter's `BackdropFilter` draws with the same shader, within one
level of 255. A boundary placed exactly on the middle of a device pixel may
round to the other side over a copy than over the backdrop.

## Glass on glass

Apple's guidance is not to stack glass on glass. Sometimes you have to, for
example with an indicator that slides over its tab bar and should refract it.

Without the composer, the glass on top reads a backdrop that already holds
the glass below. With it (see [Performance](#performance)), glass doesn't read
the screen live: each layer paints over a copy of what lies under it, drawn
from the layer tree while the frame composites and kept while that content
stays the same, and glass that sits close together shares one copy. Glass on
glass works the same way: the copy under the indicator holds the bar, so the
indicator refracts it, and the frame draws that copy after the bar's.

| | The top glass shows | Trade-off |
| --- | --- | --- |
| Shapes in one `LiquidGlassLayer` | The content below | One glass. The shapes can't refract each other. |
| A `LiquidGlass` in the child of another, or a layer over a layer | The glass below | One more copy for the glass on top. |

## Performance

The unit of cost is the backdrop read, not the glass widget. Out of the box
every glass and `LiquidGlassBackdropFilter` reads its backdrop as Flutter's
`BackdropFilter` does, and one backdrop read anywhere makes Impeller render the
whole frame offscreen and split it at every read.

The frame's composer draws them from copies of what lies under them instead.
Install it once, before `runApp` and before `precacheLiquidGlass`, so a
warm-up draws its pipelines too:

```dart
import 'package:liquid_glass_renderer/composer.dart';

void main() {
  installLiquidGlassComposer();
  runApp(const MyApp());
}
```

Glass then paints over a copy of the layers under it (see
[Glass on glass](#glass-on-glass)), glass that lies together shares one copy,
and a copy is held while what it shows rests. A frame whose glass and backdrop
filters all draw from copies skips Impeller's offscreen pass and its screen
readbacks: on a Pixel 6a, glass-heavy screens took 43 to 70 % less GPU time
than the same glass reading its backdrop. Glass reads the backdrop itself only
where no copy can be drawn: over a platform view, a `BackdropFilter`, or a
layer type the composer does not know (`LiquidGlassUnderlay.registerLayer`
teaches it one), and where its layer is rotated or skewed, or scaled in a way
a copy does not follow. Over a texture the copy is drawn again each frame
instead of held. `LiquidGlassFrameReport` (`composer.dart`) tells what each
frame's glass read, why a read took the backdrop (`backdropCause`), and what it
cost; in a debug build, glass or a filter that keeps reading the backdrop for
a cause the app controls is named in the log once
(`debugWarnLiquidGlassBackdropReads`). A widget library on the renderer can
install the composer for its own glass.

On top of that, a plain blur, fake glass and full glass each cost progressively
more, and every glass shadow adds its own cost.

Best practices:

- **Put siblings in one layer.** A layer draws all its shapes together and
  pays its own per-layer work once.
- **Keep layers small.** A layer's cost grows with the area its glass covers.
- **Don't animate blend-group geometry every frame.** Moving one shape in a
  group re-renders the whole group's geometry, which can drop frames. Static
  geometry is cached.
- **Keep shadows few and small.**
- **Mind the blur.** Larger blurs cost more, but Impeller picks a power-of-two
  downsample factor from the blur's device-space size and only starts
  downsampling past a few device pixels, so very small blurs can cost more than
  moderate ones. The blur fitted to iOS 27, the default, is raised to that
  point per device and scaled by the glass's short side; a `blur` you give is
  used as given.
- **For low power, don't sample the backdrop.** Fake glass pays the same copy
  and blur as full glass. When the device or power state calls for it, draw an
  opaque surface instead.
- **Optionally await `precacheLiquidGlass()` before `runApp`.**

Measurements are in the
[performance audit](example/tool/results/performance-audit.md), and the
[Android GPU power harness](example/tool/README.md#android-pixel-10)
measures your own screens.

## Example playground

```sh
cd packages/liquid_glass_renderer/example
flutter run -t lib/playground_main.dart --enable-impeller --enable-flutter-gpu
```

The example's `lib/main.dart` is the short program to copy; the playground has an iOS-style tab bar and toolbar, blending and color
scenes, the text loupe, every preset in light and dark, the Liquid Glass
slider, full/fake switching and several backdrops. **Copy as Dart** gives the
settings you tune as code.

## Agent skills

The package ships skills for AI coding agents: how to set up and draw
glass (`liquid-glass-renderer-glass`), what glass costs and how to find
what a frame's glass read (`liquid-glass-renderer-performance`), and how to
upgrade from the `1.0.0-dev` releases (`liquid-glass-renderer-upgrade`).
Install them into your app's agent folder from its root, naming your agent
(`claude`, `cursor`, `codex`, `copilot`, `cline`, `opencode`, `antigravity`
or `generic`):

```sh
dart run skills@ get --agent claude --all
```

Run it again after an upgrade to update them; `dart run skills@ prune`
removes those of packages you no longer depend on.

## Upgrading from 1.0.0-dev.2 or dev.3

Run `dart fix --apply` after the upgrade. It handles the renames:

- `debugPaintLiquidGlassGeometry` now comes from `rendering.dart`. The fix
  adds the import.
- `LiquidGlassSettings.of(context)` becomes
  `LiquidGlassLayer.settingsOf(context)`.
- `LiquidGlass.precache()` becomes `precacheLiquidGlass()`.
- `LiquidGlass.grouped(...)` becomes `LiquidGlass(...)`. The fix skips a call
  written with its own `const`.
- `useBackdropGroup` and `backdropKey` are dropped from `LiquidGlassLayer` and
  calls of `LiquidGlass.auto` and `LiquidGlass.withOwnLayer`, which then need
  the hand change below. The renderer now decides which glass shares a
  backdrop read. A `BackdropKey` you made only for the glass is left unused,
  delete it.
- On `LiquidRoundedSuperellipse` and `LiquidRoundedRectangle`, the
  `borderRadius` argument becomes `radius`.
- `LiquidGlassSettings.ios27RegularLight()` and `ios27RegularDark()` become
  `LiquidGlassSettings.ios27Regular()`, the `brightness` argument of
  `LiquidGlassSettings.ios27Regular(brightness: ...)` goes, and
  `LiquidGlassColorModel.ios27(brightness: ...)` becomes
  `LiquidGlassColorModel.ios27Regular()`: the appearance comes from the
  theme.

### A layer is one glass

The rest needs a hand, because the model changed: what a layer draws is one
value, its `settings`, and a shape picks only its tint. Settings, an
appearance and shadows no longer meet at the call site, so glass can't mix
looks iOS never draws.

- **iOS 27 glass.** `LiquidGlassSettings.ios27Regular(...)` with an
  `ios27Regular` appearance, or with none, becomes
  `LiquidGlassSettings.ios27Regular()`; clear glass becomes
  `LiquidGlassSettings.ios27Clear()`. The iOS 27 kinds take no `frost`: they
  blur as iOS 27 does at each shape's size, and
  `LiquidGlassSettings.ios27RegularFrost()` and `ios27ClearFrost()` are gone.
  Glass that blurs by a number of your own is custom glass, `blur:` below.
- **Other glass.** Settings with numbers of their own become
  `LiquidGlassSettings.custom(...)` with a face, `colorModel:`. Their
  `refractionHeight`, `refractionAmount` and `refractionFitsShape` carry over;
  `frost` becomes `blur`; `backdropShrink` and `dispersion` go into
  `lens: LiquidGlassLens(shrink: s, dispersion: d)`; `highlight`,
  `contourStrength`, `contourDirectionality` and `bevelShadowStrength` go into
  the face, `LiquidGlassColorModel.direct(glintStrength: g, ...)`. The face
  the old `LiquidGlassAppearance()` drew by default is
  `LiquidGlassColorModel.direct()`.
- **System state.** `tintAmount` becomes the theme's `sliderPosition`, and a
  `brightness` you passed the theme's `brightness`:
  `LiquidGlassTheme.merge(brightness: b, sliderPosition: s, child: ...)` above the
  glass. Left out, the appearance and Increase Contrast follow `MediaQuery`.
- **Reading settings.** `LiquidGlassSettings` has no getters and no
  `copyWith`: a value is one of its kinds. `LiquidGlassCustomSettings` has
  `refractionHeight`, `refractionAmount`, `refractionFitsShape`, `lens`,
  `blur`, `shadows`, `colorModel` and `copyWith`, and a direct face's
  `saturation`, `transmissionGamma` and `vibrancy` are on
  `LiquidGlassDirectColorModel`.
- **Appearances.** `LiquidGlassAppearance` is gone, with its constructors and
  `copyWith`, and so are `LiquidGlassLayer.defaultAppearance` and
  `LiquidGlass.appearance`. A tint becomes `LiquidGlass(tint: ...)`;
  the color model goes into the layer's settings. Shapes that wore different
  color models go on layers of their own. A shape's visibility becomes
  `LiquidGlassVisibility` around it, or `visibility` on its live frame.
- **Shadows.** `LiquidGlass.shadows` is gone: shadows are the glass's.
  iOS 27 regular glass casts the shadow iOS 27 gives it, where the old glass
  cast none unless given (`ios27Regular(castsShadow: false)` keeps it
  shadowless); custom glass casts the `LiquidGlassShadow`s it lists, written
  as the `BoxShadow`s were: `LiquidGlassShadow(color: c, offset: o,
  blurRadius: b, spreadRadius: s)`.
- **Fake glass.** `LiquidGlassLayer(fake: true)` becomes a
  `LiquidGlassTheme.merge(fallback: LiquidGlassFallback.always)` above the layer.
  `FakeGlass` and `FakeGlass.inLayer` are gone: put a `LiquidGlass` in a
  `LiquidGlassLayer` under that theme. By default glass now draws fake glass on
  slow GPUs too (`LiquidGlassFallback.whereWeak`); pass
  `fallback: LiquidGlassFallback.whereUnavailable` to keep full glass there.
- `LiquidGlass.withOwnLayer(settings: s, ...)` becomes
  `LiquidGlassLayer(settings: s, child: LiquidGlass(...))`, and
  `LiquidGlass.auto(...)` becomes `LiquidGlass(...)` under a layer. Code that
  may be built without one asks `LiquidGlassLayer.maybeSettingsOf(context)`
  and wraps its glass in a `LiquidGlassLayer` when that is null.
- A `LiquidGlass` draws where the tree puts it, and no constructor says it a
  second time. Any `LiquidGlass` inside a `LiquidGlassBlendGroup` now blends
  with the group: move a shape that should not blend out of the group.
- `GlassGlow`, `GestureMode`, `LiquidStretch`, `RawLiquidStretch` and
  `GlassGlowLayer` are gone: the renderer no longer animates. Drive the glass
  from your own motion through `LiquidGlass.live` and `LiquidGlassGlow`, or
  take these widgets from a widget library built on the renderer.
- Remove `LiquidGlassCapture` and keep its child. Glass over glass refracts
  the glass below without it, see [Glass on glass](#glass-on-glass).
- `LgrLogs` is gone, along with the dependency on `logging`.
- `LiquidGlassBlendGroup.maxShapesPerLayer` is gone. The limit is still 16,
  see [Limitations](#limitations).
- `LiquidGlassLayer.existsIn(context)` is gone: write
  `LiquidGlassLayer.maybeSettingsOf(context) != null`.
- `precacheLiquidGlass()` returns a `LiquidGlassSupport` where
  `LiquidGlass.precache()` returned nothing: see
  [Is full glass available?](#is-full-glass-available).
- `Offset.withResistance` is gone. It computed
  `offset * (1 / (1 + offset.distance * resistance))`.
- The values and shapes no longer mix in `Equatable`, so `props` is gone.
  `==` and `hashCode` still compare values. `toJson` and `fromJson` are gone:
  read and write the fields you store yourself.
- `LiquidGlassColorModel(parameters)` and `LiquidGlassColorModel.parameters`
  are gone, with the parameter types they took from `src`: the fitted
  constants follow the final shader and change with it.
- `borderRadius` on a `LiquidRoundedSuperellipse` and a
  `LiquidRoundedRectangle` is now a `BorderRadius`; the number is `topRadius`
  or `radius`. `copyWith(borderRadius: r)` on a superellipse set all four
  corners; build `LiquidRoundedSuperellipse(radius: r)` instead.
- `LiquidGlass.shape` is nullable: null on a `.live` glass.

## Limitations

- Experimental: not yet battle-tested in production apps.
- Full glass needs Impeller and Flutter GPU; the web renders fake glass.
- At most 16 shapes that blend or touch; a field takes its looks from at most
  16 shapes.
- A layer shades at most three looks exactly, a look being a size between 64
  and 160 points with a grey or a colored tint. Glass past them draws with the
  nearest look, and debug builds say so: give such glass layers of its own.
- One corner radius per shape, except a superellipse's top and bottom pair
  (`LiquidRoundedSuperellipse.vertical`).
- A glass widget's child is painted on top of the glass, never refracted by
  it.
- Without the composer, glass under a fade that paints more than that glass
  reads an empty pass (see [Visibility](#visibility)).
- Glass that reads its backdrop itself, as all glass does without the
  composer, blurs it but leaves out the milky fill, the wide soft color of
  what lies around the glass, which needs a copy. Over a backdrop of strong
  contrast it shows more of what lies right under it than iOS 27's does.
- In a Linux virtual machine under Parallels Desktop, whose OpenGL is virgl
  (the Mac's GPU, passed through), some glass draws only in a few
  rectangles and shows nothing elsewhere: after a pass into a texture of
  another height, that GL tells a shader its pixel's row as if the texture
  still had the old height. Mesa's llvmpipe and zink and Windows' ANGLE draw
  it right. Start the app with `LIBGL_ALWAYS_SOFTWARE=1` to draw with
  llvmpipe there. Glass on a Linux machine with a GPU of its own has not
  been tried yet.

[lintervention_link]: https://github.com/whynotmake-it/lintervention
[lintervention_badge]: https://img.shields.io/badge/lints_by-lintervention-3A5A40
