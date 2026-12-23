---
title: Following the system
names: LiquidGlassFallback, LiquidGlassTheme, LiquidGlassThemeData
---

# Following the system

LiquidGlassTheme tells glass what the system asks for - light or dark, the glass slider, more contrast, less transparency - and when to draw fake glass.

*Recording: Four cards of the same regular glass over large type. The clear one shows the letters, the tinted one covers them, Increase Contrast darkens the edge and Reduce Transparency blurs the letters away.*

```dart
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

class const ThemedCard(
  final String label, {
  final double? sliderPosition,
  final bool? highContrast,
  final bool? reduceTransparency,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassTheme.merge(
    sliderPosition: sliderPosition,
    highContrast: highContrast,
    reduceTransparency: reduceTransparency,
    child: LiquidGlassLayer(
      child: LiquidGlass(
        shape: const LiquidRoundedSuperellipse(radius: 32),
        child: SizedBox(
          width: 162,
          height: 150,
          child: Center(child: CardLabel(label)),
        ),
      ),
    ),
  );
}

const cards = [
  ThemedCard('Clear'),
  ThemedCard('Tinted', sliderPosition: 1),
  ThemedCard('Increase\nContrast', highContrast: true),
  ThemedCard('Reduce\nTransparency', reduceTransparency: true),
];

class const CardLabel(final String text, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: switch (LiquidGlassTheme.of(context).brightness) {
        Brightness.dark => const Color(0xFFFFFFFF),
        _ => const Color(0xFF101815),
      },
    ),
  );
}
```

## Use it

Glass on iOS answers to settings the user makes outside your app. `LiquidGlassTheme` carries them to
every glass below it. Without one, glass already follows what Flutter knows: the platform's
brightness, Increase Contrast and Reduce Motion, all from `MediaQuery`.

Three settings Flutter does not report. If your app reads them, pass them once above everything:

```dart
LiquidGlassTheme(
  data: LiquidGlassThemeData(
    sliderPosition: system.glassSlider,
    reduceTransparency: system.reduceTransparency,
    prefersReducedResourceUsage: system.prefersReducedResourceUsage,
  ),
  child: app,
)
```

An app on `apple_liquid_glass` gets this from its `GlassScope`, which reads them from the platform.

## See what each one does

*Live glass on the page: A card of regular glass over flowers, with the glass slider, Increase Contrast and Reduce Transparency*

Try the slider over a busy part of the photo, then turn Reduce Transparency on.

These are the fields of `LiquidGlassThemeData`:

| Field | What it changes |
| --- | --- |
| `sliderPosition` | iOS 27's glass slider in Settings, from 0 (Clear) to 1 (Tinted). Regular glass covers more and more of the page as it rises. Clear glass starts to blur, and past the middle to haze over. It draws in steps of 0.05 |
| `brightness` | light or dark glass. Null follows the platform |
| `highContrast` | the face and edge of Increase Contrast. Null follows the platform |
| `reduceTransparency` | no refraction, a wide blur and a nearly flat face. The highlight on the rim and the shadow stay |
| `reduceMotion` | the text loupe, `LiquidGlassSettings.ios27Loupe`, stops bending the text and parting its colors. No other glass changes. Null follows the platform |
| `prefersReducedResourceUsage` | fake glass everywhere, whatever `LiquidGlassThemeData.fallback` says |
| `fallback` | a `LiquidGlassFallback`, which says on what devices to draw [fake glass](renderer/fake-glass) |

The slider also sets the blur of custom glass that leaves its blur to its color model. It does not
touch a blur you gave as a number.

## Theme one part

`LiquidGlassTheme.merge` changes what you name and keeps the rest. Glass over a dark photo wants the
dark look in a light app too:

*Recording: A mountain photo with dark glass buttons on it beside a light page of notes with the same buttons in light glass.*

