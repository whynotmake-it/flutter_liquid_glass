---
title: Segmented control
words: SegmentedButton, ToggleButtons, CupertinoSlidingSegmentedControl, ChoiceChip, chips
names: GlassSegment, GlassSegmentedControl, GlassSegmentedMetrics, GlassSegmentedStyle, GlassSelectorBody, GlassSelectorBuilder, GlassSelectorCollapse, GlassSelectorDetails, GlassSelectorItemBuilder, GlassSelectorItemDetails, GlassSelectorLens, RawGlassSelector
---

# Segmented control

One choice out of a few, side by side. A lens lies over the selected segment, and a finger can pick it up and carry it to another.

*Recording: A finger picks up the white lens over Day, which turns to clear glass, carries it across Week and Month to Year and lets go. A tap on Day brings it back.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const Range({super.key}) extends StatefulWidget {
  @override
  State<Range> createState() => _RangeState();
}

class _RangeState() extends State<Range> {
  var _range = 'Day';

  @override
  Widget build(BuildContext context) => GlassSegmentedControl<String>(
    segments: const [
      GlassSegment(value: 'Day', label: Text('Day')),
      GlassSegment(value: 'Week', label: Text('Week')),
      GlassSegment(value: 'Month', label: Text('Month')),
      GlassSegment(value: 'Year', label: Text('Year')),
    ],
    groupValue: _range,
    onChanged: (range) => setState(() => _range = range),
    semanticLabel: 'Range',
  );
}
```

## Use it

Give `GlassSegmentedControl` one `GlassSegment` per choice, each with the value it stands for and
the label it shows. `groupValue` is the selected value, and `onChanged` gets the new one. The values
can be of any type; an enum reads best:

```dart
GlassSegmentedControl<Period>(
  segments: const [
    GlassSegment(value: Period.day, label: Text('Day')),
    GlassSegment(value: Period.week, label: Text('Week')),
    GlassSegment(value: Period.month, label: Text('Month')),
  ],
  groupValue: period,
  onChanged: (value) => setState(() => period = value),
)
```

The control holds no state of its own. If you don't pass the new value back, the lens returns to the
segment you still name.

It fills the width it is given and shares it equally. In a row that leaves the width open, it takes
the width its labels need together and still shares it equally, which cuts a label longer than the
others. Give it a width there, or [size the segments by their labels](#give-a-long-label-its-room).

The held lens is liquid glass under a [`GlassScope`](guide/scope). Without one above, it fades
under a finger and gets a rim instead.

## What a finger can do

- **Tap a segment.** It is selected when the finger leaves, and the lens travels there, lifting on
  the way.
- **Hold the selected segment.** The lens lifts off, 24 points wider and 16 taller than it rests, and
  turns into clear glass. It bends the labels at its rim and doesn't magnify them.
- **Drag it.** The lens follows the finger, and the segment under the finger is selected at the
  release. Past the first or last segment the lens pulls on a rubber band.
- **Touch another segment and slide.** Its label dims, and the dimming follows the finger from
  segment to segment. The one under it at the release is selected.

A finger that leaves more than 70 points away from the control selects nothing. Each segment takes a
finger over a height of 44 points, though the control is 32 tall, as far as the parent leaves that
room.

In a scroll view the control waits 0.15 seconds before it answers, or until the finger moves 10
points sideways, so a scroll that starts on it selects nothing.

`onChanged` runs once, at the release. A `groupValue` that your app changes moves the lens there
without lifting it, and one that arrives while a finger is on the control shows when it leaves. The
control plays no haptic.

## Show icons

A label is any widget. An icon needs a `semanticLabel` for a screen reader; from a `Text` it is read
for you. The default track is almost clear, so over a photo give the control
[colors that hold](#change-its-colors), as here.

*Recording: Three segments with a sun, a drop and a snowflake stand over a photo. The lens is dragged from the sun to the drop, and the photo behind changes from dunes to a coast.*

```dart
Widget _picker() => GlassSegmentedControl<Photo>(
  segments: const [
    GlassSegment(
      value: Photo.dunes,
      label: Icon(CupertinoIcons.sun_max_fill, size: 17),
      semanticLabel: 'Desert',
    ),
    GlassSegment(
      value: Photo.coast,
      label: Icon(CupertinoIcons.drop_fill, size: 17),
      semanticLabel: 'Coast',
    ),
    GlassSegment(
      value: Photo.alpine,
      label: Icon(CupertinoIcons.snow, size: 17),
      semanticLabel: 'Mountains',
    ),
  ],
  groupValue: _view,
  onChanged: (view) => setState(() => _view = view),
  semanticLabel: 'Viewpoint',
  style: GlassSegmentedControl.styleFrom(
    backgroundColor: const Color(0x66000000),
    thumbColor: const Color(0x4DFFFFFF),
    foregroundColor: const Color(0xFFFFFFFF),
  ),
);
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Give a long label its room

