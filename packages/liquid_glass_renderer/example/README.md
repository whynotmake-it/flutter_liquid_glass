# liquid_glass_renderer examples

Two programs, both run from the repository root. Use `flutter devices` to pick
an iOS or Android Impeller device instead of `macos`.

`lib/main.dart` is the short program to start from: one `LiquidGlassLayer`
over a list that scrolls, a glass title, and two shapes in a
`LiquidGlassBlendGroup` that melt into one when you drag one onto the other.
Before `runApp` it installs the optional composer and precaches the shaders.

```sh
cd packages/liquid_glass_renderer/example
flutter run --enable-impeller --enable-flutter-gpu -d macos
```

`lib/playground_main.dart` is the settings playground:

```sh
cd packages/liquid_glass_renderer/example
flutter run -t lib/playground_main.dart --enable-impeller --enable-flutter-gpu -d macos
```

## The playground

The stage fills the window and shows glass over backdrops that page
horizontally and scroll vertically, so the glass moves over real content: a
photo feed, a night page, a long article and a grid. The settings button in
its top trailing corner opens a settings sheet
([`stupid_simple_sheet`](https://pub.dev/packages/stupid_simple_sheet)) that
floats beside the stage on wide windows and rises to half height on phones.
The stage stays interactive while the sheet is open, and scrolling the sheet
past its top drags it closed. The sheet controls:

- **Scene**: everyday controls, shapes that merge in a `LiquidGlassBlendGroup`,
  light, dark, clear and tinted glass blending in one layer, and
  `LiquidGlassLoupe`s magnifying the backdrop.
- **Material**: the Regular, Clear and Loupe presets in light or
  dark. The Liquid Glass slider sets
  `LiquidGlassSettings.sliderPosition`, which the preset's frost and haze
  follow. The loupe ignores it, as on iOS.
- **FakeGlass** instead of the full renderer, plus **Refraction** and
  **Lighting** controls. **Copy as Dart** puts the current
  `LiquidGlassSettings` on the clipboard.

All glass on the stage, including the settings button, renders in a single
`LiquidGlassLayer`; each loupe brings its own. The sheet has no glass and only
exists while it is open.

For a deterministic grid backdrop and a fixed blur (useful for screenshots):

```sh
flutter run -t lib/playground_main.dart -d macos \
  --dart-define=LIQUID_GLASS_EXAMPLE_TEST_BACKGROUND=true \
  --dart-define=LIQUID_GLASS_EXAMPLE_TEST_BLUR=0
```

Other entry points:

- `integration_test/benchmark_test.dart`: the benchmark harness, see
  [`tool/README.md`](tool/README.md).
- `--dart-define=LIQUID_GLASS_DEBUG_GEOMETRY=true` on the playground paints the
  geometry textures instead of glass.

The photographic backdrops in `assets/backdrops/` are AI-generated for this
example.
