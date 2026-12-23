---
title: Date and time pickers
words: showDatePicker, showTimePicker, CupertinoDatePicker, CupertinoTimerPicker, calendar
names: GlassCompactDatePicker, GlassCountDownPicker, GlassDateBounds, GlassDatePicker, GlassDatePickerArrowBuilder, GlassDatePickerArrowChevron, GlassDatePickerArrowDetails, GlassDatePickerDayBuilder, GlassDatePickerDayCell, GlassDatePickerDayDetails, GlassDatePickerMode, GlassDatePickerMonthYearBuilder, GlassDatePickerMonthYearDetails, GlassDatePickerStyle, GlassDatePickerTitleBuilder, GlassDatePickerTitleDetails, GlassDatePickerTitleLabel, GlassDatePickerWeekdayBuilder, GlassDatePickerWeekdayDetails, GlassMonthYearPicker, GlassTimePicker, RawGlassDatePicker
---

# Date and time pickers

A calendar for a day, wheels for a time, a duration or a month, and a compact label that opens them over the page.

*Recording: A list row with a date label and a time label. A tap on the date opens a calendar in glass, a day is picked, a tap on the time turns the calendar into wheels, a finger turns the minutes, and a tap beside it closes them.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const Departure({super.key}) extends StatefulWidget {
  @override
  State<Departure> createState() => _DepartureState();
}

class _DepartureState() extends State<Departure> {
  var _leaves = DateTime(2026, 7, 10, 9, 30);

