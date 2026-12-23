---
title: Picker
words: CupertinoPicker, wheel, ListWheelScrollView
names: GlassPicker, GlassPickerColumn, GlassPickerStyle, GlassWheelFade, GlassWheelFadeStop, GlassWheelFrame, GlassWheelSelectionBuilder, GlassWheelSelectionDetails, RawGlassWheel
---

# Picker

Wheels of rows side by side, each turned by a finger until the row you want stands in the band.

*Recording: Two wheels on a sheet of glass over dunes. A finger turns the left one from 18 to 22 grams and the right one from medium fine to medium coarse, then turns both back.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/picker/_card.dart';

class const BrewPicker({super.key}) extends StatefulWidget {
  @override
  State<BrewPicker> createState() => _BrewPickerState();
}

class _BrewPickerState() extends State<BrewPicker> {
  static final _doses = [for (var g = 12; g <= 30; g++) '$g g'];
  static const _grinds = [
    'Espresso',
    'Fine',
    'Medium fine',
    'Medium',
    'Medium coarse',
    'Coarse',
  ];

  var _dose = 6;
  var _grind = 2;

  @override
  Widget build(BuildContext context) => GlassPicker(
    columns: [
      GlassPickerColumn(
        titles: _doses,
        value: _dose,
        onChanged: (row) => setState(() => _dose = row),
        semanticLabel: 'Dose',
        width: 104,
      ),
      GlassPickerColumn(
        titles: _grinds,
        value: _grind,
        onChanged: (row) => setState(() => _grind = row),
        semanticLabel: 'Grind',
      ),
    ],
  );
}
```

## Use it

A `GlassPicker` shows one wheel for each `GlassPickerColumn` you give it. A column is a control of its
own:

- `titles` are its rows, one line of text each. A column needs at least one.
- `value` is the row it shows, counted from 0.
- `onChanged` gets the row the wheel comes to rest on. Set `value` to it.
- `semanticLabel` names the wheel for a screen reader. The picker shows no name, so give one to every
  column.

The picker is 216 points tall and as wide as its parent lets it be, or 320 where nothing limits it.
It draws no ground, so stand it on a page, a sheet or a panel. The demo puts it on a `GlassSurface`.

For a date, a time or a duration use the wheels that already know their rows: `GlassMonthYearPicker`,
`GlassTimePicker` and `GlassCountDownPicker`.

## Set the columns

Columns share the width evenly, 5 points apart. Give one a `width` and the others share what it
leaves. Leave at least one without a width: when every column has one, they gather at the leading
side of the band.

*Recording: Three wheels: rounds, seconds of work and seconds of rest. The seconds turn past 55 to 0 and on, the rounds stop at 12.*

```dart
GlassPickerColumn(
  titles: _counts,
  value: _rounds,
  width: 90,
  onChanged: (row) => setState(() => _rounds = row),
  semanticLabel: 'Rounds',
),
GlassPickerColumn(
  titles: _seconds,
  value: _work,
  looping: true,
  onChanged: (row) => setState(() => _work = row),
  semanticLabel: 'Work',
),
```

`looping` repeats the rows past the last one, which suits minutes and hours. A wheel that doesn't
loop stops at its ends on a rubber band.

A title that is wider than its column ends in an ellipsis. Keep the list of titles in a field, not
in `build`: while it is the same list, a rebuild of your page builds none of the wheel's rows. For the
same reason a title you change inside that list doesn't show. Give the column a new list instead.

One wheel may decide the rows of another, as a brand decides its models. When the number of rows
changes, the wheel jumps to `value`, so give the new titles and a `value` among them in the same build.

## Read the choice

`onChanged` runs once a turn, when the wheel rests on another row than it began on. Every row that
passes plays a selection haptic, but calls nothing. A finger that turns the wheel and brings it back,
or catches a fling and holds it, has chosen nothing yet, so nothing is called.

The wheel jumps back to `value` if you don't take the new row. Refuse a row by leaving `value` as it
is, or send the wheel elsewhere by setting another one:

```dart
GlassPickerColumn(
  titles: sizes,
  value: size,
  onChanged: (row) => setState(() => size = soldOut.contains(row) ? 1 : row),
  semanticLabel: 'Size',
)
```

A `value` you set while a finger is on the wheel waits until the wheel rests. A tap on a row doesn't
turn the wheel to it, and a column without `onChanged` doesn't turn at all. It looks the same as the
others, so say elsewhere on the page why it stands still.

## Build the rows yourself

`GlassPickerColumn.builder` takes a widget for each row in place of a title. A row is 32 points tall,
and yours sits in the middle of it at its own size.

*Recording: A wheel of means of transport on a sheet of glass, each row a colored icon and a name. A finger turns it from tram to car and back.*

```dart
GlassPickerColumn.builder(
  count: Transport.values.length,
  value: _by.index,
  onChanged: (row) => setState(() => _by = Transport.values[row]),
  semanticLabel: 'Transport',
  rowLabel: (row) => Transport.values[row].title,
  itemBuilder: (context, row) {
    final Transport(:icon, :title, :color) = Transport.values[row];
    return SizedBox(
      width: 110,
      child: Row(
        spacing: 14,
        children: [
          Icon(icon, color: GlassDynamicColor.resolve(color, context)),
          Text(title),
        ],
      ),
    );
  },
),
```

`rowLabel` is what a screen reader says for a row, since it can't read your widget. Unlike a title, a
built row isn't magnified in the band. Give rows that start with an icon one width, as here, and
the icons stand in a line.

## Turn a wheel from code

Setting a new `value` jumps to it. To turn the wheel there, give the column a
`FixedExtentScrollController`, animate it, and set the value when it arrives:

*Recording: A wheel of beats per minute over three buttons. Allegro turns the wheel from 72 to 132, Adagio turns it back.*

```dart
Future<void> _turnTo(int bpm) async {
  await _wheel.animateToItem(
    bpm - _slowest,
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeInOutCubic,
  );
  if (mounted) setState(() => _bpm = bpm);
}

