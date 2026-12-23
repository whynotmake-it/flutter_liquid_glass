---
name: liquid-glass-renderer-upgrade
description: >-
  Use when upgrading an app from liquid_glass_renderer 1.0.0-dev.2 or
  1.0.0-dev.3 to the beta, or when code fails to compile against the beta
  with names such as LiquidGlassAppearance, FakeGlass, LiquidGlass.withOwnLayer,
  LiquidGlass.auto, GlassGlow, LiquidStretch, LiquidGlassCapture or
  ios27RegularFrost: what dart fix does and the changes it leaves to a hand.
---

# Upgrading to the liquid_glass_renderer beta

## Steps

1. Raise the constraint in `pubspec.yaml`, then run `flutter pub get`.
2. Run `dart fix --apply`. It makes the renames in the package's
   `lib/fix_data.yaml`.
3. Make the changes under "By hand" until `flutter analyze` is clean.
4. Look at the app on a device. iOS 27 regular glass now casts a shadow, and
   glass draws fake glass on slow GPUs by default.

## By hand

A layer is now one glass. Its `settings` are one value, and a shape picks only
its outline and tint.

- `dart fix` leaves a `const LiquidGlass.grouped(...)` call. Change it to
  `LiquidGlass(...)`.
- It also leaves a `BackdropKey` made only for the glass. Delete it.
- iOS 27 glass is `LiquidGlassSettings.ios27Regular()` or `ios27Clear()`, with
  no numbers. The appearance comes from the theme. `ios27RegularFrost()` and
  `ios27ClearFrost()` are gone. Glass that blurs by a number of its own is
  custom glass.
- Other glass becomes `LiquidGlassSettings.custom(colorModel: ...)`:
  - `refractionHeight`, `refractionAmount` and `refractionFitsShape` carry
    over.
  - `frost` becomes `blur`.
  - `backdropShrink` and `dispersion` go into
    `lens: LiquidGlassLens(shrink: ..., dispersion: ...)`.
  - `highlight`, `contourStrength`, `contourDirectionality` and
    `bevelShadowStrength` go into the face,
    `LiquidGlassColorModel.direct(...)`.
- `tintAmount` becomes the theme's `sliderPosition`, and `brightness` the
  theme's `brightness`. Set both with `LiquidGlassTheme.merge(...)` above the
  glass.
- `LiquidGlassSettings` has no getters and no `copyWith`. Read and copy custom
  glass through `LiquidGlassCustomSettings`.
- `LiquidGlassAppearance`, `LiquidGlassLayer.defaultAppearance` and
  `LiquidGlass.appearance` are gone:
  - A tint is `LiquidGlass(tint: ...)`.
  - The color model goes into the layer's settings. Shapes that wore other
    color models go on layers of their own.
  - A shape's visibility is a `LiquidGlassVisibility` around it, or
    `visibility` on its live frame.
- `LiquidGlass.shadows` is gone. Custom glass lists `LiquidGlassShadow`s.
  `ios27Regular(castsShadow: false)` keeps regular glass without a shadow.
- `LiquidGlassLayer(fake: true)` becomes
  `LiquidGlassTheme.merge(fallback: LiquidGlassFallback.always)` above the
  layer. `FakeGlass` and `FakeGlass.inLayer` are gone. Use a `LiquidGlass` in
  a `LiquidGlassLayer` under that theme. To keep full glass on slow GPUs, pass
  `fallback: LiquidGlassFallback.whereUnavailable`.
- `LiquidGlass.withOwnLayer(settings: s, ...)` becomes
  `LiquidGlassLayer(settings: s, child: LiquidGlass(...))`.
  `LiquidGlass.auto(...)` becomes a `LiquidGlass(...)` under a layer.
- Every `LiquidGlass` inside a `LiquidGlassBlendGroup` now blends. Move a
  shape that should not blend out of the group.
- `GlassGlow`, `GestureMode`, `LiquidStretch`, `RawLiquidStretch` and
  `GlassGlowLayer` are gone. Drive glass from your own motion with
  `LiquidGlass.live` frames and their `LiquidGlassGlow`, or use a widget
  library on the renderer.
- Remove `LiquidGlassCapture` and keep its child.
- `LgrLogs` is gone, with the `logging` dependency.
- `LiquidGlassBlendGroup.maxShapesPerLayer` is gone. The limit is still 16.
- `LiquidGlassLayer.existsIn(context)` becomes
  `LiquidGlassLayer.maybeSettingsOf(context) != null`.
- `Offset.withResistance` is gone. Write
  `offset * (1 / (1 + offset.distance * resistance))`.
- Values no longer mix in `Equatable`. `props` is gone, and `==` still
  compares. `toJson` and `fromJson` are gone.
- `LiquidGlassColorModel(parameters)` and its parameter types are gone.
- `borderRadius` on the two rounded shapes is a `BorderRadius`. The number is
  `radius` or `topRadius`.
- `LiquidGlass.shape` is nullable. It is null on a `.live` glass.

## After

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
