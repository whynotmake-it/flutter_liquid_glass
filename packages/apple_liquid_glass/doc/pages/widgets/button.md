---
title: Button
words: ElevatedButton, FilledButton, TextButton, OutlinedButton, IconButton, CupertinoButton, FloatingActionButton, fab
names: GlassButton, GlassButtonBuilder, GlassButtonDetails, GlassButtonFill, GlassButtonLabel, GlassButtonRole, GlassButtonStyle, GlassClearButton, GlassControlSize, RawGlassButton
---

# Button

Runs an action. A glass body that lifts toward the finger, leans after it and glows under it, in eight kinds from clear glass to plain text.

*Recording: A finger holds a glass Shuffle button, which swells and leans after it as it drags away. On release the button springs back, Play turns into Pause, and a tap turns it back.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const AlbumActions({super.key}) extends StatefulWidget {
  @override
  State<AlbumActions> createState() => _AlbumActionsState();
}

class _AlbumActionsState() extends State<AlbumActions> {
  var _playing = false;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      GlassButton(
        onPressed: () => setState(() => _playing = true),
        child: const Text('Shuffle'),
      ),
      GlassButton.prominent(
        onPressed: () => setState(() => _playing = !_playing),
        child: Text(_playing ? 'Pause' : 'Play'),
      ),
    ],
  );
}
```

## Use it

- `onPressed` runs when the finger leaves. Leave it null and the button is disabled.
- `child` is the label, a `Text` or an `Icon`. The button gives it its font, size and color.
- `semanticLabel` is what a screen reader says. A text label reads itself, an icon needs one.

The glass needs a [`GlassScope`](guide/scope) above. Without one the button draws a flat translucent
fill and otherwise works the same.

The button is as wide as its label. Give it a width from outside, and it takes that:

```dart
SizedBox(
  width: double.infinity,
  child: GlassButton.prominent(
    onPressed: () {},
    child: const Text('Start trip'),
  ),
)
```

## Pick a kind

Each kind is a constructor, and all of them take the same parameters.

### On glass

*Recording: Four glass buttons over a photo of sand dunes: regular, prominent in blue, clear, and clear under a gray. Each swells as a finger holds it.*

```dart
children: [
  GlassButton(onPressed: () {}, child: const Text('Regular')),
  GlassButton.prominent(onPressed: () {}, child: const Text('Prominent')),
  GlassButton.clear(
    onPressed: () {},
    style: _overPhoto,
    child: const Text('Clear'),
  ),
  GlassButton.prominentClear(
    onPressed: () {},
    style: _overPhoto,
    child: const Text('Prominent clear'),
  ),
],
```

| Constructor | Its glass | For |
| --- | --- | --- |
| `GlassButton` | Regular, blurs what is behind it | Any action over content |
| `GlassButton.prominent` | Regular, tinted with the theme's primary color | The main action of a screen |
| `GlassButton.clear` | Clear, shows what is behind it | A photo, a map, a video |
| `GlassButton.prominentClear` | Clear under a gray | The main action over those |

The label of a prominent button is white or black, whichever reads on its tint. Clear glass gives the
label no such help: it stays the label color of the theme, which may be lost in the picture. Set a
`foregroundColor` that reads on your picture, as the demo does.

### Without glass

*Recording: Plain, gray, tinted and filled buttons in a row, and the same four disabled below.*

```dart
children: [
  GlassButton.plain(onPressed: onPressed, child: const Text('Plain')),
  GlassButton.gray(onPressed: onPressed, child: const Text('Gray')),
  GlassButton.tinted(onPressed: onPressed, child: const Text('Tinted')),
  GlassButton.filled(onPressed: onPressed, child: const Text('Filled')),
],
```

`GlassButton.plain`, `GlassButton.gray`, `GlassButton.tinted` and `GlassButton.filled` draw no glass.
Use them inside content: in a list, on a card, or on something that is glass already. Under a finger
they dim and stay where they are.

## Show an icon

*Recording: Three round glass buttons over a city at night: previous, play and next. A tap turns play into pause, and the next button leans after a finger.*

```dart
Widget _round(IconData icon, String label, VoidCallback onPressed) =>
    GlassButton(
      onPressed: onPressed,
      semanticLabel: label,
      style: GlassButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: const Size.square(48),
      ),
      child: Icon(icon),
    );