`proportionalWidth` shares the width by what each label needs, which is its own width and 9.15 points
on each side. The lower control has it:

*Recording: The same three labels twice. With equal widths the long one is cut off; sized by their labels all three fit.*

```dart
GlassSegmentedControl<String>(
  proportionalWidth: true,
  segments: _segments,
  groupValue: _filter,
  onChanged: _pick,
),
```

Where the width is left open, each segment is then exactly as wide as its label needs, and at least
as wide as the control is tall. A label stays on one line and ends in dots where it doesn't fit.
`GlassSegment.width` fixes the width of one segment, and the others share the rest.

The selected label is a little bolder. The control measures both weights and takes the wider, so
nothing shifts as the selection moves.

## Many segments, and some of them off

Seven short labels still fit a phone. For more, or for longer ones, a
[pop-up button](widgets/pop-up-button) takes less room.

*Recording: Seven days in a row, Sunday in gray. The lens is dragged from Tuesday across the week and let go over Saturday. A tap on Tuesday brings it back.*

```dart
Widget build(BuildContext context) => GlassSegmentedControl<String>(
  segments: [
    for (final day in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
      GlassSegment(value: day, label: Text(day), enabled: day != 'Sun'),
  ],
  groupValue: _day,
  onChanged: (day) => setState(() => _day = day),
  semanticLabel: 'Day of the visit',
);
```

`enabled: false` turns off a single segment. Its label turns gray, or its icon to half its opacity.
The lens stops at its edge, and a drag that ends on it or beyond it selects nothing. A tap still
reaches the segments beyond, and the arrow keys step over it.

Leave `onChanged` and `onReselected` null and the whole control is disabled, at half opacity.

## Let people clear the choice

With `groupValue` null, or a value no segment has, nothing is selected and no lens shows.
`onReselected` runs when the selected segment is picked again, which is the place to clear it:

```dart {8-9}
GlassSegmentedControl<Seat>(
  segments: const [
    GlassSegment(value: Seat.window, label: Text('Window')),
    GlassSegment(value: Seat.aisle, label: Text('Aisle')),
  ],
  groupValue: seat,
  onChanged: (value) => setState(() => seat = value),
  // A second tap means no preference.
  onReselected: (_) => setState(() => seat = null),
)
```

## Use the segments as buttons

`GlassSegmentedControl.momentary` selects nothing. A touch calls `onChanged` right when the finger
lands, and the lens flashes on that segment for a fifth of a second. Inside a scroll view it waits
until the touch is known not to be a scroll.

*Recording: Slower, Reset and Faster under the number 96. Three taps on Faster flash a lens there and count up to 108, a tap on Reset goes back.*

```dart
GlassSegmentedControl<int>.momentary(
  segments: const [
    GlassSegment(value: -4, label: Text('Slower')),
    GlassSegment(value: 0, label: Text('Reset')),
    GlassSegment(value: 4, label: Text('Faster')),
  ],
  onChanged: (step) =>
      setState(() => _beats = step == 0 ? 96 : _beats + step),
  semanticLabel: 'Tempo',
),
```

To count up or down while a finger stays, use a [stepper](widgets/stepper).

## Add and remove segments

Segments are told apart by their values. Change the list inside `withSpring` and the ones that stay
slide to their new places, the new ones fade in and the lens stays with its segment:

