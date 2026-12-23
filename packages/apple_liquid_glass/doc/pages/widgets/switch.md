---
title: Switch
words: CupertinoSwitch, SwitchListTile, toggle
names: GlassSwitch, GlassSwitchBuilder, GlassSwitchDetails, GlassSwitchLabels, GlassSwitchMetrics, GlassSwitchStyle, GlassSwitchThumb, GlassSwitchTrack, RawGlassSwitch
---

# Switch

Turns one setting on or off. The thumb lifts into a glass lens while a finger holds it, and can be dragged across.

*Recording: A tap turns the switch on, then a finger holds the thumb, which grows into a clear lens, and drags it back to off.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const WifiSwitch({super.key}) extends StatefulWidget {
  @override
  State<WifiSwitch> createState() => _WifiSwitchState();
}

class _WifiSwitchState() extends State<WifiSwitch> {
  var _on = false;

  @override
  Widget build(BuildContext context) => GlassSwitch(
    value: _on,
    onChanged: (on) => setState(() => _on = on),
    semanticLabel: 'Wi-Fi',
  );
}
```

## Use it

`GlassSwitch` holds no state of its own. You pass the current `value` and set it again in
`onChanged`, as with every Flutter control:

- `value` is what the switch shows.
- `onChanged` gets the new value. Leave it null and the switch is disabled.
- `semanticLabel` is what a screen reader says. Give one wherever no text beside the switch is part
  of the same control.

If you don't pass the new value back, the switch returns to the one it has. That is the way to
refuse a change: do nothing, and the thumb travels back by itself. An app that has to ask a server
first can leave `value` as it is and rebuild later, and the switch then turns on its own.

The lifted thumb is liquid glass under a [`GlassScope`](guide/scope). Without one above, it fades
and gets a rim instead. The track is a plain fill either way.

## Put it in a list

Most switches stand at the trailing end of a `GlassListRow`. Give the row an `onPressed` that does
the same thing, so the whole row is a target. A screen reader stops at the row and at the switch, so
the switch keeps a `semanticLabel` of its own.

*Recording: Two rows of a list, each with an icon, a title and a switch. Taps on the switches and on a row turn them.*

```dart
GlassListRow(
  leading: Icon(
    title.startsWith('Water')
        ? CupertinoIcons.drop_fill
        : CupertinoIcons.wind,
  ),
  title: Text(title),
  onPressed: () => setState(() => _on[title] = !on),
  accessories: [
    GlassListAccessory.custom(
      GlassSwitch(
        value: on,
        semanticLabel: title,
        onChanged: (on) => setState(() => _on[title] = on),
      ),
    ),
  ],
),
```

## What a finger can do

A tap toggles the switch when the finger leaves. A finger that stays down lifts the thumb: it grows
from 37 x 24 to 58 x 38.33 points and turns from an opaque platter into a clear lens, so you see the
track bent through it.

Drag it 25 points toward the other side and the shown state flips. Another 25 points back flips it
again, as often as the finger likes. Past an end the thumb pulls on a rubber band. A touch that never
went those 25 points counts as a tap, wherever it ends.

`onChanged` runs once, when the finger leaves, and only if the switch ends other than it began. Drag
it over and back, and nothing is called.

The switch is 63 x 28 points, but takes a finger over 63 x 44, as far as the parent leaves that room.
In a scroll view the thumb waits 0.15 seconds before it lifts, or until the finger moves 10 points
sideways. A scroll that starts on the switch turns nothing.

Each flip under a finger plays a light impact. A key or a screen reader plays none. To turn the
haptic off, put a `MotionHapticScope(enabled: false)` above.

If your app sets a new `value` while a finger is on the switch, the finger wins. The new value shows
as soon as it leaves.

## Disable it

*Recording: An on and an off switch, both at half opacity.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const Disabled({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 32,
    children: [
      GlassSwitch(value: true, onChanged: null),
      GlassSwitch(value: false, onChanged: null),
    ],
  );
}
```

Without `onChanged` the switch draws at half opacity and takes no touch, key or focus. If it becomes
disabled under a finger, the touch ends there and nothing is called.

## Change its colors

`GlassSwitch.styleFrom` builds a `GlassSwitchStyle` from plain colors. What you leave out comes from
the theme, then from iOS: system green when on, a translucent gray when off, a white thumb.

*Recording: A switch with a violet track and a cream thumb is dragged off and tapped on again.*

```dart
Widget build(BuildContext context) => GlassSwitch(
  value: _on,
  onChanged: (on) => setState(() => _on = on),
  semanticLabel: 'Night light',
  style: GlassSwitch.styleFrom(
    activeTrackColor: const Color(0xFF5B4BD6),
    thumbColor: const Color(0xFFFFF3D6),
  ),
);
```