  @override
  Widget build(BuildContext context) => GlassListSection(
    children: [
      GlassListRow(
        title: const Text('Departs'),
        accessories: [
          GlassListAccessory.custom(
            GlassCompactDatePicker(
              value: _leaves,
              onChanged: (leaves) => setState(() => _leaves = leaves),
              mode: GlassDatePickerMode.dateAndTime,
              minuteInterval: 5,
              semanticLabel: 'Departs',
            ),
          ),
        ],
      ),
    ],
  );
}
```

## Choose a form

| Widget | Picks | Points |
| --- | --- | --- |
| `GlassCompactDatePicker` | a day, a time or both, in an overlay | the size of its labels |
| `GlassDatePicker` | a day on a month calendar | 320 x 332 |
| `GlassTimePicker` | an hour and a minute | 232 x 204 |
| `GlassCountDownPicker` | a `Duration` of hours and minutes | 320 x 216 |
| `GlassMonthYearPicker` | a month | 288 x 216 |

Use the compact picker in a form, where a date is one field of many. Put the others on the page when
picking the date is what the page is for.

Each one shows the `value` you pass and hands the new one to `onChanged`. Store it there with
`setState`. To refuse a value, leave yours as it is, and the wheels turn back to it. The wheels of
`GlassCountDownPicker` do that only when the picker is built again, so call `setState` there all the
same. Without `onChanged` a picker is disabled.

A picker keeps the part of the value it doesn't pick: a new day keeps the hour and the minute, a new
time keeps the day. What you get is a local `DateTime` without seconds, even where you passed a UTC one.
`GlassMonthYearPicker` keeps nothing and gives the first day of the month at midnight.

## Put a label in a row

`GlassCompactDatePicker` draws a gray capsule with the date in it. `mode` is a `GlassDatePickerMode`:
`date` for a day, `time` for a time, and `dateAndTime` for two labels side by side, as in the demo
above.

The overlay grows out of the label the finger tapped. It hangs below, or above where there is no room
below, and follows the label when the page moves. `onChanged` runs for every day tapped and each time
a wheel comes to rest, and the overlay stays open. A tap outside or Escape closes it. With two
labels, a tap on the other one turns the open overlay into that label's picker.

The overlay goes on the app's outermost navigator, and without a `Navigator` above the picker a tap
throws. Its glass comes from a `GlassScope` [above that navigator](guide/scope#put-it-above-the-navigator);
with none there it draws flat.

Pass a `semanticLabel` that says what the date is for. The text beside the label is not part of it,
and a screen reader would read the bare date.

A label never wraps. Where the date doesn't fit, it takes its short form, such as 7/17/2026, and ends in
an ellipsis if that is too wide as well. A disabled picker draws the date as plain text without the
capsule.

## Show a calendar

*Recording: A month calendar on glass. The arrow turns to May, a swipe turns back to April, the title opens month and year wheels and closes them, then a tap picks another day.*

```dart
Widget build(BuildContext context) => GlassDatePicker(
  value: _day,
  onChanged: (day) => setState(() => _day = day),
);
```

The calendar has the same size for every month, so nothing below it moves. Months turn with the
arrows or a swipe. The title opens wheels for the month and the year, and `onChanged` runs when one
rests: the picked day moves to that month, to its last day if the month is shorter.

`today` is the day drawn in the accent color, the current one unless you give another. Give it in a
test or a golden, where the current day would change the picture.

## Pick a time

*Recording: Hour, minute and AM/PM wheels. The hour turns from 11 to 1 and the last wheel turns from AM to PM with it.*

```dart
Widget build(BuildContext context) => GlassTimePicker(
  value: _rings,
  onChanged: (rings) => setState(() => _rings = rings),
  minuteInterval: 5,
);
```

Turn the hour past 11 and the day period changes with it. Hours and minutes repeat, the day period
doesn't.

- `minuteInterval` spaces the minutes. It has to divide 60 and be at most 30. A value between two
  steps shows as the earlier one.
- `use24HourFormat` follows the device's setting unless you pass it.

The compact picker takes both. Its label rounds down too, unless you set `roundsToMinuteInterval` to
false: then the label shows 12:07 while the wheels stand on 12:00.

## Pick a duration

*Recording: Hours and minutes with their units beside them. The minutes turn from 1 hour 30 to 1 hour 45 and back.*

```dart
Widget build(BuildContext context) => GlassCountDownPicker(
  value: _proofs,
  onChanged: (proofs) => setState(() => _proofs = proofs),
  minuteInterval: 5,
);
```

`GlassCountDownPicker` runs up to 23 hours and the last step of the minutes. Zero is never picked: a
wheel that stops at 0:00 turns on to one `minuteInterval`. A value outside that range shows as the
nearest duration the wheels have, and `GlassCountDownPicker.shownFor` tells you which. Use it to start
a timer with what the reader saw:

```dart
void start(Duration saved) => countDown(
  GlassCountDownPicker.shownFor(saved, minuteInterval: 5),
);
```

The picker sets a duration. It doesn't count.

## Pick a month

*Recording: A month wheel and a year wheel. A finger turns the month from June back to March of the first allowed year, and the wheel returns to June by itself.*

```dart
Widget build(BuildContext context) => GlassMonthYearPicker(
  value: _expires,
  onChanged: (month) => setState(() => _expires = month),
  minimumDate: DateTime(2026, 6),
);
```

The wheels show every month of every year from 1 to 9999. One outside the bounds can be turned to:
`onChanged` gets the nearest month inside them, and the wheels roll back to it.

## Set the bounds

`minimumDate` and `maximumDate` limit every picker with a date or a time. `selectableDayPredicate`
closes single days of a calendar.

*Recording: A calendar with only Mondays, Wednesdays and Saturdays in full color. A tap on a Thursday does nothing, a tap on a Saturday picks it. The next month ends on the 20th.*

```dart
Widget build(BuildContext context) => GlassDatePicker(
  value: _day,
  onChanged: (day) => setState(() => _day = day),
  minimumDate: DateTime(2026, 6, 10),
  maximumDate: DateTime(2026, 7, 20),
  selectableDayPredicate: (day) => _sails.contains(day.weekday),
);
```

- Both bounds are moments with a time. A day is offered if any moment of it is.
- No picker reports a moment outside the bounds. With a minimum of 9:00 on the 10th and a `value` at
  8:00 on the 12th, a tap on the 10th reports 9:00 that day.
- A `value` outside the bounds shows as the nearest one inside. Only the label of the compact picker
  shows it as it is.
- The arrows and swipes stop at the months the bounds reach. If the minimum is later than the
  maximum, both are ignored.
- The day of `value` has to pass the predicate. In debug mode an assertion says so.
- The month wheels move past closed days: they pick the open day nearest to the one you had. In a month
  without an open day the calendar shows that month, but keeps the day you had and calls nothing.

`GlassCompactDatePicker` takes the bounds but no predicate. For one in a form, open a
`GlassDatePicker` from a button with `showGlassPopover`.

`GlassDateBounds` is the range as the pickers read it. It moves a moment, a day or a month into the
range and says whether a day or a month lies in it, so a "Tomorrow" button beside the calendar can keep
to the same rule:

```dart
GlassButton(
  onPressed: () {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    setState(() => day = GlassDateBounds(opens, closes).clamp(tomorrow));
  },
  child: const Text('Tomorrow'),
)
```

## Follow the month

The month on screen is the calendar's own, not part of `value`. It starts at the picked day's month and goes
to a new `value` you set. `onDisplayedMonthChanged` tells when the reader turned it, which is the time
to load what the month shows:

```dart
GlassDatePicker(
  value: day,
  onChanged: (picked) => setState(() => day = picked),
  onDisplayedMonthChanged: loadEvents,
  restorationId: 'trip calendar',
)
```

It gets the first day of the month, once for each turn, and stays silent for a month you caused.
`restorationId` brings the month back after the system ended the app, where the app restores its state.

## Speak the reader's language

Names of months and days, the order of a date and the first day of the week come from
`GlassLocalizations`. The package has English. For another language, subclass
`DefaultGlassLocalizations` and override what differs:

*Recording: A calendar in Dutch, headed maart 2026, with Monday as the first column.*

```dart
class const DutchGlass() extends DefaultGlassLocalizations {
  static const _months = [
    ...['januari', 'februari', 'maart', 'april', 'mei', 'juni'],
    ...['juli', 'augustus', 'september', 'oktober', 'november', 'december'],
  ];
  static const _days = ['MA', 'DI', 'WO', 'DO', 'VR', 'ZA', 'ZO'];

