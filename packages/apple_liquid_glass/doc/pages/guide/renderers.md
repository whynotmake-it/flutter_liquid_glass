---
title: Renderers
words: turn off glass, disable glass, flat, fallback, no glass
names: AdaptiveGlassRenderer, FakeGlassRenderer, FlatGlassRenderer, FlatGlassSurface, GlassRendererScope, LiquidGlassRenderer, precacheGlass
---

# Renderers

Components say where glass goes and a renderer draws it. Liquid, fake and flat glass, the adaptive renderer that picks one for the device, and how it decides.

*Recording: The same round button and label over the same photo, four times: liquid, fake, flat and adaptive. A finger drags the photos sideways. Liquid glass bends the city at its rim, fake glass only blurs it, flat glass is a plain fill.*

```dart
Widget build(BuildContext context) => GestureDetector(
  onHorizontalDragUpdate: (drag) => _pan.value += drag.delta.dx / 140,
  child: Row(
    spacing: 12,
    children: [
      for (final MapEntry(key: name, value: renderer) in _renderers.entries)
        GlassRendererScope(
          renderer: renderer,
          child: PlayerCard(name, pan: _pan),
        ),
    ],
  ),
);
```

No component in this package draws glass itself. A button describes a body, its shape, its tint and
how far a finger has lifted it, and hands that to the renderer above it. Change the renderer and
every button, bar, menu and sheet below it is drawn another way. Their size, their touch and their
state stay as they are.

| Renderer | Draws | Costs |
| --- | --- | --- |
| `LiquidGlassRenderer` | Glass that blurs, bends and lights what lies under it | A read of what lies under it, and the glass shader over every body |
| `FakeGlassRenderer` | Glass that blurs and lights, without bending | The same reads, drawn more cheaply |
| `FlatGlassRenderer` | A translucent fill, a hairline and a soft shadow | No read of what lies under it |
| `AdaptiveGlassRenderer` | One of the others, picked for the device | What that one costs |

[GlassScope](guide/scope) uses the adaptive one unless you name another. Most apps never do.

## How the adaptive renderer decides

It has two renderers to pick from: `capable`, liquid glass by default, and `fallback`, fake glass by
default. It goes through these in order and stops at the first that is true:

1. **The system asks for less, or your app does.** The fallback. The system says so through
   `GlassTraits.prefersReducedResourceUsage`, your app with the policy `LiquidGlassFallback.always`.
   Full glass isn't even loaded.
2. **Full glass is still loading.** The capable one, which draws fake glass by itself until its
   shaders are there.
3. **The policy allows full glass on this GPU.** The capable one.
4. **Everything else.** The fallback.

The policy in the third step is a `LiquidGlassFallback`: where fake glass takes over. The default is
`whereWeak`, and `whereUnavailable` lets the weaker GPUs draw full glass as well:

| Device | `whereWeak` | `whereUnavailable` |
| --- | --- | --- |
| iPhone and iPad from the A13, a Mac | capable | capable |
| Android on Vulkan | capable | capable |
| Android on Impeller's OpenGL ES | fallback | capable |
| iPhone and iPad before the A13, the iOS Simulator | fallback | capable |
| Windows and Linux on Impeller | capable | capable |
| The web, or any app on Skia | fallback | fallback |
| Flutter GPU is not enabled in the app | fallback | fallback |

