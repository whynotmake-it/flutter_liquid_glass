---
title: Accessibility
words: VoiceOver, TalkBack, semantics, screen reader, reduce motion, contrast
---

# Accessibility

What the widgets do by themselves when someone turns on Reduce Transparency, Increase Contrast, larger text or Reduce Motion, on which platforms, and what is left to you.

*Recording: Four switches beside a trip's screen. Reduce Transparency turns its glass into a flat pane, Increase Contrast sets its text and tints further off the glass, and Larger Text grows the card.*

```dart
MediaQuery(
  data: MediaQuery.of(context).copyWith(
    textScaler: TextScaler.linear(_text ? 23 / 17 : 1),
  ),
  child: GlassTraitsOverride(
    data: GlassTraitsOverrideData(
      reduceTransparency: _transparency,
      highContrast: _contrast,
      reduceMotion: _motion,
    ),
    child: SizedBox.fromSize(size: tripSize, child: const TripScreen()),
  ),
),
```

`TripScreen` is in a file beside this one.

## What you get without asking

Put a `GlassScope` over your app and every widget of the package follows the system's settings, also
when someone changes one while the app runs. You pass nothing and rebuild nothing.

The scope takes the settings Flutter reports and asks iOS, macOS and Windows directly for the
ones Flutter leaves out. A dash means that the system has no such setting or tells an app nothing about it:

| Setting | iOS | Android | macOS | Windows | Linux | Web |
| --- | --- | --- | --- | --- | --- | --- |
| Reduce Motion | yes | Remove animations | yes | Animation effects off | animations off | yes |
| Prefer Cross-Fade Transitions | yes | - | - | - | - | - |
| Reduce Transparency | yes | - | yes | Transparency effects off | - | - |
| Increase Contrast | yes | 14 and later | yes | Contrast themes | yes | forced colors |
| Text size | yes | yes | - | yes | yes | browser's |
| Bold Text | yes | 12 and later | - | - | - | - |
| On/Off Labels | yes | - | - | - | - | - |
| Show Borders | yes | - | 26.1 and later | - | - | - |
| Reduce Highlighting Effects | 26.4 and later | - | 26.4 and later | - | - | - |
| Liquid Glass slider | 27 and later | - | - | - | - | - |

Four details behind the table:

- Prefer Cross-Fade Transitions belongs to Reduce Motion: iOS turns the two on together. Where a
  system has no such setting, it counts as on whenever Reduce Motion is. Every other dash leaves the setting at its default.
- Before iOS 26.1, Show Borders is the setting called Button Shapes.
- Windows sends no word when Animation effects or Transparency effects change. The scope reads them
  again when the app comes back to the front.
- Flutter reports no text size on macOS, so text there keeps its default size unless your app scales
  it.

In code each of these is a field of `GlassTraits`, except the text size, which stays in Flutter's
`MediaQuery`. [Traits](guide/traits) covers reading and overriding them.

## Reduce Transparency

*Recording: The trip's screen twice. On the left its glass shows the coast behind it, on the right the buttons and the card are nearly flat panes.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/guide_accessibility/_trip.dart';

