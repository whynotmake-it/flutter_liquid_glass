---
title: Overview
names: LiquidGlassAvailableSupport, LiquidGlassDeviceClass, LiquidGlassPendingSupport, LiquidGlassSupport, LiquidGlassUnavailableSupport, debugOverrideLiquidGlassSupport, liquidGlassSupport, precacheLiquidGlass
---

# Overview

liquid_glass_renderer draws the glass under every widget of this site. Use it alone when you want the material and bring your own controls.

*Recording: A strip of photos scrolls under a still glass label and a round glass button, which bend and blur it.*

```dart
child: LiquidGlassLayer(
  child: Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      LiquidGlass(
        shape: LiquidRoundedSuperellipse.capsule,
        child: SizedBox(
          width: 220,
          height: 72,
          child: Center(
            child: Text(
              'Postcards',
              style: TextStyle(
                color: label,
                fontSize: 24,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
      LiquidGlass(
        shape: const LiquidOval(),
        child: SizedBox.square(
          dimension: 72,
          child: Icon(CupertinoIcons.heart, size: 30, color: label),
        ),
      ),
    ],
  ),
),
```

`liquid_glass_renderer` is a package of its own. It draws glass in the look of iOS 27, or in one you
make up, and nothing else: no buttons, no gestures, no animations, no text colors. Use it alone if
your app has its own controls. If you want ready ones, start with the
[widgets](guide/overview), which are built on it.

## Draw your first glass

Glass shows what is painted under it, so put the page and the glass in a `Stack`:

```dart
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

class const Sorting({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Stack(
    alignment: Alignment.bottomCenter,
    children: [
      Library(),
      LiquidGlassLayer(
        child: LiquidGlass(
          shape: LiquidRoundedSuperellipse.capsule,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            child: Text('Sorted by date'),
          ),
        ),
      ),
    ],
  );
}
```

Two widgets are enough. `LiquidGlassLayer` is the glass, and `LiquidGlass` is a shape of it with a
child on top. A shape with no layer above it throws. Nothing else is needed above them.

For the renderer alone, this is all the `pubspec.yaml` needs:

```yaml title="pubspec.yaml"
environment:
  sdk: ^3.13.0

dependencies:
  flutter:
    sdk: flutter
  liquid_glass_renderer:
    git:
      url: https://github.com/Tembeon/flutter_liquid_glass.git
      ref: main
      path: packages/liquid_glass_renderer
```