```dart
class const TripPhoto({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassTheme.merge(
    brightness: Brightness.dark,
    child: Stack(
      alignment: const Alignment(0, 0.8),
      children: [
        Positioned.fill(
          child: Image(image: Photo.alpine.image, fit: .cover),
        ),
        const RoundButtons(ink: Color(0xFFFFFFFF)),
      ],
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

`LiquidGlassTheme` without `merge` replaces the theme above it as a whole. What you leave out goes back
to its default, the slider to 0 and Reduce Transparency to off. Use it at the root of an app, and
`merge` below.

The theme changes the glass and nothing on it. Set the color of icons and text yourself, for example
from what the glass will draw:

```dart
final dark = LiquidGlassTheme.of(context).brightness == Brightness.dark;
final heart = Icon(
  CupertinoIcons.heart,
  color: dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
);
```

`LiquidGlassTheme.of` fills in everything the theme leaves null, so its brightness, contrast and motion
are never null. `LiquidGlassTheme.maybeOf` gives the data as it was written, or null with no theme
above.

## Routes and overlays

A theme above the navigator reaches every page. One you merge inside a page stays there: a page pushed from it
with `Navigator.push` is built at the navigator and doesn't see it, as with any inherited widget. Merge it
again in the new page.

What Flutter shows over a page is another case. `showDialog`, `showModalBottomSheet`, `showMenu` and the
text magnifier capture the inherited themes around the place they are called from, and this is one of
them. So do the sheets, popovers and alerts of `apple_liquid_glass`. They keep the values that `merge`
set, laid over the theme where they show: if the app's slider changes meanwhile, they follow. Of two
merged themes inside each other only the inner one is carried along.

## Animate it

`LiquidGlassThemeData.lerp` moves the slider evenly and switches everything else halfway. Glass has no
state between light and dark, so to blend the two, fade between two copies of the glass with
`LiquidGlassVisibility`.

**Test with the settings on** Each setting is one line around the widget under test. Reduce Transparency and the slider at 1 are the
two that change the face most, so look at your labels there first.

## Reference

### `LiquidGlassTheme`

- `data`: `LiquidGlassThemeData`. The system state for glass below.
- `child`: `Widget`. The widget below this widget in the tree.

`LiquidGlassTheme.merge` takes the fields of a `LiquidGlassThemeData` one by one, each of them optional.

### `LiquidGlassThemeData`

- `brightness`: `Brightness?`. Light or dark glass, or null for the platform's (`MediaQuery.platformBrightnessOf`).
- `highContrast`: `bool?`. Whether glass draws the face iOS 27 gives it under Increase Contrast, or null for the platform's (`MediaQuery.highContrastOf`).
- `sliderPosition`: `double`. Position of the iOS 27 Liquid Glass slider in Settings, from `0` (Clear) to `1` (Tinted), drawn at the 0.05 steps the slider takes: a value between steps draws as the nearest step, one outside the range as the nearest end.
- `reduceTransparency`: `bool`. Whether glass draws as iOS 27 draws it under Reduce Transparency: it refracts nothing, a blur left to the glass blurs what it shows widely (35 to 50 points deep inside it, 5 at its edge) from a coarse copy, and the iOS 27 faces lie nearly flat, with no ring shadow or veil; the rim highlight, dark edge and shadows stay.
- `reduceMotion`: `bool?`. Whether glass draws as iOS 27 draws it under Reduce Motion: the text loupe (`LiquidGlassSettings.ios27Loupe`) bends nothing and parts no colours; other glass draws as it does without it. Null follows the platform's (`MediaQuery.disableAnimationsOf`, which iOS sets from Reduce Motion).
- `prefersReducedResourceUsage`: `bool`. Whether the system prefers that the app scale back resource-intensive work, such as live effects: glass draws fake glass everywhere while it is on, whatever `fallback` says (`effectiveFallback`).
- `fallback`: `LiquidGlassFallback`. Where glass draws fake glass, as the app chose it.
- `effectiveFallback`: `LiquidGlassFallback`. Where glass draws fake glass now: everywhere while the system prefers reduced resource usage, else `fallback`.

- LiquidGlassFallback: Where glass draws fake glass (a blurred backdrop under a painted surface, with no refraction) instead of full glass.
- LiquidGlassTheme: The system state glass below draws under, and where it draws fake glass: the appearance, Increase Contrast, the Liquid Glass slider, Reduce Transparency, Reduce Motion, the system's wish for less resource use and the fallback policy (`LiquidGlassThemeData`).
- LiquidGlassThemeData: What the system asks of glass, and where it draws fake glass: the one owner of the appearance, Increase Contrast, the Liquid Glass slider, Reduce Transparency, Reduce Motion, the system's wish for less resource use and the fallback policy. Glass values carry none of these, so every shape of a layer draws under one system state.
