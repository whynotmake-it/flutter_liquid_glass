---
title: Upgrading
---

# Upgrading

How to bring an app from 1.0.0-dev.2 or dev.3 to the beta. What dart fix does, what it leaves to you, and what looks different after.

The beta describes glass in another way than the previews did. `dart fix` makes the renames, and the tables
below cover what it can't decide for you.

## In four steps

1. Raise the constraint in `pubspec.yaml` and run `flutter pub get`.
2. Run `dart fix --apply`. It makes the renames.
3. Work through the errors that are left. Each one is below.
4. Look at the app on a device. Two defaults changed, and no error tells you.

If a coding agent does the work, the package ships a skill for it. Run
`dart run skills@ get --agent claude --all` in the root of your app, with the name of
[your agent](guide/agents).

## What looks different

Regular glass casts the shadow iOS 27 gives it. It used to cast none unless you passed one, and
`LiquidGlassSettings.ios27Regular(castsShadow: false)` still draws it that way.

*Recording: Two panels of regular glass on a pale page. The left one casts a soft wide shadow, the right one none.*

```dart
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

const cards = [
  GlassCard('ios27Regular()', settings: LiquidGlassSettings.ios27Regular()),
  GlassCard(
    'castsShadow: false',
    settings: LiquidGlassSettings.ios27Regular(castsShadow: false),
  ),
];

class const GlassCard(
  final String label, {
  super.key,
  required final LiquidGlassSettings settings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    settings: settings,
    child: LiquidGlass(
      shape: const LiquidRoundedSuperellipse(radius: 40),
      child: SizedBox(
        width: 280,
        height: 170,
        child: Center(
          child: Text(
            label,
            style: const TextStyle(fontSize: 19, color: Color(0xFF14211C)),
          ),
        ),
      ),
    ),
  );
}
```

Glass also draws [fake glass](renderer/fake-glass) on GPUs that are slow at the real one. For full glass
there as well, set the policy above your app:

```dart
LiquidGlassTheme.merge(
  fallback: LiquidGlassFallback.whereUnavailable,
  child: app,
)
```

## What changed in the model

A layer is one glass now. Settings, appearance and shadows used to meet at each call; today the layer's
`LiquidGlassLayer.settings` is one value that holds them all, and a shape picks its outline and its tint.
What the system decides, such as light or dark, moved to the [theme](renderer/theme).

Most glass gets shorter. The dark look and the slider's 0.3 are no longer written here. They belong in a
`LiquidGlassTheme`. Without one, glass is as light or dark as the platform and the slider stands at 0:

```diff lang="dart"
 LiquidGlassLayer(
-  settings: LiquidGlassSettings.ios27Regular(
-    brightness: Brightness.dark,
-    tintAmount: 0.3,
-  ),
-  child: LiquidGlass(
-    shape: LiquidRoundedSuperellipse(borderRadius: 24),
-    appearance: LiquidGlassAppearance.ios27RegularDark(tint: blue),
+  child: LiquidGlass(
+    shape: LiquidRoundedSuperellipse(radius: 24),
+    tint: blue,
     child: label,
   ),
 )
```

Glass with numbers of its own is `LiquidGlassSettings.custom`, with a face in `colorModel`. Here it is under a
theme that sets the slider for one part of the app:

```dart
final upgraded = LiquidGlassTheme.merge(
  sliderPosition: 0.3,
  child: const LiquidGlassLayer(
    settings: LiquidGlassSettings.custom(
      colorModel: LiquidGlassColorModel.direct(contourStrength: 0.1),
      blur: 6,
      lens: LiquidGlassLens(dispersion: -0.04),
    ),
    child: LiquidGlass(
      shape: LiquidRoundedSuperellipse(radius: 24),
      tint: Color(0x33007AFF),
      child: SizedBox(width: 160, height: 48),
    ),
  ),
);
```

## What dart fix does

