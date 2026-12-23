# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Flutter monorepo for implementing liquid glass/frosted glass effects in Flutter applications. The project uses Melos for managing multiple packages and requires Impeller (Flutter's new rendering engine) - Skia is not supported.

**Packages:**
- `liquid_glass_renderer`: Core package for rendering liquid glass effects with custom shaders
- `apple_liquid_glass`: WIP wrapper that currently just re-exports `liquid_glass_renderer`
- `liquid_glass_adaptive_brightness`: unpublished, experimental light/dark estimate of the content behind a widget; independent of the renderer

**Platform Support:**
- Liquid glass: iOS, Android, macOS, Windows, Linux (Impeller and Flutter GPU)
- Fake glass only: Web

## Common Commands

### Package Management
```bash
# Bootstrap the workspace (run after cloning)
melos bootstrap

# Get dependencies for all packages
melos clean && melos bootstrap
```

### Development
```bash
# Run code generation for all packages
melos run generate

# Run code generation for specific package
melos run generate:select

# Analyze all packages (concurrency=1 to avoid crashes on low-end machines)
melos run analyze
```

### Testing
```bash
# Run all tests (requires --enable-impeller flag)
melos run test

# Run tests for specific packages
melos run test:select

# Run tests without golden tests (useful for PRs without golden label)
melos run test-without-goldens

# Update golden test images (on macOS 27.2.1 or 27.0.1, see Testing > Golden Tests)
melos run update-goldens

# Generate coverage for all packages
melos run coverage
```

### Versioning
```bash
# Version all packages (without git tags)
melos run version-all

# Standard melos versioning with git tags
melos version
```

### Running the Example App
```bash
cd packages/liquid_glass_renderer/example
# The short program (lib/main.dart)
flutter run --enable-impeller --enable-flutter-gpu
# The playground
flutter run -t lib/playground_main.dart --enable-impeller --enable-flutter-gpu
```

## Architecture

### Rendering Pipeline

