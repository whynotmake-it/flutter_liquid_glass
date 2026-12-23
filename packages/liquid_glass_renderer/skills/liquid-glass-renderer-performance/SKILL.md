---
name: liquid-glass-renderer-performance
description: >-
  Use when a screen with glass or a backdrop filter of liquid_glass_renderer,
  or of apple_liquid_glass on top of it, stutters, drops frames, warms the
  phone, drains the battery or keeps drawing while nothing moves, when deciding
  whether to install the frame composer, and when reading a
  LiquidGlassFrameReport or a warning about glass that reads the backdrop.
---

# The cost of liquid_glass_renderer glass

The full pages are
`https://tembeon.github.io/flutter_liquid_glass/renderer/performance/index.md`,
`renderer/composer` and `renderer/frame-report` at the same site, and
`guide/performance` for an app on `apple_liquid_glass`, where
`dart run apple_liquid_glass:docs show <page>` prints them from the installed
package.

## What costs

- The unit of cost is the backdrop read, not the glass widget. Out of the box,
  every glass layer and every `LiquidGlassBackdropFilter` reads its backdrop
  as Flutter's `BackdropFilter` does. One backdrop read anywhere makes
  Impeller render the whole frame offscreen. Every read splits the frame
  again.
- Fake glass pays the same read and blur as full glass.

## Rules

- Install the composer once, before `runApp` and before
  `precacheLiquidGlass()`. Glass and backdrop filters then draw from copies of
  the layers under them. Glass that lies together shares one copy, and a copy
  is kept while what it shows does not change. `apple_liquid_glass` installs
  the composer itself.
- Keep the page under the glass still. The composer holds a copy only while
  nothing under it repaints, and glass that rests over a held copy is shaded
  once and then shown as an image. Give what repaints on its own a
  `RepaintBoundary`, or its repaint is the page's and the glass reads the page
  again. Stop an endless animation that has scrolled out of view: each of its
  steps draws the whole frame, glass included.
- Put sibling shapes in one layer, and keep layers no larger than their glass.
- Don't animate the shapes of a `LiquidGlassBlendGroup` apart every frame when
  a plain layer would do. Each such frame redraws the group's geometry. Moving
  the whole group does not.
- Keep shadows few and small.
- Don't tune small blurs for speed. A very small blur can cost more than a
  moderate one, and the iOS 27 kinds already pick their blur per device.
- For low power, draw an opaque surface instead of glass. It reads no
  backdrop.
- Even with the composer, glass reads the backdrop itself in these cases: over
  a platform view, over a `BackdropFilter`, over a layer type the composer
  does not know, and where its layer is rotated or skewed, or scaled in a way
  that a copy does not follow. Such glass also looks different: it blurs, but
  has no milky fill. Replace a `BackdropFilter` under glass with a
  `LiquidGlassBackdropFilter`. Register a custom layer type with
  `LiquidGlassUnderlay.registerLayer`.
- Rows of a list that each hold glass beside an avatar or a title share one
  read of the page. A `CustomPaint` in the row, before its glass, keeps the
  rows apart, three passes for each: the composer cannot tell where it draws.
  Give it a `RepaintBoundary`. A render object of your own that only lays out
  or listens does the same until you name its type once with
  `LiquidGlassUnderlay.registerRenderObjects`.
- Don't hold glass part way under an `Opacity`, as for a disabled button over
  a list: it draws a new image of the list in every scrolled frame.
  `LiquidGlassVisibility` fades the glass and its content without one. A short
  fade in or out is fine either way.
- Judge cost on a physical device in profile mode, not in a debug build or in
  `flutter test`.
- Heat with few passes in the report is CPU work. Look for a `setState` far
  above what changed: on one Pixel 6a a page that built 1300 widgets again in
  every frame of a drag took about 400 mW more than the same page building 190.

## Finding what a frame's glass took

With the composer installed, `package:liquid_glass_renderer/composer.dart`
reports every frame in debug and profile builds:

- `LiquidGlassFrameReports.addListener` gets each `LiquidGlassFrameReport`
  with the frame's `passes`, `reads` and `work`.
- `debugPrintLiquidGlassFrameReports = true` prints the reports.
- `debugWarnLiquidGlassBackdropReads`, on by default in debug builds, names
  glass that keeps reading the backdrop for a cause the app controls, once for
  each glass.
- `work` counts passes, pixels and texels, not time. Compare it between two
  builds of the same screen, not across screens. For scale, on one Pixel 6a a
  million texels read by `LiquidGlassPassKind.levels` passes cost about 0.6 to
  0.8 ms on average. Single bench steps ranged from 0.2 to 2 ms per million.

## Examples

Install the composer:

```dart
import 'package:liquid_glass_renderer/composer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installLiquidGlassComposer();
  await precacheLiquidGlass();
  runApp(const SizedBox());
}
```

Log the reads that took the backdrop, and why:

```dart
import 'package:liquid_glass_renderer/composer.dart';

void logBackdropReads() {
  LiquidGlassFrameReports.addListener((report) {
    for (final read in report.reads) {
      if (read.backdropCause case final cause?) {
        debugPrint('frame ${report.frame}: ${read.footprint} read the '
            'backdrop ($cause)');
      }
    }
  });
}
```