```

An `Icon` draws at 22 points in the color of the label. In the default padding it makes a capsule
46 points wide. For a circle, drop the padding and give the button a square `minimumSize`: the glass
is a capsule, and a capsule as wide as it is high is a circle.

An icon beside a text goes into a `Row` that is no wider than it has to be:

```dart
GlassButton(
  onPressed: () {},
  style: GlassButton.styleFrom(iconSize: 18),
  child: const Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [Icon(CupertinoIcons.share), Text('Share')],
  ),
)
```

## Change its size

*Recording: The same glass button in three sizes, small, medium and large.*

```dart
for (final size in GlassControlSize.values)
  GlassButton(
    onPressed: () {},
    style: GlassButton.styleFrom(controlSize: size),
    child: const Text('Add stop'),
  ),
```

A `GlassControlSize` sets the text and the space around it, as on iOS:

| Size | Height | Text | Corner without glass |
| --- | --- | --- | --- |
| `GlassControlSize.small` | 28 | 15 | 14 |
| `GlassControlSize.medium` | 34.33 | 17 | 17 |
| `GlassControlSize.large` | 50.33 | 17 | 25 |

Medium is the default. The heights are for one line at the default text size. A larger text size
grows the label, and the button grows around it.

To size every button of a card or a screen, set the size in a theme around it:

```dart
GlassTheme(
  data: GlassThemeData(
    styles: [GlassButton.styleFrom(controlSize: GlassControlSize.small)],
  ),
  child: child,
)
```

### A second line

*Recording: Two buttons side by side. The prominent one has a bold title and a smaller second line about the price.*

```dart
GlassButton.prominent(
  onPressed: () {},
  role: GlassButtonRole.primary,
  subtitle: const Text('Then 24.99 a year'),
  child: const Text('Try a month free'),
),
```

`subtitle` puts a 13 point line under the title. `role: GlassButtonRole.primary` draws the title
semibold, which is how iOS marks the button people are most likely to want. The role changes nothing
else: the tint is the constructor's.

**There is no destructive role** On iOS a destructive button looks like any other, so this one has no such role. Red belongs to a
`GlassMenuItem` with `destructive`, or to a `GlassAlertAction.destructive` in the alert that asks
first. To tint the button itself, pass `GlassColors.systemRed` as its `backgroundColor`.

## What a finger can do

A touch lifts the glass before anything is decided. The body swells, by 16 points along the longer
side of a small button and by less as buttons get larger, a glow follows the finger, and a drag
stretches the button toward it. All of it springs back when the finger leaves.

- **Slide away.** A release within 70 points of the button still presses it. Farther out it presses
  nothing, unless the finger comes back first.
- **Small buttons.** A finger takes the button anywhere in the 44 x 44 points around it, as far as
  the parent leaves that room.
- **In a scroll view.** The glass lifts at once. A finger that starts to scroll within 0.15 seconds
  takes the list along, and the button presses nothing. After that the touch is the button's, and the
  list stays where it is.
- **Disabled under a finger.** The press ends and `onPressed` is not called.

The button plays no haptic. If yours should, call one in `onPressed`.

### Repeat while held

*Recording: A finger holds a plus 30 seconds button, and the time beside it climbs from 1:30, every half second and then faster.*

```dart
GlassButton(
  autorepeat: true,
  onPressed: () => setState(() => _seconds += 30),
  child: const Text('+30 s'),
),
```

With `autorepeat`, a held button runs `onPressed` every half second. After six times it goes ten
times a second, and from the twentieth on twenty times. The release that ends a repeat adds nothing.
A quick tap still counts as one.

Slide the finger away and the repeat pauses. When the finger is back, it goes on at half a second. To
count up and down, [`GlassStepper`](widgets/stepper) does both.

## Disable it, or show that it works

Without `onPressed` the button takes no touch, key or focus, and its label turns gray. A glass button
keeps its glass, a prominent one trades its tint for gray.

*Recording: A tap on Sync now puts a spinner in front of the label, which says Syncing for two seconds.*

```dart
Future<void> _sync() async {
  if (_syncing) return;
  setState(() => _syncing = true);
  await Future<void>.delayed(const Duration(seconds: 2));
  if (mounted) setState(() => _syncing = false);
}