Widget _picker() => GlassPicker(
  columns: [
    GlassPickerColumn(
      titles: _tempos,
      value: _bpm - _slowest,
      onChanged: (row) => setState(() => _bpm = _slowest + row),
      scrollController: _wheel,
      semanticLabel: 'Beats per minute',
    ),
  ],
);
```

What you move is your own move: it calls no `onChanged` and plays no haptic. That is why the value
has to follow. A picker that rebuilds puts its wheels on their `value`, so without it the wheel goes
back to its old row. A rebuild on the way does the same and ends the turn, so don't call `setState`
around the picker until the wheel has arrived.

The wheel puts your controller on `value` when it first lays out, so `initialItem` has no effect. You
create the controller and you dispose it. On a looping wheel the controller counts on past the last
row: take the remainder by the number of rows to get the row.

## Change its look

*Recording: A wheel of roasts with caramel titles over a pale caramel band.*

```dart
Widget build(BuildContext context) => GlassPicker(
  style: GlassPickerStyle(
    bandColor: _caramel.withValues(alpha: 0.2),
    textStyle: const TextStyle(color: _caramel, fontWeight: FontWeight.w600),
  ),
  columns: [
    GlassPickerColumn(
      titles: _roasts,
      value: _roast,
      onChanged: (row) => setState(() => _roast = row),
      semanticLabel: 'Roast',
    ),
  ],
);
```

`GlassPickerStyle` colors the band and the titles. Titles are 21 points and grow to 23.5 in the band.
A `fontSize` in `textStyle` changes both in step, but the rows stay 32 points apart, so much larger
titles need a [wheel of your own](#the-wheel).

- `bandColor`: `Color?`. The capsule behind the selected rows; quaternarySystemFill by default.
- `textStyle`: `TextStyle?`. The titles' text, over 21 points in label; the selected title draws 23.5 points.
- `focusColor`: `Color?`. The ring inside the band of a wheel focused from the keyboard; null derives it from the theme's primary color as the other controls do, and a transparent color draws none.
- `hoverColor`: `Color?`. What a mouse over a wheel washes its band with; null for the controls' own wash, and a transparent color shows none.

Put it in the theme to change every picker below. A style on the widget goes over the theme's, field
by field:

```dart
GlassScope(
  theme: GlassThemeData(
    styles: [
      GlassPickerStyle(bandColor: brand.withValues(alpha: 0.12)),
    ],
  ),
  child: app,
)
```

The wheels of date and time pickers take this style too, and `GlassDatePickerStyle.wheels` goes over
it.

## Make it yours

As iOS draws it:

```dart
class const BrewPicker({super.key}) extends StatefulWidget {
  @override
  State<BrewPicker> createState() => _BrewPickerState();
}