In a `GlassSwitchStyle` itself the thumb and the two track colors are a `WidgetStateProperty`, so one
style can answer for each state. A state it gives null for falls through to the theme, then to the
default:

```dart
GlassSwitchStyle(
  activeTrackColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.error) ? GlassColors.systemRed : null,
  ),
)
```

The switch writes the states it knows (`disabled`, `pressed`, `hovered`, `focused` and `selected`
while it is on) into its `statesController`. A state you put there yourself, such as `error` above,
stays until you take it out.

To change every switch of an app, put the style in the theme once:

```dart
GlassScope(
  theme: GlassThemeData(
    styles: [GlassSwitch.styleFrom(activeTrackColor: brand)],
  ),
  child: app,
)
```

## Make it yours

The switch is built from parts you can take one at a time. Each level below keeps the touch, the
keys, the haptics and the motion of the one before it.

As iOS draws it:

```dart
Widget build(BuildContext context) => GlassSwitch(
  value: _on,
  onChanged: (on) => setState(() => _on = on),
  semanticLabel: 'Wi-Fi',
);
```

Style:

```dart
Widget build(BuildContext context) => GlassSwitch(
  value: _on,
  onChanged: (on) => setState(() => _on = on),
  semanticLabel: 'Night light',
  style: GlassSwitch.styleFrom(
    activeTrackColor: const Color(0xFF5B4BD6),
    thumbColor: const Color(0xFFFFF3D6),
  ),
);
```

Your parts:

```dart
Widget build(BuildContext context) => GlassSwitch(
  value: _day,
  onChanged: (day) => setState(() => _day = day),
  semanticLabel: 'Daylight',
  style: GlassSwitchStyle(
    builder: (context, details) => Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _Sky(details.progress))),
        Positioned.fill(child: GlassSwitchThumb(details: details)),
      ],
    ),
  ),
);
```

Raw:

```dart
Widget build(BuildContext context) => RawGlassSwitch(
  value: _lit,
  onChanged: (lit) => setState(() => _lit = lit),
  semanticLabel: 'Lamp',
  metrics: GlassSwitchMetrics.ios.copyWith(trackSize: const Size(72, 72)),
  builder: (context, details) => GlassSurface(
    shape: const LiquidOval(),
    child: Center(
      child: ValueListenableBuilder(
        valueListenable: details.progress,
        builder: (context, light, _) => Icon(
          CupertinoIcons.lightbulb_fill,
          size: 32,
          color: Color.lerp(
            const Color(0xFFFFFFFF),
            const Color(0xFFFFB800),
            light.clamp(0.0, 1.0),
          ),
        ),
      ),
    ),
  ),
);
```

`GlassSwitchStyle.builder` replaces the look inside a `GlassSwitch`, so it can live in the theme. The
style's `metrics` still size the switch. Its colors and the half opacity of a disabled switch belong
to the stock look, so a builder of your own draws both itself. `RawGlassSwitch` has no look at all
and asks you for one. Both call the same `GlassSwitchBuilder` with a `GlassSwitchDetails`:

- `thumb`: `MotionSelection<GlassFrame>`. The frames of the thumb in the switch's box: where it sits, how it stretches, and how far a finger has lifted it into glass.
- `progress`: `MotionSelection<double>`. How far the track has turned on, 0 off and 1 on.
- `states`: `Set<WidgetState>`. The states the switch is in; [`WidgetState.selected`](https://api.flutter.dev/flutter/widgets/WidgetState.html#selected) when it is on.
- `metrics`: `GlassSwitchMetrics`. The switch's geometry: its box is `GlassSwitchMetrics.trackSize`.
- `statesListenable`: `ValueListenable<Set<WidgetState>>?`. The switch's states as they change, or null for a look that shows neither focus nor hover: a builder hands it to the `GlassSurface` of the track, whose renderer then draws the focus ring and the hover response.

`thumb` and `progress` change every frame of a drag, and the builder does not run for them. Hand
them to something that listens: a part of the library, a `ValueListenableBuilder`, or a painter's
`repaint`, as the painted sky does. The builder runs again only when the switch rebuilds or its
states change.

The stock look is three parts, and your builder may keep any of them: `GlassSwitchTrack`,
`GlassSwitchLabels` and `GlassSwitchThumb`, in that order from the back. Each fills the switch's box.

### Another size

*Recording: A switch half again as large as iOS's is dragged on and tapped off.*

```dart
Widget build(BuildContext context) => GlassSwitch(
  value: _on,
  onChanged: (on) => setState(() => _on = on),
  semanticLabel: 'Pump',
  style: GlassSwitch.styleFrom(
    metrics: const GlassSwitchMetrics(
      trackSize: Size(96, 42),
      inset: 3,
      thumbSize: Size(56, 36),
      liftedThumbSize: Size(87, 57.5),
    ),
  ),
);
```

`GlassSwitchMetrics` holds the track, the thumb at rest and lifted, and the gap between them. The
drag follows it: a switch whose thumb travels twice as far flips after 50 points instead of 25, and
its rubber band is twice as long. The springs keep their time.

- `trackSize`: `Size`. The track, the switch's box.
- `inset`: `double`. The space between the resting thumb and the track's ends.
- `thumbSize`: `Size`. The resting thumb.
- `liftedThumbSize`: `Size`. The thumb lifted under a finger.
- `travel`: `double`. How far the thumb travels between off and on: the track's width less the thumb's and both insets, 22 on iOS.
- `scale`: `double`. The scale of the drag's distances against iOS's: this travel over iOS's.

## Accessibility

- **Screen reader.** The switch is one node that reads as a toggle with its state, over its whole
  63 x 44 points. A double tap toggles it.
- **Keys.** Space and Enter toggle it under a `WidgetsApp`, through the app's `ActivateIntent`, so an
  app that binds other keys to it gets those. Focus from a keyboard draws a ring around the track,
  in `focusColor`.
- **Mouse.** Hovering washes over the track in `hoverColor`. A transparent color shows nothing.
- **Right to left.** On is to the left, and so is the drag.
- **Reduce Motion.** The thumb travels without lifting, growing, stretching or pulling past the ends.
- **Increase Contrast.** The track of an off switch goes from 30 percent opaque to 70 in light and to
  55 in dark.
- **On/Off Labels.** With that iOS setting on, the track carries a bar while on and a ring while off:

*Recording: A switch with a ring on its track when off and a bar when on.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const Labelled({super.key}) extends StatefulWidget {
  @override
  State<Labelled> createState() => _LabelledState();
}

class _LabelledState() extends State<Labelled> {
  var _on = false;

  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: const GlassTraitsOverrideData(onOffSwitchLabels: true),
    child: GlassSwitch(
      value: _on,
      onChanged: (on) => setState(() => _on = on),
      semanticLabel: 'Heating',
    ),
  );
}
```

The marks are `GlassSwitchLabels`. A builder of your own should keep them: they draw nothing while
the setting is off.

## Test it

`apple_liquid_glass_test` taps a switch and waits until its thumb rests:

```dart
testWidgets('the pump turns on', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: PumpPage()));
  await tester.toggleGlassSwitch(find.byType(GlassSwitch));
  expect(find.text('Running'), findsOneWidget);
});
```

## Reference

- `value`: `bool`. Whether the switch is on.
- `onChanged`: `ValueChanged<bool>?`. Called with the new value when the user toggles the switch; null disables it.
- `style`: `GlassSwitchStyle?`. The look, over the theme's and the switch's defaults.
- `statesController`: `WidgetStatesController?`. Where the switch writes its states, or null for its own.
- `focusNode`: `FocusNode?`. The switch's focus node, or null for its own.
- `autofocus`: `bool`, by default `false`. Whether the switch takes focus when it first appears.
- `semanticLabel`: `String?`. What accessibility reads for the switch.

- GlassSwitch: An iOS 27 on/off switch whose thumb turns into glass under the finger.
- GlassSwitchBuilder: Builds a glass switch from `details`.
- GlassSwitchDetails: What a `GlassSwitchBuilder` builds a switch from.
- GlassSwitchLabels: The marks On/Off Labels draws on a glass switch's track, a part of its look a raw switch's builder may keep: a bar while the switch is on and a ring while it is off.
- GlassSwitchMetrics: The geometry of a switch: its track, the thumb at rest and lifted, and the thumb's inset; iOS's by default.
- GlassSwitchStyle: The look of a `GlassSwitch`, like Flutter's `ButtonStyle`.
- GlassSwitchThumb: The thumb of a glass switch, a part of its look a raw switch's builder may keep: a platter of `color` that a finger lifts into a clear lens, where the switch's motion puts it.
- GlassSwitchTrack: The track of a glass switch, a part of its look a raw switch's builder may keep: a plain fill that turns from `inactiveColor` to `activeColor` with the switch's progress, with its focus ring and hover response.
- RawGlassSwitch: A switch with the measured motion of iOS 27's `UISwitch` and no look of its own: `builder` decides how it looks.