  @override
  int get firstDayOfWeek => DateTime.monday;

  @override
  String monthName(int month) => _months[month - 1];

  @override
  String weekdayAbbreviation(int weekday) => _days[weekday - 1];

  @override
  String weekdayNarrow(int weekday) => _days[weekday - 1][0];

  @override
  String compactDate(DateTime date) =>
      '${date.day} ${monthName(date.month).substring(0, 3)} ${date.year}';
}
```

Hand the class to the app through a delegate. [Localization](guide/localization#add-a-language) shows
how to write one:

```dart
WidgetsApp(
  color: brand,
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(settings: settings, builder: builder),
  supportedLocales: const [Locale('en'), Locale('nl')],
  localizationsDelegates: const [
    DefaultGlassLocalizations.delegate,
    DutchGlassDelegate(),
  ],
  builder: (context, child) => GlassScope(child: child!),
  home: const TripPage(),
)
```

These are the members the date pickers read. If your app has `intl`, let its `DateFormat` answer for
the first three rows.

| Members | Where they show |
| --- | --- |
| `monthName`, `monthYear` | the calendar's title, the month wheel |
| `weekdayAbbreviation`, `weekdayNarrow` | the heads of the columns, the narrow one at accessibility text sizes |
| `compactDate`, `compactNumericDate`, `compactTime` | the labels |
| `firstDayOfWeek` | the first column; the picker's own `firstDayOfWeek` goes over it |
| `anteMeridiemAbbreviation`, `postMeridiemAbbreviation` | the AM/PM wheel, 12-hour labels |
| `countDownHoursUnit`, `countDownMinutesUnit` | the units of a duration |
| `dayLabel`, `compactDatePickerLabel`, `compactDatePickerHint` | what a screen reader says for a day and a label |
| `previousMonthLabel`, `nextMonthLabel`, `showYearPickerLabel`, `hideYearPickerLabel` | the arrows and the title |
| `hourLabel`, `minuteLabel`, `dayPeriodLabel`, `monthLabel`, `yearLabel` | the wheels |
| `datePickerDismissLabel` | what closes the overlay |

Without a delegate for the locale the pickers speak English, and a debug build says so once in the
log.

## Change its look

One `GlassDatePickerStyle` covers all five pickers. Its `wheels` is a `GlassPickerStyle` for every wheel
in them.

*Recording: A calendar with violet numbers and title. The title opens wheels with violet rows and band.*

```dart
Widget build(BuildContext context) => GlassDatePicker(
  value: _day,
  onChanged: (day) => setState(() => _day = day),
  style: GlassDatePickerStyle(
    accentColor: _violet,
    labelColor: _violet,
    selectedDayTextColor: const Color(0xFFFFFFFF),
    weekdayColor: _violet.withValues(alpha: 0.6),
    wheels: GlassPickerStyle(
      bandColor: _violet.withValues(alpha: 0.16),
      textStyle: const TextStyle(color: _violet),
    ),
  ),
);
```

- `accentColor` colors today, the title's chevron, the title while its wheels are open, and an open
  label. It is the theme's accent unless you set it.
- `labelColor` colors the other days, the title, the arrows, the labels and the units of a duration. It
  also fills the disc behind the picked day, which is black in light mode and white in dark, as on iOS,
  unless you set it. When the picked day is today, the disc takes the accent.
- The rows of the wheels take neither. Color them with the `textStyle` of `wheels`.

A style in the theme reaches every date picker below it, and a style on the widget goes over that, field
by field.

- `accentColor`: `Color?`. The accent: the text of an open label, the month title's chevron, today's number and, when today is the chosen day, its disc, with the number on it in the color that reads on it (`GlassThemeData.primaryContrastingColor`); the theme's primary color, then systemBlue, by default.
- `labelColor`: `Color?`. The text of a compact label, the month title, a day, the month chevrons and the disc behind the chosen day when it is not today; label by default. The wheels' rows take `wheels`.
- `labelFillColor`: `Color?`. The fill of a compact label; tertiarySystemFill by default.
- `weekdayColor`: `Color?`. The weekday initials; secondaryLabel by default.
- `todayFillColor`: `Color?`. The fill behind today when it is not selected; the accent at the default's opacity by default.
- `selectedDayTextColor`: `Color?`. The chosen day's number on its `labelColor` disc; by default white, or black on a `labelColor` too light for white, which is the opposite of label, and the theme's `GlassThemeData.primaryContrastingColor` on its accent.
- `unavailableDayTextColor`: `Color?`. The number of a day the picker does not offer, drawn with no disc, so that neither today's nor the chosen day's shows on it; quaternaryLabel by default, as UIKit draws a day its delegate cannot select.
- `focusColor`: `Color?`. The keyboard focus ring of a part; by default the ring Flutter's Cupertino controls derive from the accent.
- `hoverColor`: `Color?`. What a part adds under the pointer; by default the wash of a glass body.
- `titleTextStyle`: `TextStyle?`. The month title, over the default 17 points, semibold.
- `weekdayTextStyle`: `TextStyle?`. The weekday initials, over the default 13 points, semibold, in `weekdayColor`.
- `dayTextStyle`: `TextStyle?`. A day's number, over the default 20 points.
- `selectedDayTextStyle`: `TextStyle?`. The chosen day's number, over the default 20 points, semibold.
- `labelTextStyle`: `TextStyle?`. A compact label, over the default 17 points.
- `wheels`: `GlassPickerStyle?`. The wheels: the time, count-down and month and year pickers' and the calendar's month and year wheels, over the theme's `GlassPickerStyle` and a picker's defaults, as one `UIPickerView` styles every wheel.
- `dayBuilder`: `GlassDatePickerDayBuilder?`. Builds each day of the calendar's month, as wide as its cell (`GlassDatePickerDayDetails.size`), in place of the default `GlassDatePickerDayCell` in this style's colors and text styles, which it may keep; null leaves it to the theme's builder, then the default.
- `titleBuilder`: `GlassDatePickerTitleBuilder?`. Builds the calendar's month title in place of the default `GlassDatePickerTitleLabel`, which it may keep; null leaves it to the theme's builder, then the default.
- `arrowBuilder`: `GlassDatePickerArrowBuilder?`. Builds each of the calendar's two month arrows in place of the default `GlassDatePickerArrowChevron`, which it may keep; null leaves it to the theme's builder, then the default.
- `weekdayBuilder`: `GlassDatePickerWeekdayBuilder?`. Builds the head of each of the calendar's weekday columns in place of the default initial in `weekdayTextStyle`; null leaves it to the theme's builder, then the default.
- `monthYearBuilder`: `GlassDatePickerMonthYearBuilder?`. Builds what the calendar's title opens in place of the default month and year wheels in `wheels`, the ones a `GlassMonthYearPicker` shows; null leaves it to the theme's builder, then the default.

## Build the days

`GlassDatePickerStyle.dayBuilder` draws a day in place of the stock number. Keep the stock number,
`GlassDatePickerDayCell`, and add to it:

*Recording: A training calendar with a green or orange dot under the days that had a run. Taps pick days, and the dots stay.*

```dart
static Widget _cell(BuildContext context, GlassDatePickerDayDetails day) {
  final colors = GlassTheme.colorsOf(context);
  final run = _runs[day.date];
  return Stack(
    alignment: Alignment.center,
    children: [
      GlassDatePickerDayCell(
        details: day,
        color: colors.label,
        accentColor: _easy,
        selectedColor: GlassTheme.contentColorOf(context)(colors.label),
        onAccentColor: const Color(0xFFFFFFFF),
        unavailableColor: colors.quaternaryLabel,
        todayFillColor: _easy.withValues(alpha: 0.12),
        style: _digits,
        selectedStyle: _digits.copyWith(fontWeight: FontWeight.w600),
        scale: GlassTextScale.fixed(context),
      ),
      if (run != null)
        Positioned(
          bottom: 5,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: run, shape: BoxShape.circle),
          ),
        ),
    ],
  );
}