@override
Widget build(BuildContext context) => GlassButton.prominent(
  onPressed: _sync,
  loading: _syncing,
  child: Text(_syncing ? 'Syncing' : 'Sync now'),
);
```

`loading` puts a spinner before the text, and the button grows by its width. When the `child` is an
`Icon`, the spinner stands in its place.

A loading button still takes taps. Return early from the callback, as the demo does, and the button
keeps its color. Pass a null `onPressed` instead, and it turns gray as every disabled button does.

## Turn something on and off

*Recording: Bold and italic buttons under a line of text. Each tap changes the line and fills or empties the button.*

```dart
Widget _toggle(
  IconData icon,
  String label, {
  required bool isOn,
  required ValueChanged<bool> onChanged,
}) => GlassButton(
  isSelected: isOn,
  onPressed: () => onChanged(!isOn),
  semanticLabel: label,
  child: Icon(icon),
);
```

`isSelected` makes the button a toggle: true and false are its two states, and null, the default, is
a button that only acts. The button does not flip it. Your `onPressed` does.

While selected, a glass button takes the primary color as its tint, plain and gray ones look like a
tinted one, and a tinted one looks filled. Clear, filled and prominent buttons look the same either
way, so tell the states apart by the icon.

## Open a menu

*Recording: A tap on Sort trips grows a menu out of the button's glass. A tap on a row closes it back into the button.*

```dart
Widget build(BuildContext context) => GlassMenuAnchor(
  menuChildren: [
    for (final by in const ['Date', 'Distance', 'Name'])
      GlassMenuItem(
        title: by,
        state: by == _by ? GlassMenuItemState.on : GlassMenuItemState.off,
        onPressed: () => setState(() => _by = by),
      ),
  ],
  builder: (context, controller, child) => GlassButton(
    onPressed: controller.open,
    child: const Text('Sort trips'),
  ),
);
```

A `GlassMenuAnchor` around the button gives it a menu. The menu grows out of the button's own glass
and takes its tint and label along. [Menu](widgets/menu) has the rest.

## Share one glass

*Recording: One glass capsule over a coast with three icons: zoom out, zoom in and location. A tapped icon dims, and a tap on the location fills it with a pale blue until the next one.*

```dart
static final _tool = GlassButtonStyle(
  foregroundColor: WidgetStateProperty.resolveWith(
    (states) =>
        states.contains(WidgetState.selected) ? null : GlassColors.label,
  ),
  minimumSize: const WidgetStatePropertyAll(Size(56, 48)),
);