The last row is the usual reason for fake glass on a new phone. The log then has a Flutter error
"while loading liquid glass shaders". Each platform has one line that turns Flutter GPU on;
[Install](guide/install#turn-on-flutter-gpu) has them. The simulator is the usual reason on a Mac:
its GPU looks like one before the A13, so what you see there is fake glass.

The policy is set above the glass, and above the `GlassScope` is fine. It belongs to the renderer
package, so add `liquid_glass_renderer` to your pubspec and import it:

```dart
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

Widget build(BuildContext context) => LiquidGlassTheme.merge(
  fallback: LiquidGlassFallback.whereUnavailable,
  child: child,
);
```

### Load it before the first frame

The first adaptive surface starts loading the shaders, and until they are there the app shows fake
glass. Wait for `precacheGlass` ahead of `runApp` and it's there from the
first frame:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await precacheGlass();
  runApp(const MyApp());
}
```

With `warmUp: true` it also draws each shader once off the screen, which moves the first frame's
pipeline work ahead of it. The system keeps those pipelines on disk, so that helps the first launch
after an install and costs a little on every one. It is off by default. A failure is reported
through `FlutterError`, and the app draws fake glass.

### What this device can do

`precacheGlass` returns a `LiquidGlassSupport`, and `liquidGlassSupport` is a listenable with the
same value. Read it to choose something the renderer can't choose for you, such as a page with fewer
glass bodies. `liquidGlassSupport` comes from `liquid_glass_renderer` as well:

```dart
ValueListenableBuilder<LiquidGlassSupport>(
  valueListenable: liquidGlassSupport,
  builder: (context, support, _) => switch (support) {
    LiquidGlassAvailableSupport(deviceClass: LiquidGlassDeviceClass.capable) =>
      const MapPage(),
    _ => const PlainMapPage(),
  },
)
```

- LiquidGlassAvailableSupport: The `LiquidGlassSupport` of a process that draws full glass (`LiquidGlassSupport.available`).
- LiquidGlassPendingSupport: The `LiquidGlassSupport` before full glass has loaded (`LiquidGlassSupport.pending`).
- LiquidGlassUnavailableSupport: The `LiquidGlassSupport` of a process that draws no full glass (`LiquidGlassSupport.unavailable`).

- `capable`: Vulkan, Metal on a Mac or an Apple GPU from the A13, or OpenGL ES on a desktop.
- `gles`: Impeller's OpenGL ES fallback on an Android device without a usable Vulkan driver. Full glass costs more frame time there than on Vulkan, and such devices usually have little to spare.
- `appleBeforeA13`: An Apple GPU before the A13.

## Name one yourself

Give the scope a renderer to take the choice away:

```dart
GlassScope(renderer: const FakeGlassRenderer(), child: app)
```

A `LiquidGlassRenderer` named this way draws full glass on the weaker GPUs too, whatever the policy.
It still draws fake glass while its shaders load, where full glass can't draw at all, and while the
system asks for less.

The renderer can change while the app runs. A glass setting in your app is a value in a `State` and
nothing more. Every control keeps what it was doing:

*Recording: A panel with a slider and a segmented control over a photo of dunes. Taps switch it between liquid, blurred and flat, and the slider keeps its value and still drags.*

```dart
Widget build(BuildContext context) => GlassRendererScope(
  renderer: _choice.renderer,
  child: GlassSurface(
    role: GlassRole.panel,
    shape: const LiquidRoundedSuperellipse(radius: 30),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          GlassSlider(
            value: _volume,
            onChanged: (volume) => setState(() => _volume = volume),
            semanticLabel: 'Volume',
          ),
          GlassSegmentedControl<GlassChoice>(
            groupValue: _choice,
            onChanged: (choice) => setState(() => _choice = choice),
            segments: [
              for (final choice in GlassChoice.values)
                GlassSegment(value: choice, label: Text(choice.title)),
            ],
          ),
        ],
      ),
    ),
  ),
);
```

`GlassRendererScope` changes the renderer for one part of the tree. Use it where one place draws too
much glass for its worth, such as a grid of cards that scrolls, and leave the bars above it liquid.
A sheet or a menu shown from that part uses its renderer too.

`GlassRendererScope.of` gives you the renderer at a place. With no scope at all it is the flat one,
which is why a control tested by itself draws flat.

- `renderer`: `GlassRenderer`. The renderer of the glass below.
- `child`: `Widget`. The widget below this widget in the tree.

## What each one leaves out

**Liquid.** Members of a group share one layer, and bodies near each other can melt together. A
track is a plain fill, as on iOS, and a thumb is an opaque platter until a finger lifts it; only
then is it glass. A body with [an outline of its own](glass/outlines) draws flat inside a group.

**Fake.** The same as liquid with the bending off: the same tint, light, shadows and lifts. It is
the best glass the web can draw.

**Flat.** The fill stands in for the glass and is not measured from iOS: white at 85 percent, or
0x2C2C2E at 72 percent in the dark, and 25 percent of either for clear glass. Bars have no shadow. A
finger raises no glow. With Reduce Transparency on, controls, panels and bars are opaque. One thing
still reads what lies under it: the magnifier over a text selection.

All three follow the reader's settings. Reduce Transparency turns liquid and fake glass into a wide
blur under a flat face. Show Borders draws a line around every body.

**A fallback without a blur** `AdaptiveGlassRenderer(fallback: FlatGlassRenderer())` draws liquid glass where it runs well and
  nothing that reads the backdrop where it doesn't.

To draw glass your own way, extend `GlassRenderer`:
[A renderer of your own](glass/custom-renderer). `FlatGlassSurface` is there for it to use where
it has no glass to draw.

## Reference

- `capable`: `GlassRenderer`, by default `const LiquidGlassRenderer()`. The renderer for a GPU that draws full glass well.
- `fallback`: `GlassRenderer`, by default `const FakeGlassRenderer()`. The renderer for any other device.

- AdaptiveGlassRenderer: Draws with `capable` where the renderer's fallback policy draws full glass on this device and with `fallback` elsewhere: the policy is the one `LiquidGlassTheme` gives its glass (`LiquidGlassFallback`, by default full glass where it runs well), as `liquidGlassSupport` says. `capable` draws until full glass has loaded, which the first adaptive surface starts if `precacheGlass` has not. Where the engine draws no shader filters, as on the web, `fallback` draws from the first frame.
- FakeGlassRenderer: The liquid renderer on fake glass: every surface blurred and lit, with no refraction.
- FlatGlassRenderer: The flat renderer: a fill per role and glass, a hairline rim on all but a track and a resting lens or knob, a soft shadow under floating roles; no backdrop reads, no glow.
- FlatGlassSurface: The flat body of a surface, as `FlatGlassRenderer` draws it: a fill, a hairline and a shadow in the colors of its role and glass, which follow the traits, under `GlassSurfaceDetails.child` where `GlassSurfaceDetails.frame` draws the body.
- GlassRendererScope: Sets the `GlassRenderer` that draws every glass surface, group and scroll edge below it.
- LiquidGlassRenderer: The liquid renderer: every surface is liquid glass, and the members of a group share one glass layer.
- precacheGlass: Readies the glass before its first frame, so that an `AdaptiveGlassRenderer` draws its pick from that frame on, and gives what this device supports; it may be awaited before `runApp`. It is `precacheLiquidGlass`, whose docs say what `warmUp` costs and how failures are reported, with the renderer's composer installed first, so a warm-up draws the pipelines of glass over copies too.
