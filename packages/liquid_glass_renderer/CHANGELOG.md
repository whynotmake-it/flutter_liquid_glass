## 1.0.0-beta.1

> Note: This release has breaking changes.

The beta reworks the `1.0.0-dev` API around one idea: a layer is one glass.
`dart fix --apply` makes the renames; the README's "Upgrading from
1.0.0-dev.2 or dev.3" lists the changes that need a hand.

### Breaking changes

- **A layer is one glass.** `LiquidGlassSettings` is one sealed value:
  `ios27Regular()`, `ios27Clear()`, the lifted lenses (`ios27Lens`,
  `ios27SwitchThumb`, `ios27SliderThumb`) or `custom(colorModel: ...)` with
  refraction, a `LiquidGlassLens`, a fixed `blur` and `LiquidGlassShadow`s.
  A shape picks only its outline and its `tint`. `LiquidGlassAppearance`,
  `LiquidGlass.appearance`, `LiquidGlass.shadows`,
  `LiquidGlassLayer.defaultAppearance` and the frost presets are gone.
- **System state lives in `LiquidGlassTheme`:** the appearance, Increase
  Contrast, the Liquid Glass slider (was `tintAmount`), Reduce Transparency
  and where fake glass draws (`LiquidGlassFallback`, was
  `LiquidGlassLayer(fake: true)` and `FakeGlass`). By default glass now
  draws fake glass on slow GPUs too (`whereWeak`).
- **iOS 27 regular glass casts iOS 27's shadow**
  (`ios27Regular(castsShadow: false)` casts none).
- **The renderer animates nothing.** `GlassGlow`, `GestureMode`,
  `LiquidStretch`, `RawLiquidStretch` and `GlassGlowLayer` are gone: drive
  glass with `LiquidGlass.live` frames and their `LiquidGlassGlow`, or use a
  widget library such as `apple_liquid_glass`.
- **Where glass draws is where the tree puts it.** `LiquidGlass.grouped`,
  `LiquidGlass.withOwnLayer`, `LiquidGlass.auto`, `LiquidGlassCapture`,
  `useBackdropGroup` and `backdropKey` are gone; every `LiquidGlass` inside a
  `LiquidGlassBlendGroup` blends.
- **Renames:** `LiquidGlassSettings.of` to `LiquidGlassLayer.settingsOf`,
  `LiquidGlass.precache()` to `precacheLiquidGlass()` (which returns a
  `LiquidGlassSupport`), `borderRadius:` to `radius:` on the rounded shapes,
  `ios27RegularLight()` and `ios27RegularDark()` to `ios27Regular()`.
- **Libraries.** The main import holds `painting.dart` and `widgets.dart`;
  `rendering.dart` (with `debugPaintLiquidGlassGeometry`) and `composer.dart`
  import by name.
- **Removed:** `LgrLogs` and the `logging` dependency, `Equatable` on the
  values, `toJson` and `fromJson`, `LiquidGlassColorModel(parameters)`,
  `Offset.withResistance`, `LiquidGlassLayer.existsIn` and
  `LiquidGlassBlendGroup.maxShapesPerLayer`.

### New

- **The frame composer** (`composer.dart`, opt-in with
  `installLiquidGlassComposer()`): glass and backdrop filters draw from
  copies of the layers under them instead of reading the backdrop, glass
  that lies together shares one copy, glass at rest over a still page is
  shaded once, beside a video too, and a frame with no backdrop read skips
  Impeller's offscreen pass. Glass on a page that says it is opaque
  (`LiquidGlassGroundLayer`, in `rendering.dart`) slides along with it as it
  was drawn. Measured on a Pixel 6a: glass-heavy
  screens took 43 to 70 % less GPU time. `LiquidGlassFrameReports` tell what
  each frame's glass read and cost, `debugWarnLiquidGlassBackdropReads`
  names glass that keeps reading the backdrop or stays half faded under an
  `Opacity`,
  `LiquidGlassUnderlay.registerLayer` teaches the composer a layer type, and
  `registerRenderObjects` a layout of your own, so that list rows built with
  it share a read.