@override
Widget build(BuildContext context) => GlassSurface(
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      GlassButton.plain(
        onPressed: () => debugPrint('Zoom out'),
        style: _tool,
        semanticLabel: 'Zoom out',
        child: const Icon(CupertinoIcons.minus),
      ),
      GlassButton.plain(
        onPressed: () => debugPrint('Zoom in'),
        style: _tool,
        semanticLabel: 'Zoom in',
        child: const Icon(CupertinoIcons.plus),
      ),
      GlassButton.plain(
        isSelected: _follows,
        onPressed: () => setState(() => _follows = !_follows),
        style: _tool,
        semanticLabel: 'Follow me',
        child: const Icon(CupertinoIcons.location_fill),
      ),
    ],
  ),
);
```

Buttons that belong together stand in one body: put plain buttons in a
[`GlassSurface`](glass/surface). Each dims under a finger, and the glass holds still. A
`GlassSurface.interactive` holds still under its buttons too, and lifts only for a touch beside them.
Plain labels are in the primary color, so the demo gives them the label color and leaves the selected
one its own.

In a bar this is done for you: the buttons of a [toolbar](widgets/toolbar) that stand together share
a capsule, which lifts as one.

Glass buttons that stay apart but close to each other go into a `GlassContainer`:

```dart
GlassContainer(
  child: Row(
    spacing: 12,
    children: [
      GlassButton(onPressed: () {}, child: const Text('Reply')),
      GlassButton(onPressed: () {}, child: const Text('Archive')),
    ],
  ),
)
```

The container draws its buttons on one layer of glass, which reads what is behind them once. Give it
a `spacing`, and buttons that come closer than that flow into each other, where the device draws
liquid glass. [Containers and islands](glass/containers) shows what else it does.

## Clear or remove

*Recording: Two glass tokens, Low light and Pet safe, each with a small round cross at its end.*

```dart
GlassSurface(
  child: Padding(
    padding: const EdgeInsets.fromLTRB(14, 9, 10, 9),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        GlassDefaultTextStyle(
          role: GlassTextRole.body,
          child: Text(filter),
        ),
        GlassClearButton.textField(
          onPressed: () => setState(() => _filters.remove(filter)),
          semanticLabel: 'Remove $filter',
        ),
      ],
    ),
  ),
),
```

`GlassClearButton` is the cross iOS draws in a text field, for a field or a token of your own.
`GlassTextField` and `GlassSearchField` bring theirs along.

- `GlassClearButton.textField` is a disc that the cross is cut out of. It follows the `fontSize` you
  give it, and is 17 points across at the default 17.
- `GlassClearButton.searchField` is the cross of a search field in a 20 point box, in the `fill` and
  `cross` colors you give it.

Both take a finger in 44 x 44 points and read as "Clear text" in the app's language. When they clear
something else, say what in `semanticLabel`. A null `onPressed` disables them.

## Change its colors and shape

`GlassButton.styleFrom` builds a `GlassButtonStyle` from plain values. What you leave out comes from
the theme, then from iOS.

*Recording: A dark green glass button with rounded corners and a bold label leans after a finger.*

```dart
Widget build(BuildContext context) => GlassButton(
  onPressed: () => debugPrint('watering'),
  style: GlassButton.styleFrom(
    backgroundColor: const Color(0xFF2F7D4F),
    foregroundColor: const Color(0xFFF4FFE8),
    shape: const LiquidRoundedSuperellipse(radius: 14),
    textStyle: const TextStyle(fontWeight: FontWeight.w700),
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
  ),
  child: const Text('Water now'),
);
```

`backgroundColor` tints glass and fills a button without any. `shape` replaces the capsule, and the
glass bends light along the new edge.

In a `GlassButtonStyle` itself the fill, the label and icon colors, the text, the icon size, the
padding and the smallest size are a `WidgetStateProperty`, so one style can answer for each state. A
state it gives null for falls through to the theme, then to the default:

```dart
GlassButtonStyle(
  backgroundColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.error) ? GlassColors.systemRed : null,
  ),
)
```

The button writes the states it knows into its `statesController`: `disabled`, `pressed`, `hovered`,
`focused` and `selected`. One you add yourself, such as `error` above, stays until you take it out.

For every button of an app, put the style in the theme:

```dart
GlassScope(
  theme: GlassThemeData(
    primaryColor: brand,
    styles: [
      GlassButton.styleFrom(
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ],
  ),
  child: app,
)
```

A theme has one button style for all eight kinds. Leave `backgroundColor` out of it, or your regular
buttons take the tint that only prominent ones had. `primaryColor` reaches the kinds that use it.

## Make it yours

Each level below keeps the touch, the keys, the lift and the screen reader of the one before it.

As iOS draws it:

```dart
class const AlbumActions({super.key}) extends StatefulWidget {
  @override
  State<AlbumActions> createState() => _AlbumActionsState();
}

class _AlbumActionsState() extends State<AlbumActions> {
  var _playing = false;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      GlassButton(
        onPressed: () => setState(() => _playing = true),
        child: const Text('Shuffle'),
      ),
      GlassButton.prominent(
        onPressed: () => setState(() => _playing = !_playing),
        child: Text(_playing ? 'Pause' : 'Play'),
      ),
    ],
  );
}
```

Style:

```dart
Widget build(BuildContext context) => GlassButton(
  onPressed: () => debugPrint('watering'),
  style: GlassButton.styleFrom(
    backgroundColor: const Color(0xFF2F7D4F),
    foregroundColor: const Color(0xFFF4FFE8),
    shape: const LiquidRoundedSuperellipse(radius: 14),
    textStyle: const TextStyle(fontWeight: FontWeight.w700),
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
  ),
  child: const Text('Water now'),
);
```

Your parts:

```dart
Widget build(BuildContext context) => GlassButton(
  onPressed: _pour,
  style: GlassButtonStyle(
    controlSize: GlassControlSize.large,
    builder: (context, details) => GlassSurface.live(
      frame: details.body,
      states: details.statesListenable,
      child: CustomPaint(
        painter: _Water(_level),
        child: GlassButtonLabel(
          foregroundColor: GlassDynamicColor.resolve(
            GlassColors.label,
            context,
          ),
          controlSize: GlassControlSize.large,
          child: details.label,
        ),
      ),
    ),
  ),
  child: const Text('Fill the tank'),
);
```

Raw:

```dart
Widget build(BuildContext context) => RawGlassButton(
  onPressed: () => setState(() => _recording = !_recording),
  shape: const LiquidOval(),
  semanticLabel: _recording ? 'Stop recording' : 'Record',
  builder: (context, details) => GlassSurface.live(
    frame: details.body,
    states: details.statesListenable,
    glass: const Glass.clear(),
    child: SizedBox.square(
      dimension: 76,
      child: Center(child: details.label),
    ),
  ),
  child: AnimatedContainer(
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeInOut,
    width: _recording ? 28 : 58,
    height: _recording ? 28 : 58,
    decoration: BoxDecoration(
      color: const Color(0xFFFF3B30),
      borderRadius: BorderRadius.circular(_recording ? 7 : 29),
    ),
  ),
);
```

`GlassButtonStyle.builder` replaces the look inside a `GlassButton`, so it can live in the theme. The
style's `shape` still shapes `body`. The other fields, the kind and `loading` describe the stock look,
and nothing draws them for a builder of your own. `RawGlassButton` has no look and asks you for one.
Both call the same `GlassButtonBuilder` with a `GlassButtonDetails`:

- `body`: `MotionSelection<GlassFrame>`. The frames of the button's body: the measured lift, lean and touch glow, in the button's own box.
- `states`: `Set<WidgetState>`. The states the button is in.
- `label`: `Widget`. The button's label.
- `statesListenable`: `ValueListenable<Set<WidgetState>>?`. The button's states as they change, or null for a body that shows neither focus nor hover: a builder hands it to the `GlassSurface` of its body, whose renderer then draws the focus ring and the hover response.
- `role`: `GlassButtonRole`. The button's role (`RawGlassButton.role`).

`body` changes every frame of a press and the builder does not run for it. Hand it to
`GlassSurface.live`, which draws the glass where the press has it. A look that draws no glass can
leave it alone and read `states` instead: the builder runs again when they change.

The stock look is made of two parts, and your builder may keep either:

- `GlassButtonLabel` lays the label out: the text style, icon size, padding and smallest size, and
  the spinner with `loading`.
- `GlassButtonFill` is the flat fill of a gray, tinted or filled button. Its `opacity` dims the fill
  and leaves the label as it is.

A button drawn without glass at all is then a fill, a label and the states:

```dart
RawGlassButton(
  onPressed: () {},
  builder: (context, details) {
    final dim = details.states.contains(WidgetState.pressed) ? 0.6 : 1.0;
    return GlassButtonFill(
      color: brand,
      opacity: dim,
      shape: const LiquidRoundedSuperellipse(radius: 10),
      child: GlassButtonLabel(
        foregroundColor: ink.withValues(alpha: dim),
        child: details.label,
      ),
    );
  },
  child: const Text('Save'),
)
```

## Accessibility

- **Screen reader.** The button is one node that reads its label and that it is a button, over
  everything a finger can hit. A toggle also reads whether it is selected.
- **Keys.** Space and Enter press it under a `WidgetsApp`, through the app's `ActivateIntent`. Focus
  from a keyboard draws a ring around the button in `focusColor`: by default a shade of the tint, or
  of blue where there is none.
- **Mouse.** Hovering lights the glass half as much as a press, and dims a button without glass half
  as much. A `hoverColor` washes over the button instead.
- **Text size.** The label grows along iOS's curve for its text style, and the button with it.
- **Reduce Motion.** The glass glows under a finger and holds still.
- **Reduce Transparency and Increase Contrast.** The glass follows both, as every
  [`GlassSurface`](glass/surface) does.

## Test it

A button takes a plain `tap`. `settleMotion` then waits until the glass rests:

```dart
testWidgets('a tap starts the trip', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: TripPage()));
  await tester.tap(find.text('Start trip'));
  await tester.settleMotion();
  expect(find.text('On the way'), findsOneWidget);
});
```

A spinner never rests, so on a screen with a loading button `settleMotion` fails after ten seconds.
Move it on by hand there: `tester.pumpMotionFrames(30)` runs 30 frames.

## Reference

- `onPressed`: `VoidCallback?`. Called when the button is pressed; null disables it.
- `child`: `Widget`. The label.
- `style`: `GlassButtonStyle?`. The look, over the theme's and the button's defaults.
- `statesController`: `WidgetStatesController?`. Where the button writes its states, or null for its own.
- `isSelected`: `bool?`. Whether the button is a toggle that is on, as UIKit's `isSelected`; null for a button that is not a toggle (`RawGlassButton.isSelected`).
- `focusNode`: `FocusNode?`. The button's focus node, or null for its own.
- `autofocus`: `bool`, by default `false`. Whether the button takes focus when it first appears.
- `semanticLabel`: `String?`. What accessibility reads for the button; null lets its label speak.
- `loading`: `bool`, by default `false`. Whether a spinning `GlassActivityIndicator` shows in the label: in place of an [`Icon`](https://api.flutter.dev/flutter/widgets/Icon-class.html) label, else before the label, the button growing by its width, as UIKit's `showsActivityIndicator` puts its spinner in the image's place: a 75 point medium button turns 95.33 wide.
- `autorepeat`: `bool`, by default `false`. Whether a held button presses again 0.5 s after the touch and on UIKit's autorepeat clock after, as SwiftUI's `buttonRepeatBehavior(.enabled)` (`RawGlassButton.autorepeat`).
- `subtitle`: `Widget?`. A second line under `child`, as UIKit's `UIButton.Configuration` `subtitle`: footnote text, 13 points regular at the default text size, 1 point under the title (its `titlePadding`), centered with it: a medium button with a subtitle is 51 tall.
- `role`: `GlassButtonRole`, by default `GlassButtonRole.normal`. What the button does in its group, as UIKit's `UIButton.role`: a `GlassButtonRole.primary` button draws its title semibold in its control size's text role, so it grows by the wider text, and nothing else changes; a `GlassButtonStyle.textStyle` merges over that text, so only a weight of its own replaces the semibold. A style's builder reads the role as `GlassButtonDetails.role`.

What `GlassButtonStyle` holds:

- `backgroundColor`: `WidgetStateProperty<Color?>?`. The tint of a glass button's glass, or the fill of a gray, tinted or filled one; an untinted glass button's resolves to null, and a plain button draws no body to color but the fill of its selected state.
- `foregroundColor`: `WidgetStateProperty<Color?>?`. The color of the label's text, and of its icons without `iconColor`.
- `iconColor`: `WidgetStateProperty<Color?>?`. The color of the label's icons.
- `textStyle`: `WidgetStateProperty<TextStyle?>?`. The style of the label's text, merged over the text style of the `controlSize`'s role from the theme; its color comes from `foregroundColor`.
- `controlSize`: `GlassControlSize?`. The preset size, as UIKit's `buttonSize` and SwiftUI's `controlSize`: the text role and the insets the button takes where `textStyle` and `padding` leave them, and the corner of a flat fill; null is `GlassControlSize.medium`, UIKit's default.
- `padding`: `WidgetStateProperty<EdgeInsetsGeometry?>?`. The space around the label.
- `minimumSize`: `WidgetStateProperty<Size?>?`. The smallest size of the button.
- `iconSize`: `WidgetStateProperty<double?>?`. The size of the label's icons.
- `shape`: `LiquidShape?`. The outline of the button's glass, or of its fill, as UIKit's `cornerStyle` and SwiftUI's `buttonBorderShape` set it; null keeps a glass button's capsule and a gray, tinted or filled button's dynamic corner.
- `focusColor`: `Color?`. The ring around a button focused from the keyboard; null derives it from the glass's tint as Flutter's Cupertino button does, and a transparent color draws none.
- `hoverColor`: `Color?`. What a mouse over the button adds to its glass; null for a pressed glass's wash at half strength, and a transparent color shows none.
- `builder`: `GlassButtonBuilder?`. Builds the button's look in place of the default one; the button then ignores the other fields but `shape`, still its outline, and `backgroundColor`, still the tint a menu or a sheet that grows out of it starts from.

- GlassButton: An iOS 27 button: a glass capsule around a text or icon label.
- GlassButtonBuilder: Builds a glass button from `details`; it runs when the button builds, such as when its states change, never on a frame of its motion.
- GlassButtonDetails: What a `GlassButtonBuilder` builds a button from.
- GlassButtonFill: The fill of a gray, tinted or filled glass button, a part of its look a raw button's builder may keep: `color` at `opacity` in `shape`, else in iOS 27's rounded rectangle whose corner is `controlSize`'s own radius (`GlassControlSize.cornerRadius`), at most half the height; `child` over it.
- GlassButtonLabel: The label of a glass button, a part of its look a raw button's builder may keep: `child` centered in `padding`, at least `minimumSize`, its text in `textStyle` over `controlSize`'s role and in `foregroundColor`, grown on that role's curve, its icons `iconSize` in `iconColor`; while `loading`, an activity indicator before it, in place of an icon.
- GlassButtonRole: What a glass button does in its group, as UIKit's `UIButton.Role`.
- GlassButtonStyle: The look of a `GlassButton`, like Flutter's `ButtonStyle`.
- GlassClearButton: The clear button of a field, a part of its look a raw field's builder may keep: a cross on a disc that calls `onPressed` (usually the details' `clear`) and reads as a button labeled `semanticLabel`, by default `GlassLocalizations.clearTextLabel`.
- GlassControlSize: The preset sizes of a button: its text, insets and corners (UIKit `UIButton.Configuration.Size`, SwiftUI `controlSize`). Medium is the default, as in UIKit.
- RawGlassButton: Anything pressable with the measured press of an iOS 27 glass button and no look of its own: `builder` decides how it looks.