| Before | After |
| --- | --- |
| `LiquidGlass.grouped(...)` | `LiquidGlass(...)`, except where the call has its own `const` |
| `LiquidGlassSettings.of(context)` | `LiquidGlassLayer.settingsOf(context)` |
| `LiquidGlassSettings.ios27RegularLight(...)`, `ios27RegularDark` | `LiquidGlassSettings.ios27Regular()` |
| `LiquidGlassColorModel.ios27(brightness: ...)` | `LiquidGlassColorModel.ios27Regular()` |
| `brightness:` of `LiquidGlassSettings.ios27Regular` | gone. If you forced one, [set it in the theme](#settings-and-color) |
| `borderRadius:` on the rounded shapes | `radius:` |
| `LiquidGlass.precache(...)` | `precacheLiquidGlass()` |
| `useBackdropGroup:` and `backdropKey:` on glass | gone. The renderer shares reads by itself. Delete a `BackdropKey` you made for it |
| `debugPaintLiquidGlassGeometry` | the same name, imported from `rendering.dart` |

## What you do by hand

### Settings and color

| Before | After |
| --- | --- |
| `LiquidGlassSettings(...)` | `LiquidGlassSettings.custom(colorModel: ...)`. `refractionHeight`, `refractionAmount` and `refractionFitsShape` keep their names |
| `frost:` | `blur:` of custom glass. The iOS 27 kinds blur by themselves and take no number |
| `backdropShrink:`, `dispersion:` | `LiquidGlassLens(shrink: ..., dispersion: ...)` in `lens:` |
| `highlight:` | `glintStrength:` of `LiquidGlassColorModel.direct` |
| `contourStrength:`, `contourDirectionality:`, `bevelShadowStrength:` | the same names on `LiquidGlassColorModel.direct` |
| `tintAmount:` | `LiquidGlassThemeData.sliderPosition` |
| `brightness:` | `LiquidGlassThemeData.brightness`, or nothing: glass follows the platform |
| `LiquidGlassAppearance(...)` | the tint goes to `LiquidGlass.tint`, the color model to the layer's settings, the visibility to a `LiquidGlassVisibility`. Without a color model it wore `LiquidGlassColorModel.direct()` |
| `LiquidGlass(shadows: ...)` | `LiquidGlassShadow` values in the `shadows` of custom glass, with the fields your `BoxShadow` had |
| `settings.copyWith(...)`, `settings.blur` | only `LiquidGlassCustomSettings` has fields and a `copyWith` |

Shapes that wore different color models go on layers of their own.

### Widgets

| Before | After |
| --- | --- |
| `LiquidGlassLayer(fake: true)`, `FakeGlass(...)` | a `LiquidGlassTheme.merge` with `LiquidGlassFallback.always` above the layer |
| `LiquidGlass.withOwnLayer(settings: s, ...)` | `LiquidGlassLayer(settings: s, child: LiquidGlass(...))` |
| `LiquidGlass.auto(...)` | `LiquidGlass(...)` under a layer. `LiquidGlassLayer.maybeSettingsOf` is null where there is none |
| `LiquidGlassLayer.existsIn(context)` | `LiquidGlassLayer.maybeSettingsOf(context) != null` |
| `LiquidGlassCapture(...)` | its child. Glass over glass works without it |
| `GlassGlow(...)`, `LiquidStretch(...)` | gone, the renderer animates nothing. Drive [live glass](renderer/live) yourself, or take the controls of `apple_liquid_glass` |
| `Offset.withResistance(r)` | `offset * (1 / (1 + offset.distance * r))` |

Three changes are easy to miss because the code may still compile:

- Every `LiquidGlass` inside a `LiquidGlassBlendGroup` blends. Move one that should not out of the group.
- `LiquidGlass.shape` is nullable, and null on live glass.
- `borderRadius` still exists on the rounded shapes, and is a `BorderRadius` you read. The number
  goes to the constructor as `radius`.

The values no longer have `props`, `toJson` or `fromJson`. They still compare by value. `LgrLogs` is gone,
and the `logging` dependency with it.

The beta asks for Flutter 3.47 or later.

## Coming from 0.2

The first `1.0.0-dev` releases renamed most settings of 0.2.x. This table skips them and goes straight to
the beta:

| 0.2.x | Now |
| --- | --- |
| `glassColor` | `LiquidGlass.tint` |
| `thickness` | `LiquidGlassCustomSettings.refractionHeight` |
| `refractiveIndex` | `LiquidGlassCustomSettings.refractionAmount`, a length and not an index: choose it by eye |
| `blur` | `LiquidGlassCustomSettings.blur` |
| `saturation` | `LiquidGlassDirectColorModel.saturation` |
| `visibility` | `LiquidGlassVisibility` around the glass |
| `chromaticAberration` | `LiquidGlassLens.dispersion` |
| `lightIntensity` | `LiquidGlassDirectColorModel.glintStrength` |
| `lightAngle`, `ambientStrength` | gone |

## After the upgrade

Turn on [the composer](renderer/composer). It is new and off by default. On a Pixel 6a it took 44 to 60 %
off the GPU time of a list scrolling under glass.
