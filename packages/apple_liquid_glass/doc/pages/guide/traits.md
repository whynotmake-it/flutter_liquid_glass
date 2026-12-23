---
title: Traits
words: dark mode, dark theme, brightness, reduce transparency, increase contrast
names: GlassInterfaceLevel, GlassTraits, GlassTraitsOverride, GlassTraitsOverrideData
---

# Traits

What the system says about how a screen should look and move, read in one call, and how to set it for an app or one part of it.

*Recording: A slider turns the glass of a reader's controls from clear to tinted, then a tap on Dark turns them dark, and both go back.*

```dart
Widget build(BuildContext context) => GlassTraitsOverride(
  data: GlassTraitsOverrideData(
    brightness: _theme.brightness,
    glassSliderPosition: _tint,
  ),
```

## Read them

Traits are the facts about the person and the device that a widget draws by: dark or light, more
contrast, less motion, how clear the glass is. `GlassTraits.of` gives all of them at a place in the
tree:

```dart
Widget build(BuildContext context) {
  final traits = GlassTraits.of(context);
  if (traits.reduceTransparency) return const PlainPoster();
  return traits.brightness == Brightness.dark ? const NightPoster() : const DayPoster();
}
```

A widget that asks builds again when one of them changes, and only then: a keyboard that slides in or
a window that moves its insets costs it nothing. Nothing above the widget has to be there. Without a
`GlassScope` you get what `MediaQuery` knows, and the defaults for the rest.

- `brightness`: `Brightness`. Light or dark.
- `interfaceLevel`: `GlassInterfaceLevel`. Whether the content is presented over other content.
- `highContrast`: `bool`. Increase Contrast (iOS) or high contrast text (Android).
- `boldText`: `bool`. Bold Text.
- `onOffSwitchLabels`: `bool`. On/Off Labels: a switch marks its state with a bar or a ring.
- `reduceMotion`: `bool`. Reduce Motion.
- `reduceTransparency`: `bool`. Reduce Transparency: the liquid renderer draws iOS 27's glass for it (`LiquidGlassThemeData.reduceTransparency`: no refraction, a wide blur, a nearly flat face), a lifted lens keeps its glass without its bend, and a scroll edge covers its bar with the background over a hairline.
- `prefersCrossFade`: `bool`. Prefer Cross-Fade Transitions, which iOS offers with Reduce Motion: pages cross-fade instead of sliding.
- `showBorders`: `bool`. Show Borders: glass surfaces draw a hairline around their bodies, an unmeasured stand-in for iOS's (the label color at 35 percent, one point).
- `reduceHighlighting`: `bool`. Reduce Highlighting Effects: a pressed glass surface keeps its flex and lift but raises no glow under the finger, as iOS skips the glows of a glass press.
- `glassSliderPosition`: `double`. Where the Liquid Glass slider of iOS 27 (Settings, Appearance) stands, from 0 (Clear) to 1 (Tinted): the liquid renderer's glass takes its wash and blur from it (`LiquidGlassThemeData.sliderPosition`).
- `prefersReducedResourceUsage`: `bool`. Whether the system prefers that the app scale back resource-intensive work, such as live effects: `AdaptiveGlassRenderer` draws its fallback while it is on.
- `viewPixelRatio`: `double`. The device pixels per logical pixel of the view the glass draws into: the view's own ratio, not a `MediaQuery`'s; 1 outside a view.

If you come from UIKit, this is `UITraitCollection`. The size classes it also holds are on
`GlassEnvironment` here, because they describe the window and not the person. See
[Windows and size classes](guide/environment).

## Set them for the whole app

`GlassScope.traits` takes a `GlassTraitsOverrideData`, whose fields are all nullable. What you set
wins over the system, what you leave null follows it. An app that is always dark:

```dart
GlassScope(
  traits: const GlassTraitsOverrideData(brightness: Brightness.dark),
  child: app,
)
```

## Set them for a part

`GlassTraitsOverride` does the same for the widgets below it. The usual reason is a photo or a video:
its controls should be dark whatever the app is.

*Recording: A light list whose first cell is a photo of a city at night. The glass player buttons over the photo are dark, the row below is light.*

