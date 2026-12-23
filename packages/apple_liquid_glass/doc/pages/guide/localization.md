---
title: Localization
words: translation, language, rtl, right to left, arabic, hebrew, intl
names: DefaultGlassLocalizations, GlassLocalizations
---

# Localization

The widgets speak English until you give them another language. How to do that in one class, and what else changes with the locale.

*Recording: A calendar changes from English to Dutch: the month is spelled in Dutch, the weekdays too, and the week starts on Monday.*

```dart
class const DutchGlassLocalizations() extends DefaultGlassLocalizations {
  static final _months =
      'januari februari maart april mei juni juli '
              'augustus september oktober november december'
          .split(' ');
  static final _days =
      'maandag dinsdag woensdag donderdag vrijdag zaterdag zondag'.split(' ');

  @override
  int get firstDayOfWeek => DateTime.monday;

  @override
  String monthName(int month) => _months[month - 1];

  @override
  String weekdayAbbreviation(int weekday) =>
      _days[weekday - 1].substring(0, 2).toUpperCase();

  @override
  String dayLabel(DateTime date, {required bool today}) =>
      '${_days[date.weekday - 1]} ${date.day} ${monthName(date.month)}'
      '${today ? ', vandaag' : ''}';

  @override
  String get previousMonthLabel => 'Vorige maand';

  @override
  String get nextMonthLabel => 'Volgende maand';
}
```

## What the widgets say by themselves

Most text on a screen is yours. A few things the widgets have to say on their own: the names of months
in a calendar, "Loading..." in a menu that waits for its rows, and above all what a screen reader
reads where you gave no text, such as "Dismiss sheet".

All of it comes from `GlassLocalizations`, and the package brings one language, English. An app in
another language that sets nothing keeps working, and prints one line in a debug build that says for
which locale the strings are missing.

## Add a language

Extend `DefaultGlassLocalizations` and override what your app shows. What you leave out stays English,
so you can start with the calendar and go on from there. The class above is the start of a Dutch one.

Then write the delegate that loads it:

`website/demos/lib/demos/localization/calendar.dart`

```dart
class const DutchGlassDelegate()
    extends LocalizationsDelegate<GlassLocalizations> {
  @override
  bool isSupported(Locale locale) => locale.languageCode == 'nl';

  @override
  Future<GlassLocalizations> load(Locale locale) =>
      SynchronousFuture(const DutchGlassLocalizations());

  @override
  bool shouldReload(DutchGlassDelegate old) => false;
}
```

And list it in your app, beside the delegates you already have:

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
  home: const HomePage(),
)
```

`DefaultGlassLocalizations.delegate` answers for English alone. Flutter takes the first delegate that
supports the locale, so the order of the two does not matter.

**With gen_l10n or another tool** Keep the translations where the rest of yours are, and let the overrides read them. The constructor of
your class can take the generated `AppLocalizations`, and the delegate's `load` can wait for it.

## Dates, times and numbers

The package does not depend on `intl`, so the formats are methods too. If your app has `intl`, hand
them on:

```dart
class IntlGlassLocalizations extends DefaultGlassLocalizations {
  const IntlGlassLocalizations(this.locale);

  final String locale;

  @override
  String monthName(int month) => DateFormat.MMMM(locale).format(DateTime(2026, month));

  @override
  String monthYear(DateTime month) => DateFormat.yMMMM(locale).format(month);

  @override
  String compactDate(DateTime date) => DateFormat.yMMMd(locale).format(date);