- **`LiquidGlassBackdropFilter`:** frost, an image filter or your own
  shader (`LiquidGlassFilterEffect`) under a panel, drawn from the same
  copies as glass.
- **`LiquidGlass.live` and `LiquidGlassLayer.live`:** glass whose shape,
  tint, visibility and glow follow a listenable frame by frame, with no
  rebuild.
- **`LiquidGlassField.fromPath`:** glass of any closed outline.
- **The iOS 27 kinds are worn at each shape's size**, follow the slider, and
  draw iOS 27's Reduce Transparency look.
- **A geometry atlas on Flutter GPU:** a layer renders any number of shapes,
  at most 16 of them blending or touching; only the tiles near an edge are
  drawn, and a group moving as one only moves its mapping.
- **Windows and Linux** draw full glass on Impeller.
- `precacheLiquidGlass(warmUp: true)` creates the GPU pipelines offscreen
  before the first glass frame.
- `dart fix` data for every rename from `1.0.0-dev.3`.
- Agent skills (`dart run skills@ get`): setting up glass, its cost, and
  upgrading.

## 1.0.0-dev.3

 - **FIX**(deps): restore the Dart SDK upper bound (#272).

    pub.dev rejects published packages without an upper SDK bound, which
    broke the release dry run after #264. Cap at the next major version.

 - **FIX**(deps): loosen sdk constraint to support modern dart versions (#264).
 - **FIX**(liquid_glass_renderer): skip glass shapes their ancestors don't paint (#255).

## 1.0.0-dev.2

 - **PERF**(liquid_glass_renderer): keep the FakeGlass filter while its blur holds (#250).

    Key the consolidated layer's shared filter cache on the blur sigma the
    layer's short side produces, not on the short side itself, so an animated
    size that leaves the sigma alone keeps the filter object and its backdrop
    saveLayer.

 - **PERF**(liquid_glass_renderer): crop backdrop blurs with a seeded pass (#248).

    Impeller crops a backdrop blur to where it is needed only when the blur is
    the outermost filter, so a glass's compose(blur, shader) blurred the whole
    backdrop. Paint each glass's filter inside a small pass seeded by a plain blur
    (or an identity where Impeller would not crop the blur), and run only what
    follows the blur over that pass.
    
    Seeded passes are on wherever Impeller renders, except under flutter test
    (flutter_tester renders them wrongly) and inside a LiquidGlassCapture, whose
    own pass already holds the backdrop. Every seed reads the backdrop for itself
    unless the glass was given a backdrop key. Pass sizes are bucketed so
    Impeller can reuse their render targets; the bucket sizes live in
    PixelBuckets.

 - **PERF**(liquid_glass_renderer): draw only the low-res matte near the shapes (#249).

    When the texels near a shape are at most 90% of the low-res matte, clear
    the texture to "far outside" and limit the geometry draw to those texels
    with a scissor. The clear writes the same value the shader writes for a
    texel far from every shape, so the matte doesn't change.

 - **PERF**(liquid_glass_renderer): render the geometry matte at low resolution (#252).

    The geometry pass now draws a low-res matte: one RGBA16F texel for every
    4 x 4 block of matte pixels (2 x 2 below a device pixel ratio of 2). Each
    texel holds the distance to the edge, the direction the surface faces
    (shortened where refraction should be weaker) and half of the shape's
    shorter side. The final shader reads it with linear filtering, which blends
    the four nearest texels, and computes the antialiased edge, the refraction
    and the rim lighting for each pixel. The geometry pass does about 16x less
    work per change (4x at a scale of 2). The old full-resolution matte and
    displacement_encoding.glsl are gone.
    
    The final shader also skips the surface direction, the rim lighting and
    vibrancy wherever they would add nothing.
    
    Goldens of real glass are regenerated on macOS 27.0.1 (26A434).

 - **PERF**(liquid_glass_renderer): keep shadow layer bounds on pixel buckets (#251).

    Expand the shadow save layers' bounds to pixel buckets, so an animated
    shape keeps one render target size instead of allocating a new one every
    frame. The bounds only limit the layer, so no pixel changes.

 - **FIX**(liquid_glass_renderer): keep a glass's look independent of the other shapes in its layer (#253).
 - **FIX**(liquid_glass_renderer): decode exterior edge distance without a ternary on Mali Vulkan (#246).

    On Mali GPUs under Vulkan (Pixel 8 / Tensor G3, Pixel 9 Pro / Tensor G4), the ternary in decodeSignedEdgeDistance returns 0 for an empty matte texel (B = 0) instead of -exteriorRange. Every pixel of the filter bounds outside the shape then passes the early return with materialAlpha 0.5 and renders as half-covered material: tint, contour and bevel shadow fill the whole bounding rectangle. Metal and Impeller OpenGL ES render correctly. Selecting the range with step()/mix() decodes correctly on all three.


## 1.0.0-dev.1

A rendering release with no public API changes.

- Tighten the iOS 27 material fit: light/dark color transfer and the frost
  size response now follow the pinned captures from 63 pt controls through
  150 pt material cards. Small-size transmittance/lift/chroma are pre-blended
  on the CPU, so the shader needs no extra uniform slot.
- Use the measured soft glint plateau (`0.6`) instead of overexposing the
  first pixel inside the silhouette, and make the merged-shape glint match the
  same rim profile.
- Damp refracted displacement by the blended SDF gradient length at matte
  bake time, removing the over-bright caustic at concave merged seams without
  adding a per-frame pass.
- Draw FakeGlass highlights in a separate additive pass. The glint adds light
  instead of replacing the translucent face and can keep extended-range
  headroom on EDR targets; the pass exits before contour/bevel work.
- Remove the Reduce Motion reference captures and point the harness at the
  motion-off set. Drop brittle tests that asserted tuned defaults, exact
  color constants, shader source strings, or uniform packing.

## 1.0.0-dev.0

> Note: This release has breaking changes.

A rewrite of the renderer on Flutter GPU, fitted against iOS 27 Liquid Glass.
It replaces the `0.2.x` API without deprecations. This is an experimental
prerelease; APIs and rendering may still change.

### Breaking changes

- **Requirements.** Full glass needs Impeller and Flutter GPU
  (`--enable-flutter-gpu`, `FLTEnableFlutterGPU`, or
  `io.flutter.embedding.android.EnableFlutterGPU`). Everywhere else layers
  render `FakeGlass`. The minimum Flutter version is 3.47.0.
- **Settings are split.** `LiquidGlassSettings` keeps the optics and lighting
  shared by a layer. Color and visibility move to the new per-shape
  `LiquidGlassAppearance`, set on a `LiquidGlass` or as a layer's
  `defaultAppearance`.
- **Renamed and replaced settings:**
  - `glassColor` becomes `LiquidGlassAppearance.tint`.
  - `saturation` becomes `LiquidGlassColorModel.direct(saturation: ...)`.
  - `visibility` moves to `LiquidGlassAppearance.visibility` and the new
    `LiquidGlassVisibility` widget.
  - `blur` becomes `frost`, a blur sigma in logical pixels.
  - `thickness` becomes `refractionHeight`, the width of the refracting bevel.
    `0` now means flat glass instead of no glass.
  - `refractiveIndex` becomes `refractionAmount`, the displacement in logical
    pixels at the silhouette, falling off across the bevel as a quarter
    circle.
  - `chromaticAberration` becomes `dispersion`, and defaults to `0`.
  - `lightIntensity` becomes `highlight`. `1` now matches the iOS 27 glint on
    an iPhone.
  - `lightAngle` and `ambientStrength` are removed; the light direction is no
    longer configurable.
- **`LiquidGlassSettings.figma` is removed for now.** It may come back in a
  later release.
- **Children always paint above the glass.** `glassContainsChild` is removed
  from every `LiquidGlass` constructor. Children are clipped to the shape but
  never blurred, tinted or refracted.
- **No `Opacity` between a layer and its shapes.** It only faded the
  children, not the glass. Use `LiquidGlassVisibility` or
  `LiquidGlassAppearance.visibility`. `Opacity` above a whole
  `LiquidGlassLayer` still works.
- **New defaults.** Glass renders with a 20 pt bevel, 60 pt edge
  displacement, 2.1 pt frost and the rest of the light iOS 27 regular glass
  settings, plus the iOS 27 regular appearance for the platform brightness,
  so unconfigured glass looks different from `0.2.x`. These defaults may be
  retuned before 1.0; the `ios27*` presets track iOS 27. Preset and default
  frost is raised further on the device so Impeller downsamples the blur pass,
  capped at the 2x value; an explicit `frost` is used as given.
- **Dark regular glass is size-independent.** The fitted
  `GlassColorParameters.ios27Dark` transmittance no longer blends a small- and
  a large-side curve by the shape's short side, which the layer could only
  feed as the smallest shape's short side. Both curves are replaced by their
  equal-weight midpoint, so small shapes render slightly darker and large
  shapes slightly lighter. Other presets are unchanged.
- **A smaller, closed public API.**
  - `LiquidShape` is `sealed`; `LiquidOval`, `LiquidRoundedRectangle` and
    `LiquidRoundedSuperellipse` are `final`: the set of shapes is closed and
    `switch`es over a `LiquidShape` are exhaustive, so adding a shape later is
    a compile-time error rather than silently falling through. The glass
    ignores a shape's `side`.
  - `LiquidGlassSettings`, `LiquidGlassAppearance` and `LgrLogs` are `final`.
  - `LiquidGlass.grouped` and `LiquidGlass.withOwnLayer` no longer take
    `blendGroupLink`, and the `grouped`, `blendGroupLink` and
    `ownLayerConfig` fields are gone from `LiquidGlass`.
  - `FakeGlass` and `FakeGlass.inLayer` no longer take
    `backdropHandledByLayer`.
  - `LiquidGlassBlendGroup.of` and `maybeOf` and the
    `LiquidGlassSettings.effective*` getters are internal.
  - `LiquidGlassAppearance` keeps only `tint`, `visibility` and `colorModel`.
    Its `saturation`, `transmissionGamma` and `vibrancy` are removed and move
    onto `LiquidGlassColorModel.direct(saturation:, transmissionGamma:,
    vibrancy:)`; the iOS 27 models carry the whole transfer in their fitted
    parameters.
  - There is one regular glass preset, as in SwiftUI: the identical
    `LiquidGlassAppearance.ios27Toolbar*` presets are removed, and
    `LiquidGlassSettings.ios27Toolbar*` are renamed to `ios27Regular`,
    `ios27RegularLight` and `ios27RegularDark`.
  - Experimental, and may change before 1.0: every `toJson`/`fromJson` and
    `LgrLogs`.

### New features

- **iOS 27 presets.** `ios27Regular` and `ios27Clear` on both
  `LiquidGlassSettings` and `LiquidGlassAppearance` (with light and dark
  variants of regular), fitted against captures of Apple's glass in light and
  dark.
- **The Liquid Glass slider.** `LiquidGlassSettings.tintAmount` takes the
  position of the iOS 27 Settings slider, from Clear (`0`) to Tinted (`1`). It
  moves the iOS 27 wash and border along fitted curves, and the presets derive
  their blur from it through `LiquidGlassSettings.ios27RegularFrost` and
  `ios27ClearFrost`.
- **Color models.** `LiquidGlassColorModel`: the iOS 27 models turn
  one tint and its opacity into backdrop-dependent tones, with dark regular
  glass getting denser on larger shapes. The direct model exposes
  `saturation`, `transmissionGamma` and `vibrancy` for manual looks.
- **Bevel refraction.** `refractionFitsShape` (default `true`) shrinks the
  lens on small shapes like iOS 27 regular glass; clear glass keeps the full
  lens. `backdropShrink` shrinks the backdrop seen through the face and never
  enlarges it. The backdrop is sampled bilinearly so refracted lines don't
  snap to pixels.
- **Glint and rim lighting.** A glint that recolors the glass instead of
  adding white, with HDR headroom on wide-gamut surfaces; a dark border
  (`contourStrength`, `contourDirectionality`); and an inner shadow cast by
  the rim (`bevelShadowStrength`). The rim geometry is the fitted iOS 27 one
  and is not configurable.
- **Per-shape appearance in blend groups.** Each shape can have its own
  `LiquidGlassAppearance`; blended neighbors cross-fade where they meet
  without another backdrop capture.
- **Blending without bulges.** Shapes in a `LiquidGlassBlendGroup` keep shared
  straight edges straight and round only concave joins and bridges, as in
  iOS 27's `GlassEffectContainer`.
- **`LiquidGlassVisibility`** fades glass in a subtree: refraction, lighting,
  blur and children fade together. Nested scopes multiply, and a layer with
  no visible shapes stops sampling the backdrop.
- **`LiquidGlassCapture`** captures the backdrop once, only as large as the
  glass inside, so glass on glass (an indicator refracting its tab bar) no
  longer pays a second full-screen readback.
- **`LiquidGlass.auto`** renders on a parent layer if there is one and
  creates its own otherwise.
- **`LiquidGlass.precache()`** loads the shaders and warms the Flutter GPU
  pipeline before `runApp`, so the first glass on screen renders fully.
- **`backdropKey`** on `LiquidGlassLayer` shares a backdrop capture between
  layers explicitly.
- **Per-shape `shadows`**, cut out behind the translucent glass, also under
  blended shapes.
- **`FakeGlass` rework.** It renders at layer level with the same foreground
  order as full glass and keeps frost, tint, color response, glint, border,
  inner shadow, visibility and exterior shadows. Only refraction is missing.
  The web build compiles and renders `FakeGlass`.

### Performance

- Geometry mattes, coordinate mappings, image filters and static transforms
  are cached; geometry textures grow only when needed and are reused after one
  frame. Fragment work is clipped to the glass.
- Frost always uses Impeller's blur. Preset and default frost is raised per
  device so Impeller downsamples the blur pass: it picks a power-of-two
  downsample factor from the blur's device-space size and only downsamples
  above roughly 5.8 device pixels. The raise is capped at the 2x value (2.9
  logical pixels), since a full-resolution blur is cheap on 1x displays. An
  explicit `frost` is used as given.
- Debug builds log a warning when a frame makes more than one independent
  backdrop capture, and when a layer has more glass shapes than
  `LiquidGlassBlendGroup.maxShapesPerLayer` and drops the rest.
- The README documents performance best practices.

## 0.2.0-dev.4

> Note: This release has breaking changes.

 - **BREAKING** **FIX**: fake glass didn't render properly on skia and had bad specular highlights (#119).

## 0.2.0-dev.3

 - **FIX**: improve logging readability and names.
 - **FIX**: don't create intermediate images for geometry until it's settled.

    This should decrease memory consumption somewhat, as a layer with one animating geometry would create 2 images per frame before

 - **FEAT**: export `debugPaintLiquidGlassGeometry` (#111).

## 0.2.0-dev.2

 - **FIX**: glass was always grouped no matter which constructor was used.
 - **FIX**: one frame delay in geometry mattes.
 - **FIX**: link doesn't need to notify listeners, we can mark it dirty.

## 0.2.0-dev.1

> Note: This release has breaking changes.

 - **FIX**: adjust `LiquidGlassSettings` defaults to match the look more closely.
 - **FEAT**: cache geometry images as well to make sure we only run the geometry shader when absolutely necessary.
 - **DOCS**: mention Impeller requirement earlier in README.
 - **DOCS**: update README with newest changes and performance tips.
 - **BREAKING** **REFACTOR**: remove the unsupported experimental widget API.
 - **BREAKING** **REFACTOR**: renamed many constructors and default `LiquidGlass` to not creating its own layer.

    Please read the README to understand how to use this package.

 - **BREAKING** **REFACTOR**: `LiquidGlassShape`s now take a simple double as radius.
 - **BREAKING** **REFACTOR**: move `blend` setting from `LiquidGlassSettings` to `LiquidGlassBlendGroup`.
 - **BREAKING** **FEAT**: adjust fake glass light intensity.
 - **BREAKING** **FEAT**: rewrote rendering pass to use two passes.

    We now cache all geometry into textures first, then render liquid glass in a second pass.
    This allows us to save a lot of cycles while glass shapes are static.


## 0.1.1-dev.26

> Note: This release has breaking changes.

 - **FIX**: only run shader on bounding box pixels.
 - **FIX**: set alwaysNeedsCompositing correctly on `FakeGlass`.
 - **BREAKING** **REFACTOR**: change default blend value to 0 in `LiquidGlassSettings`.
 - **BREAKING** **REFACTOR**: move `fake` parameter to `LiquidGlassLayer` and make entire layer fall back to fake glass on Skia.
 - **BREAKING** **FEAT**: visibility parameter in `LiquidGlassSettings`.

    This can be used to scale all relevant properties of the liquid glass effect
    at once.
    
    If you have made glass appear and disappear manually before, you can now
    simply animate the visibility between 0 and 1.


## 0.1.1-dev.25

 - **FEAT**: add `fake` parameter to `LiquidGlass` to enable it to turn into `FakeGlass` dynamically (#103).

## 0.1.1-dev.24

 - **FIX**: import `@internal` from meta again (#102).
 - **FIX**: scrolling elements work again.
 - **FEAT**: add `FakeGlass.inLayer` which adopts settings from the nearest ancestor layer.

## 0.1.1-dev.23

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**: re-use generated geometry more aggressively (#98).

## 0.1.1-dev.22

> Note: This release has breaking changes.

 - **FIX**: reduce texture samples (#94).
 - **FEAT**: small performance wins in shader (#91).
 - **BREAKING** **REFACTOR**: remove `restrictThickness`.
 - **BREAKING** **FEAT**: rewrote the rendering process to use two passes.

    This significantly improves performance while glass elements
    are static on screen. Moving glass elements will still induce the same
    performance cost as before.

## 0.1.1-dev.20

 - **FIX**: `resistance` parameter didn't actually get used.

## 0.1.1-dev.19

> Note: This release has breaking changes.

 - **FIX**: revert matrix methods to support older Flutter versions again.
 - **FIX**: `TileMode.mirror` in `FakeGlass` blur.
 - **FEAT**: allow customizing `resistance` in `LiquidStretch`.
 - **FEAT**: expose `RawLiquidStretch` for custom pixel-based stretching.
 - **FEAT**: expose `Offset.withResistance` extension method.
 - **BREAKING** **FEAT**: `LiquidStretch` now bases its stretch on the child's size.

## 0.1.1-dev.18

 - **FIX**: removed unused transform from shader (#88).
 - **FIX**: render liquid glass correctly on all Android devices (#82 by @teociaps).

## 0.1.1-dev.17

 - **FEAT**: tried to improve the fidelity of fake light once more.

## 0.1.1-dev.16

 - **FIX**: import annotations from `package:meta` again.

## 0.1.1-dev.15

> Note: This release has breaking changes.

 - **FIX**: settling springs.
 - **FIX**: optimize some painting and transformations with early return.
 - **FEAT**: better specular on all platforms for `FakeGlass` (#83).
 - **BREAKING** **REFACTOR**: rename `StretchGlass` to `LiquidStretch`.

## 0.1.1-dev.14

 - **FIX**: `LiquidGlassLayer` breaks when no child glass widgets are found.

## 0.1.1-dev.13

 - **DOCS**: update README and add better disclaimer (#80).

## 0.1.1-dev.12

> Note: This release has breaking changes.

 - **FIX**: regression in how `LiquidGlass` applies transform to children.
 - **FEAT**: add `GlassGlowLayer` and `GlassGlow` widget for glow effects.
 - **FEAT**: add `StretchGlass` widget that can stretch its child with user gestures.
 - **FEAT**: add `FakeGlass` widget that aims to match `LiquidGlass` appearance while being much more performant.
 - **BREAKING** **REFACTOR**: remove useless `lightness` parameter from shader and `LiquidGlassSettings`.
 - **BREAKING** **REFACTOR**: change default value of `glassContainsChild` to false.

## 0.1.1-dev.11

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**: performance gains and too many changes to cover one by one (#72).

## 0.1.1-dev.10

> Note: This release has breaking changes.

 - **REFACTOR**: move shader to uniform arrays for better shape support.
 - **FIX**: transform children of liquid glass correctly.
 - **FEAT**: add saturation and brightness controls (#47).
 - **FEAT**: better light dispersion.
 - **FEAT**: support up to 64 shapes per layer.
 - **FEAT**: specular highlights now take the background color into account (#43).
 - **DOCS**: updated README with new parameters (#56).
 - **DOCS**: updated example gif (#55).
 - **BREAKING** **FEAT**: cheat lighting that is independent from thickness.

## 0.1.1-dev.9

 - **DOCS**: fix errors in README (#31).

## 0.1.1-dev.8

 - **FIX**: glass now also renders when blend is set to 0.
 - **FIX**: sharper glass edges whithout background shining through.
 - **FEAT**: added refractive index to settings and show values in example.
 - **FEAT**: nicer specular highlights.
 - **DOCS**: update README.md and add better examples (#28)

## 0.1.1-dev.7

 - **FIX**: throw `AssertionError` when used without Impeller.
 - **DOCS**: update pubspec.yaml to reflect minimum SDK and supported platforms.

## 0.1.1-dev.6

 - **FIX**: liquid glass not repainting in route transitions (#16).

## 0.1.1-dev.5

> Note: This release has breaking changes.

 - **FEAT**: decrease precision in shader to mediump, which should increase performance.
 - **BREAKING** **FIX**: shader compilation and removed unused outline strength parameter.

## 0.1.1-dev.4

 - **FIX**: fix shader on flutter stable.
 - **DOCS**: new shape names.

## 0.1.1-dev.3

 - **DOCS**: new shape names.

## 0.1.1-dev.2

> Note: This release has breaking changes.

 - **REFACTOR**: cleaned up shaders.
 - **FIX**: squircle can handle zero radius.
 - **FEAT**: add `clipBehavior` to `LiquidGlass`.
 - **FEAT**: flutter-approved SDF for squircles.
 - **FEAT**: support three shapes per layer.
 - **FEAT**: support all shapes.
 - **FEAT**: better chromatic abberation.
 - **DOCS**: added pub badge to README.
 - **BREAKING** **FEAT**: renamed liquid glass shapes to match their OutlinedBorder counterparts.

## 0.1.1-dev.1

 - **DOCS**: update pubspec and readme.

## 0.1.1-dev.0

 - **FEAT**: initial release.

## 0.1.0

- feat: initial commit 🎉