```dart
GlassTraitsOverride(
  data: const GlassTraitsOverrideData(brightness: Brightness.dark),
  child: SizedBox(
    height: 170,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(image: Photo.city.image, fit: BoxFit.cover),
        const Align(
          alignment: Alignment(0, 0.8),
          child: PlayerControls(),
        ),
      ],
    ),
  ),
),
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

Overrides nest, field by field: the nearest one that sets a field decides it, and a field no override
sets comes from the system. In code you can do the same with `GlassTraitsOverrideData.merge`, which
lays one set over another, and `GlassTraitsOverrideData.copyWith`, where null keeps what was there.

You can set and unset fields while the app runs. The widgets below keep their state.

### What follows an override

Everything of the package that lies below it, and more than that:

- **Flutter's own widgets.** Brightness, contrast, Bold Text and the switch labels also go into the
  `MediaQuery` below, so `MediaQuery.platformBrightnessOf` gives the same answer as `GlassTraits`.
- **Plain text and icons.** They take the label color of the new traits.
- **Motion.** Reduce Motion reaches every spring of the package's motion libraries below, the ones in
  your own widgets included. It also turns `GlassTraits.prefersCrossFade` on, so pages cross-fade,
  unless an override or iOS says otherwise. An `AnimationController` has to ask for the trait itself.
- **The bars of the page.** Put the override around a whole page, and the navigation bar and toolbar
  the page shares with its navigator follow it while the page shows.
- **What you present from there.** A sheet, an alert or a menu opened from below an override takes
  it along, although the navigator that holds it stands higher up. Only the [level](#levels) is its own.

It also works the other way: a `MediaQuery` of your own that sets the brightness, or a
`MotionTraitsOverride` that reduces motion, is read by `GlassTraits.of` like an override. The nearest
of the three wins.

To turn one bar dark over a light page, you don't need an override. The bar's style has a
`GlassNavigationBarStyle.brightness`, and `GlassToolbarStyle.brightness` does it for a toolbar. The
titles turn light with it, so give a bar with a large title a `GlassNavigationBarStyle.backgroundColor`
as well.

Text size is not a trait. It stays where Flutter keeps it, in `MediaQueryData.textScaler`.

## How clear the glass is

iOS 27 has a slider for its glass, from Clear to Tinted, and `GlassTraits.glassSliderPosition` is
where it stands, from 0 to 1. Toward 1 the glass gets a denser wash and a wider blur, as the lead demo
shows. An override moves it for a part of your app, on any platform that draws glass.

A slider nobody has touched reads 0.5 on iOS 27. Where nothing reports one, on Android or an older
iPhone, the trait is 0, so the same app has clearer glass there. Set it in `GlassScope.traits` if the
two should match, and it no longer follows the person's choice.

<Aside type="caution" title="Reading the slider and App Review">
Apple has not declared the symbols this value is read through. App Review has not rejected them so
far, but it may. To leave them out of your build, add this to your app's `pubspec.yaml`:

```yaml
hooks:
  user_defines:
    apple_liquid_glass:
      liquid_glass_slider: false
```

The slider then reads 0 unless you set it.
</Aside>

## Levels

A sheet in dark mode is a shade lighter than the page under it, so its edge shows. iOS calls that the
elevated level, and `GlassTraits.interfaceLevel` says which one a widget stands on.

- `base`: The app's own pages.
- `elevated`: Content presented over them.

Sheets, popovers, alerts and the date picker's calendar are elevated. A full screen is at the base
again, since it replaces the page. A menu keeps the level of the button that opened it.

A `GlassDynamicColor` picks its elevated variant by it, so colors from `GlassColors` need nothing from
you. Set the level yourself where you draw a raised panel of your own:

```dart
GlassTraitsOverride(
  data: const GlassTraitsOverrideData(interfaceLevel: GlassInterfaceLevel.elevated),
  child: panel,
)
```

## When the device is short of power

`GlassTraits.prefersReducedResourceUsage` turns true when iOS 27 asks apps to save. The default
renderer, `AdaptiveGlassRenderer`, answers by drawing fake glass until it is over. That costs a little
less: it leaves out the shader that bends, and still reads and blurs the page. Read the trait where
your app has work of its own to drop, such as a video that plays behind the page.

[Accessibility](guide/accessibility) shows the settings behind the other traits side by side, with
the platforms that report each.

## Reference

- GlassInterfaceLevel: How far forward an interface sits.
- GlassTraits: The traits glass widgets resolve their looks against: appearance, contrast and the accessibility settings.
- GlassTraitsOverride: Sets traits for the subtree below it (`data`); a null field keeps the enclosing value, or the platform's.
- GlassTraitsOverrideData: The traits a `GlassTraitsOverride` sets for its subtree; a null field keeps the enclosing value, or the platform's.