*Recording: A tap on a plus button slides Balcony in between Kitchen and Study. A tap on the minus takes it out again.*

```dart
void _toggleBalcony() => withSpring(Spring.snappy, () {
  setState(() {
    _rooms = _rooms.contains(_balcony)
        ? ['Kitchen', 'Study']
        : ['Kitchen', _balcony, 'Study'];
    if (!_rooms.contains(_room)) _room = _rooms.first;
  });
});
```

The change takes 0.25 seconds, measured on iOS, whatever spring you pass. Outside `withSpring` it
jumps.

## Make it larger

Labels keep their 13 points at every text size and under Bold Text. That is what iOS does, measured
up to the largest accessibility size. Where the choice has to be easy to read or to hit, set the
text styles and the metrics together:

*Recording: A tall control with the numbers 1, 2, 4 and 6 in large type. The lens is dragged from 2 to 4.*

```dart
Widget build(BuildContext context) => GlassSegmentedControl<int>(
  segments: [
    for (final people in const [1, 2, 4, 6])
      GlassSegment(value: people, label: Text('$people')),
  ],
  groupValue: _people,
  onChanged: (people) => setState(() => _people = people),
  semanticLabel: 'Servings',
  style: GlassSegmentedControl.styleFrom(
    metrics: const GlassSegmentedMetrics(height: 52, inset: 3, padding: 16),
    textStyle: const TextStyle(fontSize: 22),
    selectedTextStyle: const TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w600,
    ),
  ),
);
```

`GlassSegmentedMetrics.height` is the control's height, `GlassSegmentedMetrics.inset` the gap around
the resting lens, and `GlassSegmentedMetrics.padding` the room beside a label where the label sets
the width. The lens still lifts by 24 and 16 points, which are measured at the size iOS draws.

**Follow the text size** To let the labels grow with the reader's text size, scale the font size and the height you pass with
`MediaQuery.textScalerOf(context)`.

## Change its colors

*Recording: A green lens over a dark green track is dragged from Pick up to Courier. Its label is white, the others are dimmer.*

```dart
Widget build(BuildContext context) => GlassSegmentedControl<String>(
  segments: const [
    GlassSegment(value: 'Pick up', label: Text('Pick up')),
    GlassSegment(value: 'Courier', label: Text('Courier')),
    GlassSegment(value: 'Post', label: Text('Post')),
  ],
  groupValue: _how,
  onChanged: (how) => setState(() => _how = how),
  semanticLabel: 'Delivery',
  style: const GlassSegmentedStyle(
    backgroundColor: WidgetStatePropertyAll(Color(0xFF0F4A32)),
    thumbColor: WidgetStatePropertyAll(Color(0xFF23895A)),
    foregroundColor: WidgetStateMapper({
      WidgetState.selected: Color(0xFFFFFFFF),
      WidgetState.any: Color(0xB3FFFFFF),
    }),
  ),
);
```

`backgroundColor` and `thumbColor` answer to the control's states. `foregroundColor` and `textStyle`
answer to each segment's: `selected` is the label inside the lens, `disabled` one that is off. So one
style can give the selected label a color of its own, as here. A state a property gives null for
falls through to the theme, then to the default.

`thumbColor` fills the lens at rest. While a finger holds it, the lens is clear glass, so pick a
selected color that reads on the track too.

Where one color does for every state, `GlassSegmentedControl.styleFrom` takes plain ones. Its
`textStyle` is for the labels that aren't selected and `selectedTextStyle` for the one that is, so
set both to change the size. The defaults they fall back to are public:
`GlassSegmentedControl.defaultThumbColor`, `GlassSegmentedControl.defaultDisabledForegroundColor`,
`GlassSegmentedControl.defaultTextStyle` and `GlassSegmentedControl.defaultSelectedTextStyle`. The
track is `GlassColors.tertiarySystemFill`.

To change every segmented control of an app, put the style in the theme once:

```dart
GlassScope(
  theme: GlassThemeData(
    styles: [
      GlassSegmentedControl.styleFrom(
        backgroundColor: brand.withValues(alpha: 0.2),
      ),
    ],
  ),
  child: app,
)
```