class _BrewPickerState() extends State<BrewPicker> {
  static final _doses = [for (var g = 12; g <= 30; g++) '$g g'];
  static const _grinds = [
    'Espresso',
    'Fine',
    'Medium fine',
    'Medium',
    'Medium coarse',
    'Coarse',
  ];

  var _dose = 6;
  var _grind = 2;

  @override
  Widget build(BuildContext context) => GlassPicker(
    columns: [
      GlassPickerColumn(
        titles: _doses,
        value: _dose,
        onChanged: (row) => setState(() => _dose = row),
        semanticLabel: 'Dose',
        width: 104,
      ),
      GlassPickerColumn(
        titles: _grinds,
        value: _grind,
        onChanged: (row) => setState(() => _grind = row),
        semanticLabel: 'Grind',
      ),
    ],
  );
}
```

Style:

```dart
Widget build(BuildContext context) => GlassPicker(
  style: GlassPickerStyle(
    bandColor: _caramel.withValues(alpha: 0.2),
    textStyle: const TextStyle(color: _caramel, fontWeight: FontWeight.w600),
  ),
  columns: [
    GlassPickerColumn(
      titles: _roasts,
      value: _roast,
      onChanged: (row) => setState(() => _roast = row),
      semanticLabel: 'Roast',
    ),
  ],
);
```

Your parts:

```dart
@override
Widget build(BuildContext context) => SizedBox(
  width: 280,
  height: _cylinder.height,
  child: GlassWheelFrame(
    bandColor: GlassColors.quaternarySystemFill,
    bandHeight: _cylinder.row + 2,
    fade: const GlassWheelFade([
      GlassWheelFadeStop(29, 1),
      GlassWheelFadeStop(70, 0.6),
      GlassWheelFadeStop(100, 0),
    ]),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _wheel('Home', _home, (goals) => setState(() => _home = goals)),
        const Text(':', style: _digits),
        _wheel('Away', _away, (goals) => setState(() => _away = goals)),
      ],
    ),
  ),
);
```

Raw:

```dart
@override
Widget build(BuildContext context) => SizedBox(
  width: 330,
  height: 230,
  child: RawGlassWheel(
    count: _stations.length,
    value: _station,
    onChanged: (row) => setState(() => _station = row),
    cylinder: const GlassPickerCylinder(height: 230, row: 60),
    overAndUnderCenterOpacity: 0.5,
    semanticLabel: 'Station',
    rowLabel: (row) => _stations[row].$2,
    rowsKey: 'stations',
    rowBuilder: _row,
    selectionBuilder: (context, details) => OverflowBox(
      maxWidth: 366,
      maxHeight: 72,
      child: GlassSurface(
        glass: const Glass.clear(),
        states: details.statesListenable,
        child: const SizedBox.expand(),
      ),
    ),
  ),
);
```

`RawGlassWheel` is one wheel without a look: it turns, snaps, reports, plays the haptics and answers
keys and screen readers. `GlassPicker` puts several of them in a `GlassWheelFrame`, which draws the
band behind the selected rows and fades the wheels toward the top and bottom. Take the frame for a
picker with other rows, or the wheel alone for anything that turns.

### The frame

`GlassWheelFrame` centers the band on its own height, so give it the height of the wheels inside.
`fade` is a `GlassWheelFade`, made of `GlassWheelFadeStop` values. Each says how opaque the rows are at
a distance above or below the middle. Rows nearer than the first stop are opaque, and rows past the last
one keep its alpha.

- `bandColor`: `Color`. The band's color; a dynamic color resolves at the frame's context.
- `bandHeight`: `double`. The band's height, the row's and 2 points in a picker.
- `fade`: `GlassWheelFade`. How [`child`](https://api.flutter.dev/flutter/widgets/SingleChildRenderObjectWidget/child.html) fades toward the top and bottom.
- `bandInset`: `double`, by default `0`. How far in the band sits from either side.
- `child`: `Widget?`. The widget below this widget in the tree.

### The wheel

`cylinder` sets how tall the wheel is and how far apart its rows are. `GlassPickerCylinder` works out
the curve from the two:

```dart
RawGlassWheel(
  count: 100,
  value: size,
  onChanged: (row) => setState(() => size = row),
  cylinder: const GlassPickerCylinder(height: 160, row: 40),
  animatesValue: true,
  rowsKey: 'percent',
  rowLabel: (row) => '$row percent',
  rowBuilder: (context, row) => Center(child: Text('$row')),
)
```

- `looping` is on unless you turn it off, the other way around from a picker's column.
- `rowsKey` stands for what the rows show. While it stays equal, a rebuild keeps the rows it has.
  Leave it out only if the rows are cheap or change with every build.
- `animatesValue` turns the wheel to a new `value` in 0.3 seconds instead of jumping.
- `onRowChanged` runs as each row arrives in the middle, but not for a turn from code. Its second
  argument is 1 when a looping wheel has just gone from the last row on to the first, -1 when it has
  come back, and 0 otherwise. Use it for what follows the wheel while it turns, such as a unit beside it.
- `selectionBuilder` draws over the selected row, one row tall. It gets a
  `GlassWheelSelectionDetails` whose `statesListenable` tells when the wheel is dragged, hovered or
  focused. The raw wheel draws no focus ring, so show the focus here.

The dial's lens is wider and taller than the row, which an `OverflowBox` allows, and
`GlassSurface.states` hands it the wheel's states.

## Accessibility

- **Screen reader.** Each wheel is one adjustable control that reads its label and the selected row.
  A swipe up or down steps it by a row.
- **Keys.** Each wheel is one Tab stop. The up arrow goes to the next row and the down arrow to the one
  before, Page Up and Page Down by a quarter of the rows, Home and End to the first and the last. The
  focused wheel draws its ring in the band.
- **Mouse.** Scrolling turns the wheel under the pointer. A drag turns it only where the app's
  `ScrollBehavior.dragDevices` has the mouse, as with any Flutter scroll view.
- **Text size.** Titles keep their size at every text size, as on iOS, because the rows can't grow
  apart. Bold Text makes them bold. Text in rows you build scales unless you give it
  `TextScaler.noScaling`.
- **Right to left.** The first column stands on the right.

## Test it

`apple_liquid_glass_test` turns a wheel with a finger and waits until it rests. A looping wheel goes
the shorter way:

```dart
testWidgets('a finer grind takes longer', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: BrewPage()));
  final grind = find.byType(RawGlassWheel).last;
  await tester.selectGlassWheelRow(grind, 0);
  expect(find.text('30 s'), findsOneWidget);
});
```

It fails when the wheel doesn't stay on the row, which means the page didn't take the new value.

## Reference

### GlassPicker

- `columns`: `List<GlassPickerColumn>`. The wheels, from the leading side.
- `style`: `GlassPickerStyle?`. The look, merged over the theme's.

### GlassPickerColumn

- `titles`: `List<String>`. The rows' titles, or null for a wheel of built rows.
- `value`: `int`. The selected row.
- `onChanged`: `ValueChanged<int>?`. Called with the row the wheel rests on once the user's turn ends on another row, as UIKit calls `pickerView(_:didSelectRow:inComponent:)`; null leaves the wheel still.
- `looping`: `bool`, by default `false`. Whether the rows repeat past the last one.
- `semanticLabel`: `String?`. What screen readers call the wheel.
- `statesController`: `WidgetStatesController?`. Where the wheel publishes its states, or null for its own; see `RawGlassWheel.statesController`.
- `focusNode`: `FocusNode?`. The wheel's focus node, or null for its own.
- `autofocus`: `bool`, by default `false`. Whether the wheel takes focus when it first appears.
- `scrollController`: `FixedExtentScrollController?`. The wheel's scroll position, or null for its own; see `RawGlassWheel.scrollController`.
- `width`: `double?`. The wheel's width, as UIKit's `pickerView(_:widthForComponent:)` gives it; null shares what the other wheels leave, as UIKit's wheels share a picker without it.

### GlassPickerColumn.builder

It takes these in place of `titles`:

- `count`: `int`. How many rows the wheel has.
- `itemBuilder`: `IndexedWidgetBuilder`
- `rowLabel`: `String Function(int row)`
- `value`: `int`. The selected row.
- `onChanged`: `ValueChanged<int>?`. Called with the row the wheel rests on once the user's turn ends on another row, as UIKit calls `pickerView(_:didSelectRow:inComponent:)`; null leaves the wheel still.
- `looping`: `bool`, by default `false`. Whether the rows repeat past the last one.
- `semanticLabel`: `String?`. What screen readers call the wheel.
- `statesController`: `WidgetStatesController?`. Where the wheel publishes its states, or null for its own; see `RawGlassWheel.statesController`.
- `focusNode`: `FocusNode?`. The wheel's focus node, or null for its own.
- `autofocus`: `bool`, by default `false`. Whether the wheel takes focus when it first appears.
- `scrollController`: `FixedExtentScrollController?`. The wheel's scroll position, or null for its own; see `RawGlassWheel.scrollController`.
- `width`: `double?`. The wheel's width, as UIKit's `pickerView(_:widthForComponent:)` gives it; null shares what the other wheels leave, as UIKit's wheels share a picker without it.

### RawGlassWheel

- `count`: `int`. How many rows the wheel has.
- `value`: `int`. The selected row, from 0 to `count` less one.
- `onChanged`: `ValueChanged<int>?`. Called with the row the wheel rests on once the user's turn ends on another row than it began on, or a full lap away; null disables the wheel.
- `rowBuilder`: `IndexedWidgetBuilder`. Builds each row, from 0 to the count less one; it runs when the wheel's rows are built, never on a frame of its turn.
- `cylinder`: `GlassPickerCylinder`, by default `const GlassPickerCylinder(height: 216, row: 32)`. The cylinder the rows turn on, and how far apart they are; a 216 point picker's by default.
- `looping`: `bool`, by default `true`. Whether the rows repeat past the last one, as an hour wheel's do.
- `onRowChanged`: `void Function(int row, int laps)?`. Called with each row the user's turn comes to, and how many times a looping wheel passed from its last row to its first (positive) or back (negative) on its way there, as the row arrives.
- `magnification`: `double`, by default `1`. How much larger the selected row draws than the others.
- `overAndUnderCenterOpacity`: `double`, by default `1`. The opacity of the rows outside the selected one.
- `rowsKey`: `Object?`. What the rows show, or null to build them each time the wheel builds: while it stays equal, along with `count`, `looping` and the cylinder, a new `value` or a rebuild of the wheel builds no row.
- `animatesValue`: `bool`, by default `false`. Whether a new `value` turns the wheel in a short step instead of jumping to it.
- `selectionBuilder`: `GlassWheelSelectionBuilder?`. Builds what the wheel draws over its selected row, or null for nothing.
- `semanticLabel`: `String?`. What accessibility reads for the wheel.
- `rowLabel`: `String Function(int row)?`. What accessibility reads for a row, or null for no value.
- `statesController`: `WidgetStatesController?`. Where the wheel publishes its states, or null for its own.
- `focusNode`: `FocusNode?`. The wheel's focus node, or null for its own.
- `autofocus`: `bool`, by default `false`. Whether the wheel takes focus when it first appears.
- `scrollController`: `FixedExtentScrollController?`. The wheel's scroll position, or null for its own; a wheel never disposes one it is given.

- GlassPicker: An iOS picker: wheels of rows side by side, turned by a finger, behind a capsule that marks the selected row of each.
- GlassPickerColumn: One wheel of a `GlassPicker`: its rows, the selected one and what turning the wheel calls.
- GlassPickerStyle: The look of `GlassPicker`s; a null field leaves it to the theme's style, then the default.
- GlassWheelFade: How the rows of picker wheels fade toward the wheels' top and bottom: stops of a distance from the middle and an alpha, linear between them, over the rows' own opacity.
- GlassWheelFadeStop: A stop of a `GlassWheelFade`: the rows' alpha `distance` points above or below the wheels' middle.
- GlassWheelFrame: The band and the fade of a group of picker wheels: a continuous capsule behind the selected rows, centered on the frame's height and `bandInset` in from either side, and [`child`](https://api.flutter.dev/flutter/widgets/SingleChildRenderObjectWidget/child.html), the wheels, faded by `fade` toward the top and bottom over it.
- GlassWheelSelectionBuilder: Builds what a `RawGlassWheel` draws over its selected row, such as the focus ring and the hover wash, from the wheel's states.
- GlassWheelSelectionDetails: What a `GlassWheelSelectionBuilder` builds the selected row's overlay from.
- RawGlassWheel: One of iOS 27's picker wheels with no look of its own: a column of rows on a cylinder that a finger turns and that comes to rest on a row.