@override
Widget build(BuildContext context) => GlassDatePicker(
  value: _day,
  onChanged: (day) => setState(() => _day = day),
  style: const GlassDatePickerStyle(dayBuilder: _cell),
);
```

The builder gets a `GlassDatePickerDayDetails`:

- `date`: `DateTime`. The day, at midnight.
- `size`: `Size`. The day's cell: as wide as a seventh of the grid, as tall as its week's row.
- `selected`: `bool`. Whether the day is the picked one.
- `today`: `bool`. Whether the day is today.
- `enabled`: `bool`. Whether the day can be picked: the picker is enabled, the day lies between its minimum and maximum dates, and its selectable-day predicate, if any, allows it.
- `statesListenable`: `ValueListenable<Set<WidgetState>>`. The day's states as they change: pressed, hovered and focused (only while focus should show), selected and disabled.

Give what you build the `size` of the details. The calendar stands the days of a week side by side and
adds no width of its own, so narrower ones leave their columns. The stock cell takes that size itself.

The builder runs when the month's days change, never while a month slides or a finger presses. What
follows a press or the focus listens to `statesListenable`, as the stock cell does to draw its focus
ring. Taps, keys and the words for a screen reader are the calendar's and need nothing from you. A screen
reader hears only the date, so if a mark means something, say it elsewhere on the page.

A closure made in `build` is a new builder each time, so its days are always up to date. A static
function, as here, builds them again only when the calendar's own days change.

**Look days up by year, month and day** `details.date` is local midnight. A key made from a UTC time, or one that still has its hours, is
  never equal to it.

## Make it yours

As iOS draws it:

```dart
Widget build(BuildContext context) => GlassDatePicker(
  value: _day,
  onChanged: (day) => setState(() => _day = day),
);
```

Style:

```dart
Widget build(BuildContext context) => GlassDatePicker(
  value: _day,
  onChanged: (day) => setState(() => _day = day),
  style: GlassDatePickerStyle(
    accentColor: _violet,
    labelColor: _violet,
    selectedDayTextColor: const Color(0xFFFFFFFF),
    weekdayColor: _violet.withValues(alpha: 0.6),
    wheels: GlassPickerStyle(
      bandColor: _violet.withValues(alpha: 0.16),
      textStyle: const TextStyle(color: _violet),
    ),
  ),
);
```

Your parts:

```dart
static Widget _cell(BuildContext context, GlassDatePickerDayDetails day) {
  final colors = GlassTheme.colorsOf(context);
  final run = _runs[day.date];
  return Stack(
    alignment: Alignment.center,
    children: [
      GlassDatePickerDayCell(
        details: day,
        color: colors.label,
        accentColor: _easy,
        selectedColor: GlassTheme.contentColorOf(context)(colors.label),
        onAccentColor: const Color(0xFFFFFFFF),
        unavailableColor: colors.quaternaryLabel,
        todayFillColor: _easy.withValues(alpha: 0.12),
        style: _digits,
        selectedStyle: _digits.copyWith(fontWeight: FontWeight.w600),
        scale: GlassTextScale.fixed(context),
      ),
      if (run != null)
        Positioned(
          bottom: 5,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: run, shape: BoxShape.circle),
          ),
        ),
    ],
  );
}