class const ReduceTransparency({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SideBySide(
    left: ('Default', TripScreen()),
    right: (
      'Reduce Transparency',
      GlassTraitsOverride(
        data: GlassTraitsOverrideData(reduceTransparency: true),
        child: TripScreen(),
      ),
    ),
  );
}
```

`SideBySide` and `TripScreen` are in a file beside this one.

The glass stops bending what lies behind it and blurs it so widely that no shape survives, under a
face that is nearly flat. This is iOS 27's own look for the setting, so a hint of the color behind
still comes through.

Around the glass, more turns solid:

- The cells of a list and the fills of a form become opaque.
- Content that scrolls under a bar goes under a plain background with a hairline, where it blurred
  away before.
- The lens under a finger still lifts, without bending what it covers.
- `FlatGlassRenderer` backs its translucent fill with an opaque one.

## Increase Contrast

*Recording: The trip's screen twice. On the right the secondary text, the switch's track and the blue button stand out more from the glass.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/guide_accessibility/_trip.dart';

class const IncreaseContrast({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SideBySide(
    left: ('Default', TripScreen()),
    right: (
      'Increase Contrast',
      GlassTraitsOverride(
        data: GlassTraitsOverrideData(highContrast: true),
        child: TripScreen(),
      ),
    ),
  );
}
```

`SideBySide` and `TripScreen` are in a file beside this one.

Most colors of `GlassColors` have a variant for it, and so does the glass. Secondary text goes from 60
to 80 percent of its color in light and to 70 in dark. System colors step to darker ones in light and
lighter ones in dark. Text on a tinted surface turns black at a lower brightness of the tint, and the
ring of keyboard focus is drawn solid.

## Larger text

*Recording: The trip's screen twice. On the right the title, the rows and the buttons are about twice as large and the card has grown to hold them.*

```dart
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/guide_accessibility/_trip.dart';

class const LargerText({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SideBySide(
    left: ('Default', const TripScreen()),
    right: (
      'Larger text',
      MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(33 / 17),
        ),
        child: const TripScreen(),
      ),
    ),
  );
}
```

`SideBySide` and `TripScreen` are in a file beside this one.

Labels, rows, fields and menus grow with the text size setting, and their controls grow around them. iOS gives each text style its own curve over the twelve sizes, and the widgets follow
it: at the largest one, body text goes from 17 to 53 points. From the first of the five accessibility
sizes a list row stacks its value under its title, and the calendar shortens its weekdays to one
letter.

Some places hold back, as iOS does, because their box can't grow. The labels of a tab bar and of a
segmented control, the large title of a navigation bar, badges, picker wheels and the letters of a
section index never get larger. Others stop part of the way:

| | Largest text, times its default size |
| --- | --- |
| Items and inline titles of a bar, the actions behind a row | 1.24 |
| Search field | 1.5 |
| Calendar | 1.2, and 1.65 at the accessibility sizes |
| Alert | 2.4 |

Bold Text sets the same labels bolder, except in tab bars and segmented controls.

## Reduce Motion

*Recording: The same touches on both screens. On the left a menu grows out of its button and the switch's thumb lifts into a lens. On the right the menu fades in at its place and the thumb slides flat.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/guide_accessibility/_trip.dart';

class const ReduceMotion({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SideBySide(
    left: ('Default', TripScreen()),
    right: (
      'Reduce Motion',
      GlassTraitsOverride(
        data: GlassTraitsOverrideData(reduceMotion: true),
        child: TripScreen(),
      ),
    ),
  );
}
```

`SideBySide` and `TripScreen` are in a file beside this one.

What a finger does still answers it. What goes is everything that zooms, stretches or bounces:

| | By default | Under Reduce Motion |
| --- | --- | --- |
| Buttons and touchable glass | swell and lean toward the finger | glow and hold still |
| Switch, slider, tab bar, segmented control | the thumb lifts into a lens | the thumb travels flat |
| A button's menu, a popover | grow out of the button | fade in where they stand |
| Alerts | shrink into place | fade in at their size |
| A sheet that opens out of a button | grows out of it | slides up |
| A page that zooms out of a thumbnail | grows out of it | fades in |
| A pushed page | slides in | cross-fades in place |
| Bar items and islands | morph into each other | fade where they stand |

The last two rows belong to Prefer Cross-Fade Transitions. Someone who turns that off again on iOS, and
keeps Reduce Motion, sees pages slide, and a new bar item slide out of its neighbor. A swipe from the
edge slides the page under either setting, since a finger is moving it.

A context menu still grows out of the view that is held, but the view itself keeps its size.

## Borders, labels and highlights

Three smaller settings, each a field of `GlassTraits`:

- **Show Borders** (`GlassTraits.showBorders`) draws a one point line around every piece of glass.
- **On/Off Labels** (`GlassTraits.onOffSwitchLabels`) puts a bar on a switch that is on and a ring on
  one that is off.
- **Reduce Highlighting Effects** (`GlassTraits.reduceHighlighting`) keeps a press's motion and takes
  away its glow.

## Keyboard, pointer and screen reader

- **Focus.** Controls take focus from Tab and draw a ring while a keyboard moves it. Space and Enter
  press them through Flutter's `ActivateIntent`, so your own key bindings reach them too.
- **Pointer.** Under a mouse a control shows half of what a press does: glass lights up half as much, a
  flat button dims half as much.
- **Targets.** A small button or switch takes a finger anywhere in the 44 x 44 points around it, as
  far as its parent leaves that room.
- **Screen reader.** Controls announce their role, value and state. A menu, a popover, a sheet or an
  alert keeps the reader inside while it is open. What lies around the first three is a button that
  dismisses them, and an alert waits for one of its actions. The words come from `GlassLocalizations`, in English
  until you [add your language](guide/localization).

## What is left to you

**Name what has no words.** Icons, sliders and switches away from their row need a `semanticLabel`.
Say what it is for, without the kind of control: the reader adds "button".

```dart "semanticLabel: 'Share'"
GlassButton(
  onPressed: share,
  semanticLabel: 'Share',
  child: const Icon(CupertinoIcons.share),
)
```

**Give your own text a role.** A plain `Text` grows by the same factor whatever its size, so on iOS a
heading ends up larger than the system would draw it. `GlassDefaultTextStyle` with a `GlassTextRole`
scales as iOS scales that style, and picks up Bold Text. Give a weight or a color as its `style`:

```dart
const GlassDefaultTextStyle(
  role: GlassTextRole.title2,
  style: TextStyle(fontWeight: FontWeight.w700),
  child: Text('Mallorca in May'),
)
```

**Leave room for it.** Put pages in something that scrolls, let rows wrap, and set a minimum height
where you would set a height. `GlassTextScale.isAccessibilitySize` says when to stack what stood side
by side:

```dart
Widget build(BuildContext context) {
  final stacked = GlassTextScale.of(context).isAccessibilitySize;
  return Flex(
    direction: stacked ? Axis.vertical : Axis.horizontal,
    children: const [Text('Departure'), Text('14 May, 9:40')],
  );
}
```

**Give your colors a second pair.** A `GlassDynamicColor` carries the variants for dark and for
Increase Contrast, and every style of the package takes one:

```dart
const moss = GlassDynamicColor.withBrightnessAndContrast(
  color: Color(0xFF3E8E5A),
  darkColor: Color(0xFF63C486),
  highContrastColor: Color(0xFF1F6B3B),
  darkHighContrastColor: Color(0xFF8FE3AC),
);
```

**Watch text over pictures.** Glass blurs and washes what lies behind it, and that is made for labels
in the label color. A colored label can still vanish: the blue text of a `GlassButton.tinted` nearly
does on dark glass over sand. On a card that lies over photos use `GlassButton.gray`, as the trip's
screen above does. Text you set straight on a photo has no help at all, so put it on a `GlassSurface`
or darken the photo under it.

**Quiet your own motion.** Springs of this package calm down by themselves. An `AnimationController`
of yours doesn't know the setting, so ask for it and hold the end state:

```dart {3}
Widget build(BuildContext context) => AnimatedScale(
  scale: playing ? 1 : 0.8,
  duration: GlassTraits.of(context).reduceMotion
      ? Duration.zero
      : const Duration(milliseconds: 450),
  child: cover,
);
```

[Reduce Motion](motion/reduce-motion) shows how to swap a movement for a fade.

## Offer the settings in your app

`GlassScope.traits` lays your app's choices over the system's. A field you leave null follows the
system, so an app that offers only a "Solid bars" switch passes only that:

```dart
GlassScope(
  traits: GlassTraitsOverrideData(reduceTransparency: solidBars ? true : null),
  child: app,
)
```

The lead demo does the same for a part of a screen, with a `GlassTraitsOverride`.

## Check a screen

Wrap the page you are working on in a `GlassTraitsOverride`, as the lead demo does, and hot reload: it
draws as it would under the setting. For larger text, wrap it in a `MediaQuery` too.

Under `flutter test` the scope asks the system nothing, so a test starts with every setting off
whatever your machine is set to. `GlassAccessibilitySettings.all` lists every text size and trait, one
row each, for a loop that opens your screen under all of them.
[Every setting, every window](testing/accessibility) has the loop and the checks to run in it.