## Make it yours

Each level below keeps the lens's motion, the touch, the keys and what a screen reader says.

As iOS draws it:

```dart
Widget build(BuildContext context) => GlassSegmentedControl<String>(
  segments: const [
    GlassSegment(value: 'Day', label: Text('Day')),
    GlassSegment(value: 'Week', label: Text('Week')),
    GlassSegment(value: 'Month', label: Text('Month')),
    GlassSegment(value: 'Year', label: Text('Year')),
  ],
  groupValue: _range,
  onChanged: (range) => setState(() => _range = range),
  semanticLabel: 'Range',
);
```

Style:

```dart
Widget build(BuildContext context) => GlassSegmentedControl<String>(
  segments: const [
    GlassSegment(value: 'Pick up', label: Text('Pick up')),
    GlassSegment(value: 'Courier', label: Text('Courier')),
    GlassSegment(value: 'Post', label: Text('Post')),
  ],
  groupValue: _how,
  onChanged: (how) => setState(() => _how = how),
  semanticLabel: 'Delivery',
  style: const GlassSegmentedStyle(
    backgroundColor: WidgetStatePropertyAll(Color(0xFF0F4A32)),
    thumbColor: WidgetStatePropertyAll(Color(0xFF23895A)),
    foregroundColor: WidgetStateMapper({
      WidgetState.selected: Color(0xFFFFFFFF),
      WidgetState.any: Color(0xB3FFFFFF),
    }),
  ),
);
```

Your parts:

```dart
Widget build(BuildContext context) => GlassSegmentedControl<String>(
  segments: const [
    GlassSegment(value: 'Dawn', label: Text('Dawn')),
    GlassSegment(value: 'Dusk', label: Text('Dusk')),
    GlassSegment(value: 'Night', label: Text('Night')),
  ],
  groupValue: _hour,
  onChanged: (hour) => setState(() => _hour = hour),
  semanticLabel: 'Hour',
  style: GlassSegmentedControl.styleFrom(
    foregroundColor: const Color(0xFFFFFFFF),
    metrics: const GlassSegmentedMetrics(height: 48, inset: 4, padding: 14),
    builder: (context, details) => Stack(
      children: [
        Positioned.fill(
          child: ClipRSuperellipse(
            borderRadius: BorderRadius.circular(24),
            child: Image(image: Photo.dunes.image, fit: BoxFit.cover),
          ),
        ),
        details.items(
          lens: GlassSelectorLens(
            details: details,
            color: const Color(0x47FFFFFF),
          ),
        ),
      ],
    ),
  ),
);
```

Raw:

```dart
Widget build(BuildContext context) => RawGlassSelector(
  itemCount: _ways.length,
  selectedIndex: _way,
  onChanged: (way) => setState(() => _way = way),
  semanticLabel: 'Way to travel',
  itemLabels: const ['Car', 'Bus', 'Train', 'Plane'],
  layout: const SegmentedSelectorLayout(
    metrics: GlassSegmentedMetrics(height: 66, inset: 5, padding: 10),
  ),
  itemBuilder: (context, item) => _Way(
    icon: _ways[item.index].$1,
    time: _ways[item.index].$2,
    picked: item.states.contains(WidgetState.selected),
  ),
  builder: (context, details) => Stack(
    children: [
      Positioned.fill(
        child: GlassSelectorBody(details: details, role: GlassRole.bar),
      ),
      details.items(
        lens: GlassSelectorLens(
          details: details,
          color: const Color(0xFF0A84FF),
        ),
      ),
    ],
  ),
);
```

`GlassSegmentedStyle.builder` replaces the track and the lens of a `GlassSegmentedControl`. The
labels and their styles stay, and so does everything a finger can do. The half opacity of a disabled
control belongs to the stock look, so draw that from `details.states`. `RawGlassSelector` also asks
you for the items, by index. Both call a `GlassSelectorBuilder` with a `GlassSelectorDetails`:

- `body`: `MotionSelection<GlassFrame>`. The frames of the track or bar, which fills the selector: the glow a finger raises on a tab bar.
- `lens`: `MotionSelection<GlassFrame>`. The frames of the lens in the selector's box: where it sits, how it stretches, and how far a finger has lifted it into glass.
- `selectedIndex`: `int?`. The selected item, or null when none is and the lens is hidden.
- `states`: `Set<WidgetState>`. The states the selector is in.
- `lensContent`: `ValueNotifier<GlassLensContent?>?`. Where the renderer of the lens given to `items` reports how its lens shows the selected copies the selector draws over it, or null where the selector draws them as they are.

Place `GlassSelectorDetails.items` exactly once, over whatever you draw for the track: it lays out
the segments and gives the control its size. It takes the lens, because the lens lies between two
copies of the items. The regular ones are below it. The selected ones show only inside it, bent at
its rim.

The stock look is two parts, and your builder may keep either:

- `GlassSelectorBody` is the track, glass of the role you give it, tinted with `color`.
- `GlassSelectorLens` is the lens, a platter at rest and clear glass under a finger. Without a `color`
  the platter is white in dark too, so give it `GlassSegmentedControl.defaultThumbColor` to keep the
  stock one. A builder that draws its own should hand `details.lensContent` to `GlassSurface.live`,
  so the copy inside bends as the glass does.

`details.lens` moves in every frame, and the builder does not run for it. The
[day track](gallery/day-track) paints a sky that follows it, and the
[mode selector](gallery/mode-selector) tints the lens by where it is.

### The raw selector

`RawGlassSelector` builds each item with a `GlassSelectorItemBuilder`, twice: once as it looks in the
row and once with `WidgetState.selected` for the copy inside the lens. Read the state from
`GlassSelectorItemDetails.states` and nothing else has to know which segment is selected.

```dart {5-8}
RawGlassSelector(
  itemCount: icons.length,
  selectedIndex: mode,
  onChanged: (index) => setState(() => mode = index),
  itemBuilder: (context, item) => Icon(
    icons[item.index],
    color: item.states.contains(WidgetState.selected) ? brand : ink,
  ),
  itemLabels: const ['Walk', 'Ride', 'Drive'],
  layout: const SegmentedSelectorLayout(proportional: true),
  builder: (context, details) => Stack(
    children: [
      Positioned.fill(child: GlassSelectorBody(details: details)),
      details.items(lens: GlassSelectorLens(details: details)),
    ],
  ),
)
```

What a `GlassSegment` would carry is spread over the selector's own parameters. `itemLabels` is what
a screen reader says, since the items themselves are not read. `disabledItems` are the ones that are
off. `itemKeys` tell items apart when the list changes. `selectionFollowsFocus: false` lets the arrow
keys move the focus alone, and leaves the selection to Space and Enter.

`layout` decides how it moves. `SegmentedSelectorLayout` is this control, with its metrics, fixed or
proportional widths and the momentary mode. `TabBarSelectorLayout` is the [tab bar](widgets/tab-bar),
which is built on the same core. Only that one takes a `collapse`: a `GlassSelectorCollapse` turns
the bar into a circle and back as a page scrolls.

## Accessibility

- **Screen reader.** Each segment is a button in a group where one is selected, read by its text or
  its `semanticLabel`. The control's own `semanticLabel` names the group.
- **Keys.** The control is one stop for Tab, entered at the selected segment. The arrow keys move and
  select, Home and End go to the first and the last. Space and Enter pick the selected one again,
  which calls `onReselected`. On a momentary control the arrows only move the focus, and Space and
  Enter press.
- **Mouse.** Hovering washes over one segment in `hoverColor`. Focus from a keyboard draws a ring
  inside the segment in `focusColor`. A transparent color shows neither.
- **Right to left.** The segments run from the right, and the arrow keys turn with them.
- **Reduce Motion.** The lens doesn't lift or travel. The selection appears at the new segment, and
  the selected one can't be dragged.
- **Increase Contrast.** The track gets stronger. So does the gray of a disabled label in light, and
  the resting lens in dark.

## Test it

`apple_liquid_glass_test` taps the segment with a value and waits until the lens rests:

```dart
testWidgets('the week shows seven days', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: VisitsPage()));
  await tester.selectGlassSegment(
    find.byType(GlassSegmentedControl<Period>),
    Period.week,
  );
  expect(find.text('Sunday'), findsOneWidget);
});
```