@override
Widget build(BuildContext context) => GlassDatePicker(
  value: _day,
  onChanged: (day) => setState(() => _day = day),
  style: const GlassDatePickerStyle(dayBuilder: _cell),
);
```

Raw:

```dart
@override
Widget build(BuildContext context) => RawGlassDatePicker(
  value: _day,
  onChanged: (day) => setState(() => _day = day),
  dayBuilder: _fare,
  titleBuilder: (context, title) => GlassDatePickerTitleLabel(
    details: title,
    color: _white,
    accentColor: _cheap,
    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
  ),
  arrowBuilder: (context, arrow) => Icon(
    arrow.pointsRight
        ? CupertinoIcons.arrow_right_circle_fill
        : CupertinoIcons.arrow_left_circle_fill,
    color: _white.withValues(alpha: arrow.enabled ? 1 : 0.4),
    size: 28,
  ),
  weekdayBuilder: (context, weekday) => Text(
    weekday.label[0],
    textAlign: TextAlign.center,
    style: const TextStyle(color: _white, fontSize: 13),
  ),
  monthYearBuilder: (context, months) => GlassMonthYearPicker(
    value: months.month,
    onChanged: months.onChanged,
    style: const GlassDatePickerStyle(
      wheels: GlassPickerStyle(textStyle: TextStyle(color: _white)),
    ),
  ),
);
```

The other parts have a builder in the style too, and a stock widget each to keep or replace:

| Builder and what it draws | It gets | Stock part |
| --- | --- | --- |
| `titleBuilder`, the month and year | `GlassDatePickerTitleDetails` | `GlassDatePickerTitleLabel` |
| `arrowBuilder`, one of the two arrows | `GlassDatePickerArrowDetails` | `GlassDatePickerArrowChevron` |
| `weekdayBuilder`, the head of a column | `GlassDatePickerWeekdayDetails` | a `Text` of its `label` |
| `monthYearBuilder`, what the title opens | `GlassDatePickerMonthYearDetails` | the month and year wheels |

An arrow's `pointsRight` is already mirrored for right to left, so draw what it says. The title's
`chevronAngle` moves every frame while the wheels open: hand it to something that listens, such as a
`ValueListenableBuilder` around a `Transform`. `monthYearBuilder` may show any month, since the calendar
moves the answer into the bounds by itself.

`RawGlassDatePicker` is the calendar without a look. It pages, picks, keeps the bounds and speaks to
keys and screen readers, and takes all five builders, none of them optional. It reads no style and no theme, and its
`firstDayOfWeek` is Sunday unless you set it.

The wheel pickers have one core below their style, `RawGlassWheel`, on the
[picker's page](widgets/picker#the-wheel).

## Accessibility

- **Screen reader.** A day reads its number and its full date, and "Today", selected or dimmed where
  it applies. A compact label is a button that reads its `semanticLabel` and the date and says
  whether it is open. Its overlay is a dialog that takes the focus and gives it back.
- **Keys.** The title, each arrow and the days are Tab stops, the days one stop together. Arrow keys
  move by a day or a week, past the days that can't be picked and into the next month. Space or Enter
  picks. Wheels take the keys of a [picker](widgets/picker#accessibility).
- **Focus and states.** A picker has one `focusNode` and one `statesController` for all its parts.
  Focusing the node lands on the picked day, the first wheel or the first label. The controller has
  `focused` while any part has the focus, `hovered` while the pointer is over one, `disabled` without
  `onChanged`, `dragged` while a finger drags a month or a wheel, and `pressed` while one is on a label.
- **Text size.** The compact labels grow with the text, up to 40 points, and stand one above the
  other at the accessibility sizes. The calendar keeps its size: at the accessibility sizes the days
  grow to 31 points and the columns are headed by one letter. Wheels keep theirs, as on iOS.
- **Right to left.** Days, arrows and swipes are mirrored. The AM/PM wheel changes sides, and hours stay
  left of minutes.
- **Reduce Motion.** The overlay fades in place in 0.3 seconds instead of growing out of its label.

## Test it

`selectGlassDate` turns the months with the arrows and taps the day, as a reader would. Wheels take
`selectGlassWheelRow`:

```dart
testWidgets('a later start moves the end', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: TripPage()));
  await tester.selectGlassDate(find.byType(GlassDatePicker), DateTime(2026, 8, 3));
  expect(find.text('Ends August 10'), findsOneWidget);
});
```

It finds the arrows and days by what a screen reader hears in the picker's language, so it works with
days you build yourself. For a compact picker, tap the label first: the overlay holds a
`GlassDatePicker`.

## Reference

### GlassCompactDatePicker

- `value`: `DateTime`. The picked moment.
- `onChanged`: `ValueChanged<DateTime>?`. Called with the new moment when the user picks one; null disables the picker.
- `mode`: `GlassDatePickerMode`, by default `GlassDatePickerMode.date`. What the picker picks.
- `style`: `GlassDatePickerStyle?`. The colors, over the theme's and the picker's defaults.
- `minuteInterval`: `int`, by default `1`. The step of the minute wheel in minutes, a divisor of 60 from 1 to 30 (UIKit `minuteInterval`).
- `roundsToMinuteInterval`: `bool`, by default `true`. Whether a time between two multiples of `minuteInterval` shows floored in the label (UIKit `roundsToMinuteInterval`, true by default).
- `minimumDate`: `DateTime?`. The earliest moment that can be picked; null for no limit.
- `maximumDate`: `DateTime?`. The latest moment that can be picked; null for no limit.
- `use24HourFormat`: `bool?`. Whether times use 24 hours; null follows the platform's [`MediaQueryData.alwaysUse24HourFormat`](https://api.flutter.dev/flutter/widgets/MediaQueryData/alwaysUse24HourFormat.html) (the device's 24-Hour Time setting on iOS), as UIKit follows the locale's.
- `firstDayOfWeek`: `int?`. The first column of the calendar, as a [`DateTime`](https://api.flutter.dev/flutter/dart-core/DateTime-class.html) weekday; null for the locale's (`GlassLocalizations.firstDayOfWeek`).
- `today`: `DateTime?`. The day to tint as today; null for the current day.
- `semanticLabel`: `String?`. The label screen readers announce before the value.
- `focusNode`: `FocusNode?`. The picker's focus node, which has focus while either label does; focusing it focuses the first label, the date's in date-and-time mode. Null makes one.
- `autofocus`: `bool`, by default `false`. Whether the first label takes focus when the picker is first built.
- `statesController`: `WidgetStatesController?`. The picker's states: disabled without `onChanged`, pressed while a finger holds a label, focused while a label has focus, and hovered while a pointer is over one. A state the app writes there, such as selected or error, stays.

### GlassDatePicker

- `value`: `DateTime`. The picked day; its time of day is kept when another day is picked, as far as `minimumDate` and `maximumDate` let it.
- `onChanged`: `ValueChanged<DateTime>?`. Called with the day the user picks; null disables the picker.
- `minimumDate`: `DateTime?`. The earliest moment that can be picked; null for no limit.
- `maximumDate`: `DateTime?`. The latest moment that can be picked; null for no limit.
- `selectableDayPredicate`: `bool Function(DateTime day)?`. Whether a day, given at midnight, can be picked; null for every day between `minimumDate` and `maximumDate`.
- `onDisplayedMonthChanged`: `ValueChanged<DateTime>?`. Called with the first day, at midnight, of the month the user brings into view; null for none.
- `firstDayOfWeek`: `int?`. The first column of the calendar, as a [`DateTime`](https://api.flutter.dev/flutter/dart-core/DateTime-class.html) weekday; null for the locale's (`GlassLocalizations.firstDayOfWeek`).
- `today`: `DateTime?`. The day to tint as today; null for the current day.
- `style`: `GlassDatePickerStyle?`. The colors, over the theme's and the picker's defaults.
- `focusNode`: `FocusNode?`. The picker's focus node, which has focus while any of its parts does; focusing it focuses the picked day, or the title while the month and year wheels show. Null makes one.
- `autofocus`: `bool`, by default `false`. Whether the picked day takes focus when the days first appear.
- `statesController`: `WidgetStatesController?`. The picker's states: disabled without `onChanged`, focused while the title, an arrow or a day has focus, hovered while a pointer is over one, and dragged while a finger drags the month pages. A state the app writes there, such as selected or error, stays.
- `restorationId`: `String?`. Restores the month the calendar shows under this id, when a page or a swipe turned it from the picked day's; null restores nothing.
- `defersDays`: `bool`, by default `false`. Whether the days build one frame after the calendar first appears, so that a presentation's first frame does not pay for the grid.

### GlassTimePicker

- `value`: `DateTime`. The time shown; its day is kept when a wheel turns.
- `onChanged`: `ValueChanged<DateTime>?`. Called with the new time when a wheel comes to rest on a new row; null disables the wheels.
- `minuteInterval`: `int`, by default `1`. The step of the minute wheel in minutes, a divisor of 60 from 1 to 30 (UIKit `minuteInterval`).
- `use24HourFormat`: `bool?`. Whether times use 24 hours; null follows the platform's [`MediaQueryData.alwaysUse24HourFormat`](https://api.flutter.dev/flutter/widgets/MediaQueryData/alwaysUse24HourFormat.html) (the device's 24-Hour Time setting on iOS), as UIKit follows the locale's.
- `minimumDate`: `DateTime?`. The earliest moment that can be picked; null for no limit.
- `maximumDate`: `DateTime?`. The latest moment that can be picked; null for no limit.
- `focusNode`: `FocusNode?`. The picker's focus node, which has focus while any of its wheels does; focusing it focuses the first wheel, the hours'. Null makes one.
- `autofocus`: `bool`, by default `false`. Whether the first wheel takes focus when the picker is first built.
- `statesController`: `WidgetStatesController?`. The picker's states: disabled without `onChanged`, focused while any of its wheels has focus, hovered while a pointer is over one, and dragged while a finger drags one. A state the app writes there, such as selected or error, stays.
- `style`: `GlassDatePickerStyle?`. The look, over the theme's and the picker's defaults.

### GlassCountDownPicker

- `value`: `Duration`. The duration shown, as `shownFor` gives it.
- `onChanged`: `ValueChanged<Duration>?`. Called with the duration when a wheel comes to rest on a new row; null disables the wheels.
- `minuteInterval`: `int`, by default `1`. The step of the minute wheel in minutes, a divisor of 60 from 1 to 30 (UIKit `minuteInterval`).
- `focusNode`: `FocusNode?`. The picker's focus node, which has focus while any of its wheels does; focusing it focuses the first wheel, the hours'. Null makes one.
- `autofocus`: `bool`, by default `false`. Whether the first wheel takes focus when the picker is first built.
- `statesController`: `WidgetStatesController?`. The picker's states: disabled without `onChanged`, focused while any of its wheels has focus, hovered while a pointer is over one, and dragged while a finger drags one. A state the app writes there, such as selected or error, stays.
- `style`: `GlassDatePickerStyle?`. The look, over the theme's and the picker's defaults.

### GlassMonthYearPicker

- `value`: `DateTime`. The month shown; its day and time are not read.
- `onChanged`: `ValueChanged<DateTime>?`. Called with the first day of the month a wheel comes to rest on; null disables the wheels.
- `minimumDate`: `DateTime?`. The earliest month that can be picked; null for no limit.
- `maximumDate`: `DateTime?`. The latest month that can be picked; null for no limit.
- `focusNode`: `FocusNode?`. The picker's focus node, which has focus while any of its wheels does; focusing it focuses the first wheel, the month's. Null makes one.
- `autofocus`: `bool`, by default `false`. Whether the first wheel takes focus when the picker is first built.
- `statesController`: `WidgetStatesController?`. The picker's states: disabled without `onChanged`, focused while any of its wheels has focus, hovered while a pointer is over one, and dragged while a finger drags one. A state the app writes there, such as selected or error, stays.
- `style`: `GlassDatePickerStyle?`. The look, over the theme's and the picker's defaults.

### GlassDatePickerDayCell

- `details`: `GlassDatePickerDayDetails`. The day, as the raw date picker describes it.
- `color`: `Color`. The number of a day that is neither picked nor today, and the disc behind the picked day when it is not today, resolved.
- `accentColor`: `Color`. Today's number, and the disc behind the picked day when it is today, resolved.
- `selectedColor`: `Color`. The picked day's number on a disc of `color`, resolved.
- `onAccentColor`: `Color`. The picked day's number on a disc of `accentColor`, resolved.
- `unavailableColor`: `Color`. The number of a day that cannot be picked, resolved.
- `todayFillColor`: `Color`. The disc behind today when it is not picked, resolved.
- `style`: `TextStyle`. The number's text style, resolved at `scale`.
- `selectedStyle`: `TextStyle`. The picked day's number's text style, resolved at `scale`.
- `scale`: `GlassTextScale?`. The scale the number is drawn at, such as `GlassTextScale.fixed` for UIKit's day numbers below the accessibility sizes, where they keep their size; null for the ambient one.
- `highlights`: `GlassHighlightLook?`. The focus ring's and the hover's colors, or null for those the ambient theme derives from `accentColor`.

- GlassCompactDatePicker: The iOS 27 compact date picker: a label that opens its picker in an overlay.
- GlassCountDownPicker: A duration in hours and minutes on two wheels, as a timer sets it.
- GlassDateBounds: The moments a date picker offers: from `minimum` to `maximum`, either open.
- GlassDatePicker: The iOS 27 calendar date picker: a month calendar in place.
- GlassDatePickerArrowBuilder: Builds a month arrow of a `RawGlassDatePicker`.
- GlassDatePickerArrowChevron: The chevron of a month arrow of a glass date picker, a part of its look a raw date picker's `RawGlassDatePicker.arrowBuilder` may keep: 10 by 17.33 points with a 2.6 point stroke, pointing the arrow's way and shifted as iOS 27 draws it, faint where the month it turns to may not be shown.
- GlassDatePickerArrowDetails: What a `GlassDatePickerArrowBuilder` builds a month arrow from.
- GlassDatePickerDayBuilder: Builds one day of a `RawGlassDatePicker`; it runs when the picker builds a month or that month's days change, never on a frame of its motion.
- GlassDatePickerDayCell: One day of a glass date picker's month, a part of its look a raw date picker's `RawGlassDatePicker.dayBuilder` may keep: the day's number centered on a disc as wide as the cell's shorter side, or 44 points across at the accessibility text sizes, past the cell's edges, both colored by the day's state.
- GlassDatePickerDayDetails: What a `GlassDatePickerDayBuilder` builds one day of the month from.
- GlassDatePickerMode: What a `GlassCompactDatePicker` picks.
- GlassDatePickerMonthYearBuilder: Builds the month and year wheels a `RawGlassDatePicker` shows in place of its day grid while its title is turned.
- GlassDatePickerMonthYearDetails: What a `GlassDatePickerMonthYearBuilder` builds the month and year wheels from.
- GlassDatePickerStyle: The look of a `GlassDatePicker`, a `GlassTimePicker` and of the compact picker's labels and wheels; a null field leaves it to the theme's style, then the default, which follows the brightness and Increase Contrast.
- GlassDatePickerTitleBuilder: Builds the month title of a `RawGlassDatePicker`, a button that shows and hides the month and year wheels.
- GlassDatePickerTitleDetails: What a `GlassDatePickerTitleBuilder` builds the month title from.
- GlassDatePickerTitleLabel: The month title of a glass date picker, a part of its look a raw date picker's `RawGlassDatePicker.titleBuilder` may keep: the month and year in `style` and `color`, in `accentColor` while the wheels show, and a chevron in `accentColor` 7.67 points after it that turns toward pointing down as the wheels come (6.33 by 11.67 points, a 2.1 point stroke).
- GlassDatePickerWeekdayBuilder: Builds the head of a weekday's column of a `RawGlassDatePicker`.
- GlassDatePickerWeekdayDetails: What a `GlassDatePickerWeekdayBuilder` builds the head of a weekday's column from.
- GlassMonthYearPicker: A month and a year on two wheels in place.
- GlassTimePicker: The iOS 27 time picker: the hour and minute wheels, with an AM/PM wheel in 12-hour time.
- RawGlassDatePicker: A month calendar with the measured motion and layout of iOS 27's inline `UIDatePicker` and no look of its own: its builders decide how each part looks.