pub.dev still has an older renderer, so take it from Git until `1.0.0-beta.1` is published there. If
you add `apple_liquid_glass` later, take the lines of [Install](guide/install#add-the-packages) for
both. The samples are written in Dart 3.13, which is what the `sdk` line is for:
[A word on the syntax](guide/first-app#a-word-on-the-syntax).

Then [turn on Flutter GPU](guide/install#turn-on-flutter-gpu) for each platform you ship. Without it
the same code draws [fake glass](renderer/fake-glass), which blurs and tints and does not bend.

## Know the parts

*Live glass on the page: A round and a long glass shape over mountains, with a choice of the glass, the distance at which they join and their tint*

Drag a shape. The glass is the layer's and the distance is the blend group's. Each shape has a tint of its own; here one control sets both.

| You want to | Reach for |
| --- | --- |
| choose the glass: regular, clear, a lens, your own | `LiquidGlassLayer.settings`, [Kinds of glass](renderer/settings) |
| place glass, stack it, mix kinds | [Layers and shapes](renderer/layers) |
| let shapes melt together | `LiquidGlassBlendGroup`, [Blending](renderer/blending) |
| draw a star, a bubble, a ring | `LiquidGlassField`, [Outlines of any form](renderer/outlines) |
| color it | `LiquidGlass.tint`, [Tint and color](renderer/color) |
| bend the page, part its colors | [Refraction and lenses](renderer/refraction) |
| light it under a finger, cast shadows | [Glow and shadow](renderer/light) |
| follow dark mode and the system's settings | `LiquidGlassTheme`, [Following the system](renderer/theme) |
| move it every frame, fade it | `LiquidGlass.live`, `LiquidGlassVisibility`, [Glass that moves](renderer/live) |
| try all of it at once | the [glass lab](renderer/lab) |

## Load the shaders first

```dart title="lib/main.dart" {3}
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await precacheLiquidGlass();
  runApp(const MyApp());
}
```

Shaders load on first use. Without this call the first glass on screen is fake for a frame or two,
and then turns real. A failure to load is reported through `FlutterError` and never thrown, so the
app starts either way.

`precacheLiquidGlass(warmUp: true)` also draws every shader once out of sight, which makes the GPU
compile its pipelines. It helps where the first glass after an install stutters, as on a mid-range
Android phone. Later launches find the pipelines on disk and would still wait for the drawing, so it
is off by default.

## Share the reads

Each layer reads the page under it, and every read costs the GPU a pass. The composer plans the reads
of the whole frame and lets layers share them. It is one line, called once, before
`precacheLiquidGlass` and `runApp`:

```dart title="lib/main.dart" {2,7}
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installLiquidGlassComposer();
  await precacheLiquidGlass();
  runApp(const MyApp());
}
```

On a Pixel 6a the four scenes measured, from a slider's thumb to a list under glass, took 43 to 70 %
less GPU time with it. Install it unless your app has a single piece of glass. `apple_liquid_glass` installs it for you.
[The composer](renderer/composer) explains how it works.

## Ask what the device can draw

You don't need to check anything to be safe: a layer draws fake glass by itself where real glass is
not available. Ask when you want something else there, such as an opaque bar on a weak GPU.
`precacheLiquidGlass` returns the answer, and `liquidGlassSupport` holds it for code that would
listen:

```dart
ValueListenableBuilder(
  valueListenable: liquidGlassSupport,
  builder: (context, support, bar) => switch (support) {
    LiquidGlassAvailableSupport(deviceClass: LiquidGlassDeviceClass.capable) =>
      LiquidGlassLayer(
        child: LiquidGlass(
          shape: LiquidRoundedSuperellipse.capsule,
          child: bar!,
        ),
      ),
    LiquidGlassAvailableSupport() ||
    LiquidGlassUnavailableSupport() ||
    LiquidGlassPendingSupport() => ColoredBox(
      color: const Color(0xFFF2F2F7),
      child: bar,
    ),
  },
  child: const SizedBox(width: 280, height: 64),
)
```

The answer is pending until the shaders have loaded, and only `precacheLiquidGlass` or a glass layer on
screen loads them. This code shows no glass while it waits, so it needs the call in `main`. Without
it the bar would stay a colored box.

- LiquidGlassAvailableSupport: The `LiquidGlassSupport` of a process that draws full glass (`LiquidGlassSupport.available`).
- LiquidGlassPendingSupport: The `LiquidGlassSupport` before full glass has loaded (`LiquidGlassSupport.pending`).
- LiquidGlassUnavailableSupport: The `LiquidGlassSupport` of a process that draws no full glass (`LiquidGlassSupport.unavailable`).

An available answer names the kind of GPU:

- `capable`: Vulkan, Metal on a Mac or an Apple GPU from the A13, or OpenGL ES on a desktop.
- `gles`: Impeller's OpenGL ES fallback on an Android device without a usable Vulkan driver. Full glass costs more frame time there than on Vulkan, and such devices usually have little to spare.
- `appleBeforeA13`: An Apple GPU before the A13.

To only choose where fake glass takes over, set the `fallback` of a `LiquidGlassTheme` instead. By
default the weaker classes draw it.

## What is left to you

- **Colors of the content.** Text and icons on glass are your widgets. Take their color from the
  brightness the glass has, `LiquidGlassTheme.of(context).brightness`.
- **Motion.** The renderer has no tickers and handles no gestures. You move glass with ordinary
  widgets or with live frames.
- **Three system settings.** Flutter does not report Reduce Transparency, the position of the Liquid
  Glass slider, or that iOS 27 asks apps to use fewer resources. Pass them in a `LiquidGlassTheme`, or
  use `apple_liquid_glass`, which reads them.

## Test it

A widget test draws fake glass. For real glass run it with both flags, and load the shaders outside
the test's fake clock:

```sh
flutter test --enable-impeller --enable-flutter-gpu
```

```dart
testWidgets('the bar is glass', (tester) async {
  await tester.runAsync(precacheLiquidGlass);
  await tester.pumpWidget(const MyApp());
  expect(liquidGlassSupport.value, isA<LiquidGlassAvailableSupport>());
});
```

`debugOverrideLiquidGlassSupport` pins what `liquidGlassSupport` says, to test the other side:

```dart
testWidgets('the bar is opaque on a weak device', (tester) async {
  debugOverrideLiquidGlassSupport(
    const LiquidGlassSupport.unavailable('a test'),
  );
  addTearDown(() => debugOverrideLiquidGlassSupport(null));
  await tester.pumpWidget(const MyApp());
  expect(find.byType(LiquidGlassLayer), findsNothing);
});
```

It takes `LiquidGlassSupport.unavailable`, `LiquidGlassSupport.pending` or null, which restores the
real answer. `LiquidGlassSupport.available` throws an `ArgumentError`, because saying so does not load
the shaders.

## Which library to import

| Import | What it holds |
| --- | --- |
| `liquid_glass_renderer.dart` | the widgets and the values they take: all an app needs |
| `composer.dart` | the composer and its frame reports |
| `rendering.dart` | render objects, layers and bent content, for a package built on the renderer |
| `painting.dart`, `widgets.dart` | the two halves of the first one |

The [example](https://github.com/whynotmake-it/flutter_liquid_glass/tree/main/packages/liquid_glass_renderer/example)
of the package is a short program, and its `lib/playground_main.dart` a playground with every setting.

## Reference

### precacheLiquidGlass

- `warmUp`: `bool`, by default `false`

### debugOverrideLiquidGlassSupport

- `support`: `LiquidGlassSupport?`

- LiquidGlassAvailableSupport: The `LiquidGlassSupport` of a process that draws full glass (`LiquidGlassSupport.available`).
- LiquidGlassDeviceClass: The kind of GPU full glass draws on, for code that picks between glass and a cheaper look itself, such as a widget library's adaptive quality.
- LiquidGlassPendingSupport: The `LiquidGlassSupport` before full glass has loaded (`LiquidGlassSupport.pending`).
- LiquidGlassSupport: Whether full liquid glass draws in this process, as `liquidGlassSupport` says it: `LiquidGlassSupport.pending` until full glass has loaded, then `LiquidGlassSupport.available` with the GPU it draws on, or `LiquidGlassSupport.unavailable` with the reason.
- LiquidGlassUnavailableSupport: The `LiquidGlassSupport` of a process that draws no full glass (`LiquidGlassSupport.unavailable`).
- debugOverrideLiquidGlassSupport: Makes `liquidGlassSupport`, and every glass layer, act as if loading full glass had found `support`, for a test: `LiquidGlassSupport.pending` forgets what was found until full glass loads again, a `LiquidGlassSupport.unavailable` holds until the next call, and null gives back what loading found. A load under way when it is called leaves what it says.
- liquidGlassSupport: Whether full glass draws on this device and on what GPU, for code that chooses a cheaper look itself: `LiquidGlassSupport.pending` until `precacheLiquidGlass` or the first glass layer has loaded full glass, then what loading found, for the life of the process.
- precacheLiquidGlass: Loads and compiles every shader the renderer can use on this platform.