  @override
  String formatDecimal(int number) => NumberFormat.decimalPattern(locale).format(number);
}
```

Three of them change more than words:

- `GlassLocalizations.firstDayOfWeek` turns the calendar's columns. It is Sunday by default. A
  `GlassDatePicker.firstDayOfWeek` wins over it.
- `GlassLocalizations.compactTime` and the time wheels follow the system's 24-hour setting, which
  Flutter reports as `MediaQuery.alwaysUse24HourFormatOf`. The method gets it as `use24HourFormat`.
- `GlassLocalizations.formatDecimal` writes the number in a badge.

## Right to left

The reading direction is Flutter's `Directionality`, and it does not come from this package's strings.
For Arabic or Hebrew list `GlobalWidgetsLocalizations.delegate` of `flutter_localizations` among your
delegates. Without it Flutter lays every locale out from left to right.

The widgets then follow it: bars and rows mirror, a switch turns on toward the left, a slider fills from
the right, a pushed page comes in from the left and the swipe back starts at the right edge. Give your
own paddings and alignments the directional kind, such as `EdgeInsetsDirectional`, and they mirror
along.

## Every string

The defaults are the English ones. A string that only a screen reader says is still worth
translating: for the person who hears it, it is the whole button.

- `alertLabel`: `String`. The name of an alert whose title and message are not plain text, as `CupertinoLocalizations.alertDialogLabel` names one.
- `actionSheetDismissLabel`: `String`. The label of the dimming behind an action sheet, whose tap dismisses it.
- `sheetDismissLabel`: `String`. The label of the dimming behind a sheet, whose tap dismisses it.
- `popoverDismissLabel`: `String`. The label of the dimming behind a popover, whose tap dismisses it.
- `menuDismissLabel`: `String`. The label of what lies around a menu, whose tap dismisses it, as `CupertinoLocalizations.menuDismissLabel`.
- `menuLabel`: `String`. The name of a menu whose source gives it none, as `MaterialLocalizations.popupMenuLabel` names one.
- `sheetDragHandleLabel`: `String`. The label of a sheet's drag handle, which steps the sheet between its detents.
- `sheetLargeDetentValue`: `String`. The value a sheet's drag handle reads at the large detent, the full height.
- `sheetMediumDetentValue`: `String`. The value a sheet's drag handle reads at the medium detent, half the height.
- `backButtonLabel`: `String`. The label of the button that goes back a page.
- `closeButtonLabel`: `String`. The label of a button that closes what it sits in.
- `searchLabel`: `String`. The label of a search field and of the button that opens one.
- `sectionIndexLabel`: `String`. The label of a list's section index, the strip of its section titles.
- `loadingLabel`: `String`. The title of the row a menu shows while a deferred group loads.
- `clearTextLabel`: `String`. The label of the button that clears a text field.
- `moreInfoLabel`: `String`. The label of a row's button that shows more about it.
- `moreLabel`: `String`. The label of a navigation bar's button that holds the items its bar has no room for.
- `expandLabel`: `String`. The label of an outline row's button that shows its children.
- `collapseLabel`: `String`. The label of an outline row's button that hides its children.
- `incrementLabel`: `String`. The label of the half of a stepper that raises its value.
- `decrementLabel`: `String`. The label of the half of a stepper that lowers its value.
- `deleteLabel`: `String`. A list row's delete control in editing, and the action it reveals.
- `insertLabel`: `String`. A list row's insert control in editing.
- `reorderLabel`: `String`. A list row's reorder control in editing.
- `moveUpLabel`: `String`. The action that moves a list row one place up.
- `moveDownLabel`: `String`. The action that moves a list row one place down.
- `firstDayOfWeek`: `int`. The weekday a calendar's week starts on, as a [`DateTime`](https://api.flutter.dev/flutter/dart-core/DateTime-class.html) weekday, as UIKit takes it from the locale's calendar (`firstWeekday`); Flutter's `MaterialLocalizations.firstDayOfWeekIndex`.
- `showSidebarLabel`: `String`. The label of a split view's button that shows its sidebar.
- `hideSidebarLabel`: `String`. The label of a split view's button that hides its sidebar.
- `columnDividerLabel`: `String`. The label of the divider that resizes a split view's columns.
- `previousMonthLabel`: `String`. The label of a calendar's button that shows the previous month.
- `nextMonthLabel`: `String`. The label of a calendar's button that shows the next month.
- `showYearPickerLabel`: `String`. The label of a calendar's month title while it shows the days: a tap shows the month and year wheels.
- `hideYearPickerLabel`: `String`. The label of a calendar's month title while it shows the month and year wheels: a tap shows the days again.
- `monthLabel`: `String`. The label of the wheel of months.
- `yearLabel`: `String`. The label of the wheel of years.
- `hourLabel`: `String`. The label of the wheel of hours.
- `minuteLabel`: `String`. The label of the wheel of minutes.
- `dayPeriodLabel`: `String`. The label of the wheel of the half of the day.
- `countDownMinutesUnit`: `String`. The unit beside a count-down's minutes: "min".
- `anteMeridiemAbbreviation`: `String`. The first half of the day on a wheel of 12 hours.
- `postMeridiemAbbreviation`: `String`. The second half of the day on a wheel of 12 hours.
- `compactDatePickerHint`: `String`. What a compact date picker's label says it does when activated.
- `datePickerDismissLabel`: `String`. The label of what lies around a compact date picker's calendar or wheels, whose tap dismisses them.

To use the strings in a widget of your own, read them with `GlassLocalizations.of`:

```dart
Semantics(
  button: true,
  label: GlassLocalizations.of(context).closeButtonLabel,
  child: const CloseMark(),
)
```

## Reference

- DefaultGlassLocalizations: The English `GlassLocalizations`, used where an app loaded none.
- GlassLocalizations: The words the package's widgets say to assistive technology, such as the label of a sheet's drag handle or of the dimming behind a popover.