`liquid_glass_renderer` has four libraries, each a folder of `lib/src/`: `painting`
(values: shapes, settings, appearance, the look a glass wears and the recipe values it
draws) < `rendering` (render objects and layers, and `GlassFrames`, which drives each
view's glass); `ios27` (the iOS 27 laws: the recipe a look draws at each size and setting,
the looks, the lifted lens's law, and `resolveGlass`) sits on `painting` alone; `widgets`
sits on `painting`, `rendering` and `ios27`, and is the one library that names a
platform's law: rendering draws whatever values a look gives it (the `ios27-law` ban).
`painting`, `rendering` and `widgets` each sit behind one library file that lists only its
public API; `ios27` has none. `test/layer_rules_test.dart` holds the order;
`liquid_glass_renderer.dart` exports `painting` and `widgets`. Every glass and backdrop
filter layer reads its own backdrop (`DirectReads`); `GlassFrames.install` takes another
planner. The renderer animates nothing (no tickers, no gestures): motion belongs to the
widget libraries on top, which drive glass through `LiquidGlass.live` frames.

One frame of glass:

1. **Widgets** (`lib/src/widgets/`): `LiquidGlassLayer` is one glass: its sealed
   `LiquidGlassSettings` (the iOS 27 kinds, the three lifted lenses, `custom`) resolve under
   the nearest `LiquidGlassTheme` (appearance, contrast, slider, Reduce Transparency, the
   fake-glass `LiquidGlassFallback`) into the internal values the render objects take
   (`resolveGlass`, `ios27/resolve_glass.dart`, into a `ResolvedGlass`: `GlassOptics`,
   `GlassAppearance`, `ShapeShadow`, and a lens's optics law, `GlassLensLaw` for the lifted
   lenses, worn at its short side once its shapes commit). `LiquidGlass` is a shape with a tint. Both build the internal `RawGlassLayer`
   and `RawGlass`, which the renderer's tests and the example's benchmark use directly.
   `LiquidGlassBlendGroup` fuses nearby shapes (at most 16 per draw,
   `geometryMaxShapesPerDraw`); fake glass is the same layer drawn from backdrop filters.
2. **Frames** (`lib/src/rendering/glass_frames.dart`): `GlassFrames` is a child
   `PipelineOwner` of the view's owner, flushed after the view's paint and before any scene
   is built, where it asks its planner to plan. `DirectReads` prepares every site, so that
   it reads where it lies this frame; each glass and each backdrop filter layer reads its
   own backdrop. The backdrop glass shows is never a frame late.
3. **Geometry** (`lib/src/rendering/geometry_tiling*.dart`,
   `flutter_gpu_geometry_renderer*.dart`, `gpu/tile_*_fragment.glsl`): a Flutter GPU atlas.
   `Tiling` cuts a layer's buffer into 16 x 16 tiles and draws only the tiles near an
   edge, one RGBA16F texel per buffer pixel (R: distance to the edge, positive inside; GB:
   the direction the surface faces; A: half the shape's shorter side). Outside and deep
   tiles point at shared constant blocks through a table. Where fused shapes differ in
   look, the same pass writes their looks beside the atlas. Glass of one shape with no look
   of its own that does not lean (`geometryKindOf`) skips the atlas and works its shape
   out in the final shader (`shape_geometry.glsl`).
4. **Final shader** (`liquid_glass_final_render_core.glsl`): refraction, blur, lighting
   and color, compiled into the variants `FinalShaderVariant.all` lists (one
   `liquid_glass_final_render*.frag` stub of defines each). They are not in `pubspec.yaml`'s
   `flutter.shaders` (they can't compile to SkSL, which fails Skia/web builds):
   `hook/build.dart` compiles them to `build/shaderbundles/*.iplr` via impellerc.
   `test/shader_registers.txt` holds their Mali register counts. The recipe model's face,
   bleed, tint, highlight, ring and specular are `recipe_face.glsl` and its edges
   `recipe_edges.glsl`, included by the variants that shade recipes
   (`FinalShaderModels.recipe`); the direct model's rim is `rim_light.glsl`.

### Key Components

- **Shapes** (`lib/src/painting/liquid_shape.dart`): RoundedSuperellipse, Oval, RoundedRectangle
- **Settings** (`lib/src/painting/liquid_glass_settings.dart`): the glass of a layer, one value; the optics it resolves to are `GlassOptics` (`glass_optics.dart`, with the blur laws)
- **Theme** (`lib/src/widgets/liquid_glass_theme.dart`, `lib/src/painting/liquid_glass_theme_data.dart`): the system state and the fake-glass policy, the one owner of both
- **Fake glass** (`lib/src/rendering/consolidated_fake_glass_layer.dart`): backdrop filters instead of the glass shader
- **LiquidGlassBackdropFilter** (`lib/src/widgets/liquid_glass_backdrop_filter.dart`, `lib/src/rendering/render_backdrop_filter.dart`): a `LiquidGlassFilterEffect` (frost, image filter or an app's shader, `LiquidGlassFilterEffect.shader`) in its bounds
- **LiquidGlassGlow** (`lib/src/painting/liquid_glass_glow.dart`): the touch glow a widget sets on its glass frame by frame
- **Color models** (`lib/src/painting/glass_color_model.dart`: the direct model and `GlassLook`, whose `recipeAt` gives what glass draws at its size; the iOS 27 looks in `lib/src/ios27/ios27_looks.dart`; the public faces of custom glass in `liquid_glass_color_model.dart`): the iOS 27 models follow the size of the glass that wears them: inside the package an appearance is worn at a shape's size (`WearAppearance.wear` and `WearColorModel.wornAt`, `lib/src/rendering/appearance.dart`; a drawn extension lives in rendering unless painting reads it), which gives the model of the shape's shorter side, a control's up to 64 pt, a panel's from 160 pt. Each shape resolves its own look in real glass and in fake glass, so a shape's look never depends on the other shapes of its layer and does not jump when a fake glass shape fades into a filter of its own (`appearance_size_independence_test.dart`). Keep it that way: no layer-wide size response. The blur is the one exception: a layer reads one backdrop, blurred at its smallest shape's size (`wornShortSide`) and as its first shape's color model blurs and fills (the layer's `_blurModel`; the public API gives a layer one color model); fake glass blurs each shape by its own model. The other exception is a declared limit: a layer shades at most three iOS 27 looks, and glass past them draws with the nearest one (`colorModelSlots`).

### Performance Considerations

`gpu.Texture` cannot be disposed ([Flutter issue #138627](https://github.com/flutter/flutter/issues/138627)), so atlases placed between two flushes share a page, and a page is drawn over again only `FlutterGpuGeometryRenderer.reuseAfterFrames` frames after its last atlas was released.

**When working on performance:**
- Minimize LiquidGlassLayer and LiquidGlassBlendGroup pixel coverage
- Limit number of blended shapes (each adds computational load)
- Moving a shape of a LiquidGlassBlendGroup against the others redraws the group's atlas; the group moving as one only moves its mapping

## Code Generation

The project uses `build_runner` for code generation. Always run `melos run generate` after modifying files that require codegen (annotated classes, JSON serialization, etc.).

**Pre-commit hook**: The melos version command automatically runs `melos run generate` before committing.

## Testing

### Golden Tests
Golden tests verify visual output and are tagged with `golden` in `dart_test.yaml`. They only run:
- On main branch
- On PRs labeled with "goldens"
- On macOS 27 only, against references rendered by `flutter test --update-goldens` on macOS 27.2.1 (26B131, arm64); the golden job's `xcode-27` image is macOS 27.0.1 (26A434), which draws the same pixels (see `.github/workflows/main.yaml`)

**Regenerating goldens:** GPU output differs between hosts, so regenerate references only on macOS 27.2.1 or 27.0.1. On such a machine run:

```bash
melos run update-goldens
```

On another macOS version, first capture the goldens with `--dart-define=GOLDEN_CAPTURE=<dir>` and compare their pixels with the references: if they differ, references rendered there fail on the `xcode-27` golden job.

All tests must use the `--enable-impeller` flag since Skia is not supported.

### Device Tests

`example/integration_test/*_test.dart` (all but `benchmark_test.dart`) run shared tests
on a Mac (Metal) and check what flutter_tester cannot render faithfully. `device_tests.dart` starts them as `test/flutter_test_config.dart` starts the
host's. Run them after changing how glass reads or composites its backdrop, one target at
a time:

```bash
cd packages/liquid_glass_renderer/example
flutter drive --driver=test_driver/backdrop_seed_driver.dart \
  --target=integration_test/visibility_frame_device_test.dart -d macos \
  --enable-impeller --enable-flutter-gpu
```

They run behind the apps in use: a build from `integration_test/` never comes to the front
and draws with its window unseen (`RUNS_UNSEEN` in `macos/Runner/Configs/AppInfo.xcconfig`),
so `Failed to foreground app` in their log is expected. The benchmark's window stays on the
screen.

### Test Structure
- Tests are in `packages/*/test/` directories
- Test config: `dart_test.yaml` at root and package level
- Uses `alchemist` for golden testing
- Coverage reports generated with `whynotmake-it/dart-coverage-assistant`

## CI/CD Workflows

- **main.yaml**: Runs analysis, tests, and golden tests
- **version.yaml**: Automated versioning with melos
- **tag-release.yaml**: Creates GitHub releases from tags
- **benchmark.yaml**: Performance benchmarking

## Debugging

Set `debugPaintLiquidGlassGeometry = true` (exported from `rendering.dart`) to visualize the geometry instead of the glass effect. Only works in debug mode.

## Shader Development

Shader source files are in `packages/liquid_glass_renderer/lib/assets/shaders/`:
- Main shader files: `*.frag`
- Shared utilities: `*.glsl` (`render.glsl`, `liquid_glass_final_render_core.glsl`, `shape_sdf.glsl`, the shapes' distances for real glass and fake glass alike; Flutter GPU includes in `gpu/`: `sdf.glsl`, `geometry_encoding.glsl`)
- `shader_constants.glsl`, the `*_lanes.glsl` files, the `liquid_glass_final_render*.frag` stubs, the `gpu/tile_*_fragment.glsl` stubs and `liquid_glass_renderer.shaderbundle.json` are generated from `lib/src/painting/shader_constants.dart`, `FinalShaderVariant` and `AtlasShader`, where the numbers, uniform layouts and variants Dart and the shaders share live. Don't edit them: change the table and run `flutter test --enable-impeller --enable-flutter-gpu --dart-define=UPDATE_SHADER_CONSTANTS=true test/shader_constants_test.dart test/src/final_shader_variant_test.dart test/src/atlas_shaders_test.dart`
- Flutter GPU shaders are built by `hook/build.dart` from the shaderbundle json

The shaders `pubspec.yaml` lists (`fake_glass_surface.frag`, `fake_glass_field_surface.frag`, `bent_content.frag`) are compiled by the Flutter tool (they support SkSL for Skia/web). The `liquid_glass_final_render*` shaders are compiled by `hook/build.dart` into `build/shaderbundles/*.iplr` for all Impeller runtime stages and loaded via `FragmentProgram.fromAsset`. Edit `.frag` files and run `flutter run` to hot reload changes (though shaders typically require full restart).