A raw selector has no values, so `selectGlassSelectorItem` takes an index.

## Reference

- `segments`: `List<GlassSegment<T>>`. The segments, in reading order.
- `groupValue`: `T?`. The value of the selected segment, or null for none (`UISegmentedControl.noSegment`); see `RawGlassSelector.selectedIndex`.
- `onChanged`: `ValueChanged<T>?`. Called with the value of the segment the user selects; with `onReselected` null too, the control is disabled.
- `onReselected`: `ValueChanged<T>?`. Called with the selected segment's value when the user selects it again: to deselect it, set `groupValue` to null.
- `proportionalWidth`: `bool`, by default `false`. Whether segments are as wide as their labels rather than equal (UIKit `apportionsSegmentWidthsByContent`).
- `style`: `GlassSegmentedStyle?`. The look, over the theme's and the control's defaults.
- `statesController`: `WidgetStatesController?`. Where the control writes its states, or null for its own.
- `focusNode`: `FocusNode?`. The control's focus node, or null for its own.
- `autofocus`: `bool`, by default `false`. Whether the control takes focus when it first appears.
- `semanticLabel`: `String?`. What accessibility reads for the control as a whole.

What a segment carries:

- `value`: `T`. The value the segment stands for.
- `label`: `Widget`. What the segment shows, usually a [`Text`](https://api.flutter.dev/flutter/widgets/Text-class.html) or an icon.
- `enabled`: `bool`. Whether the segment can be selected (UIKit `setEnabled(_:forSegmentAt:)`).
- `width`: `double?`. The width of the segment in points, or null to share the room with the other segments (UIKit `setWidth(_:forSegmentAt:)`).
- `semanticLabel`: `String?`. What accessibility reads for the segment; null reads the text of its label: a [`Text`](https://api.flutter.dev/flutter/widgets/Text-class.html)'s, or an `Icon`'s semantic label.

- GlassSegment: One segment of a `GlassSegmentedControl`.
- GlassSegmentedControl: An iOS 27 segmented control: a row of segments, one of them selected under a sliding lens.
- GlassSegmentedMetrics: The geometry of a segmented control: its height, the gap between its track and the resting lens, and the padding a segment sized by its content gives its item; iOS's by default.
- GlassSegmentedStyle: The look of a `GlassSegmentedControl`, like Flutter's `ButtonStyle`.
- GlassSelectorBody: The body of a glass selector, a part of its look a raw selector's builder may keep: its track or bar as glass of `role`, tinted `color`, at the frames the selector's motion gives it, filling its box.
- GlassSelectorBuilder: The builder runs when its core builds with new details (its states, or an input that changes what it draws) and again when something it reads from its context changes; never on a frame of the core's motion, which reaches the look through the details' selections. A core may skip a run when nothing it hands the builder changed.
- GlassSelectorCollapse: What turns a tab bar selector into a circle and back: the same bar throughout, its glass and content following `morph`, whatever asks for it (a scroll, a search).
- GlassSelectorDetails: What a `GlassSelectorBuilder` builds a selector from.
- GlassSelectorItemBuilder: Builds an item of a `RawGlassSelector` from its details: its index and its own states, which include [`WidgetState.selected`](https://api.flutter.dev/flutter/widgets/WidgetState.html#selected) for the selected item, [`WidgetState.disabled`](https://api.flutter.dev/flutter/widgets/WidgetState.html#disabled) for an item that cannot be selected, and the pressed, hovered and focused states of the item's own target: a touch presses the item it lands on until the finger moves and the lens takes it.
- GlassSelectorItemDetails: What a `GlassSelectorItemBuilder` builds an item from.
- GlassSelectorLens: The lens of a glass selector, a part of its look a raw selector's builder may keep: UIKit's lifted lens (`GlassLens.selection`) that a finger drags across the items, where the selector's motion puts it, bending the items under it as the renderer shows content.
- RawGlassSelector: A pick-one control with the measured selection lens of iOS 27 and no look of its own: `builder` decides how it looks.
