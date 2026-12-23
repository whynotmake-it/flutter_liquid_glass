import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The words the package's widgets say to assistive technology, such as the
/// label of a sheet's drag handle or of the dimming behind a popover.
///
/// UIKit: the system's own localized accessibility strings. Flutter:
/// `CupertinoLocalizations`, `WidgetsLocalizations`.
///
/// Found with [GlassLocalizations.of] through Flutter's [Localizations]. An
/// app that registers no delegate gets the English
/// [DefaultGlassLocalizations], and in debug mode a note in the log, once
/// per locale, when its locale is not English. An app that translates lists
/// its own `LocalizationsDelegate<GlassLocalizations>` in its
/// `localizationsDelegates` beside Flutter's, usually loading a subclass of
/// [DefaultGlassLocalizations] that overrides what it translates.
///
/// Formatting numbers and dates in the user's locale needs a library such as
/// `intl`, which this package does not depend on, so an app's own
/// [GlassLocalizations] formats them in its languages.
///
/// See also:
///
///  * [DefaultGlassLocalizations], the English strings.
///  * [Localizations], through which an app loads a translation.
abstract class const GlassLocalizations() {
  /// Creates the strings; for a subclass.
  this;

  /// The strings of the closest [Localizations] that loaded a
  /// [GlassLocalizations], or the English [DefaultGlassLocalizations] when
  /// none did.
  ///
  /// In debug mode, falling back for a locale that is not English is noted
  /// in the log once per locale: Flutter notes a locale only for the
  /// delegates an app lists, and an app that lists none for these strings
  /// would otherwise not learn that its glass widgets speak English.
  static GlassLocalizations of(BuildContext context) {
    final loaded = Localizations.of<GlassLocalizations>(
      context,
      GlassLocalizations,
    );
    if (loaded != null) return loaded;
    if (kDebugMode) _debugNoteFallback(context);
    return const DefaultGlassLocalizations();
  }

  static final _debugNoted = <Locale>{};

  static void _debugNoteFallback(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    if (locale != null &&
        !DefaultGlassLocalizations.delegate.isSupported(locale) &&
        _debugNoted.add(locale)) {
      debugPrint(
        'GlassLocalizations: no delegate loads strings for $locale, so the '
        'glass widgets speak English there. List a '
        'LocalizationsDelegate<GlassLocalizations> that supports it in '
        'localizationsDelegates.',
      );
    }
  }

  /// The name of an alert whose title and message are not plain text, as
  /// `CupertinoLocalizations.alertDialogLabel` names one.
  String get alertLabel;

  /// The label of the dimming behind an action sheet, whose tap dismisses
  /// it.
  String get actionSheetDismissLabel;

  /// The label of the dimming behind a sheet, whose tap dismisses it.
  String get sheetDismissLabel;

  /// The label of the dimming behind a popover, whose tap dismisses it.
  String get popoverDismissLabel;

  /// The label of what lies around a menu, whose tap dismisses it, as
  /// `CupertinoLocalizations.menuDismissLabel`.
  String get menuDismissLabel;

  /// The name of a menu whose source gives it none, as
  /// `MaterialLocalizations.popupMenuLabel` names one.
  String get menuLabel;

  /// What a screen reader names the custom action of the menu [item] inside
  /// the submenu [submenu]: the submenu's title, then the item's, as a
  /// context menu offers its actions without opening.
  String menuItemInSubmenuLabel(String submenu, String item);

  /// The label of a sheet's drag handle, which steps the sheet between its
  /// detents.
  String get sheetDragHandleLabel;

  /// The value a sheet's drag handle reads at the large detent, the full
  /// height.
  String get sheetLargeDetentValue;

  /// The value a sheet's drag handle reads at the medium detent, half the
  /// height.
  String get sheetMediumDetentValue;

  /// The value a sheet's drag handle reads at a detent of its own height: the
  /// [position]th smallest of [count], counting from 1.
  String sheetDetentValue(int position, int count);

  /// The label of the button that goes back a page.
  String get backButtonLabel;

  /// The label of a button that closes what it sits in.
  String get closeButtonLabel;

  /// The label of a search field and of the button that opens one.
  String get searchLabel;

  /// The label of a list's section index, the strip of its section titles.
  String get sectionIndexLabel;

  /// The title of the row a menu shows while a deferred group loads.
  String get loadingLabel;

  /// The label of the button that clears a text field.
  String get clearTextLabel;

  /// The label of a row's button that shows more about it.
  String get moreInfoLabel;

  /// The label of a navigation bar's button that holds the items its bar
  /// has no room for.
  String get moreLabel;

  /// The label of an outline row's button that shows its children.
  String get expandLabel;

  /// The label of an outline row's button that hides its children.
  String get collapseLabel;

  /// The value of a page control: [page] of [count], counting from 1.
  String pageValue(int page, int count);

  /// The label of the half of a stepper that raises its value.
  String get incrementLabel;

  /// The label of the half of a stepper that lowers its value.
  String get decrementLabel;

  /// The value of a slider at [fraction] of its range, 0 to 1.
  String percentValue(double fraction);

  /// [number] in the locale's digits and grouping, as a badge's count
  /// shows it (UIKit 27.2 draws `Badge.count(1234)` as "1,234" in English,
  /// simulator capture); Flutter's `MaterialLocalizations.formatDecimal`.
  String formatDecimal(int number);

  /// A list row's delete control in editing, and the action it reveals.
  String get deleteLabel;

  /// A list row's insert control in editing.
  String get insertLabel;

  /// A list row's reorder control in editing.
  String get reorderLabel;

  /// The action that moves a list row one place up.
  String get moveUpLabel;

  /// The action that moves a list row one place down.
  String get moveDownLabel;

  /// The weekday a calendar's week starts on, as a [DateTime] weekday, as
  /// UIKit takes it from the locale's calendar (`firstWeekday`); Flutter's
  /// `MaterialLocalizations.firstDayOfWeekIndex`.
  int get firstDayOfWeek;

  /// The name of [month], 1 for January to 12 for December.
  String monthName(int month);

  /// The initial a calendar heads the column of [weekday] with, as a
  /// [DateTime] weekday: 1 for Monday to 7 for Sunday.
  String weekdayAbbreviation(int weekday);

  /// The one letter a calendar heads the column of [weekday] with at the
  /// accessibility text sizes, as a [DateTime] weekday. UIKit:
  /// `Calendar.veryShortWeekdaySymbols`; Flutter:
  /// `MaterialLocalizations.narrowWeekdays`.
  String weekdayNarrow(int weekday);

  /// The title of a calendar showing the month of [month] and its year.
  String monthYear(DateTime month);

  /// What a calendar's day [date] reads: its number first, then the full
  /// date, then that it is [today], as `CalendarDatePicker` reads a day.
  String dayLabel(DateTime date, {required bool today});

  /// The date a compact date picker's label shows, such as "Oct 3, 2026".
  String compactDate(DateTime date);

  /// The numeric date a compact date picker's label falls back to where its
  /// [compactDate] does not fit, such as "10/3/2026".
  ///
  /// It is the region's short numeric date with the whole year, day first in
  /// en_GB, as UIKit's label shows it (iOS 27.2 simulator).
  String compactNumericDate(DateTime date);

  /// The time of day a compact date picker's label shows, in 24 hours or
  /// in 12 with the half of the day.
  String compactTime(DateTime time, {required bool use24HourFormat});

  /// What a compact date picker's label reads: the app's [label] for the
  /// picker, then the [value] it shows.
  String compactDatePickerLabel(String label, String value);

  /// The label of a split view's button that shows its sidebar.
  String get showSidebarLabel;

  /// The label of a split view's button that hides its sidebar.
  String get hideSidebarLabel;

  /// The label of the divider that resizes a split view's columns.
  String get columnDividerLabel;

  /// The label of a calendar's button that shows the previous month.
  String get previousMonthLabel;

  /// The label of a calendar's button that shows the next month.
  String get nextMonthLabel;

  /// The label of a calendar's month title while it shows the days: a tap
  /// shows the month and year wheels.
  String get showYearPickerLabel;

  /// The label of a calendar's month title while it shows the month and
  /// year wheels: a tap shows the days again.
  String get hideYearPickerLabel;

  /// The label of the wheel of months.
  String get monthLabel;

  /// The label of the wheel of years.
  String get yearLabel;

  /// The label of the wheel of hours.
  String get hourLabel;

  /// The label of the wheel of minutes.
  String get minuteLabel;

  /// The label of the wheel of the half of the day.
  String get dayPeriodLabel;

  /// The unit beside a count-down's hours, for [hours] of them: "hour" or
  /// "hours".
  String countDownHoursUnit(int hours);

  /// The unit beside a count-down's minutes: "min".
  String get countDownMinutesUnit;

  /// The first half of the day on a wheel of 12 hours.
  String get anteMeridiemAbbreviation;

  /// The second half of the day on a wheel of 12 hours.
  String get postMeridiemAbbreviation;

  /// What a compact date picker's label says it does when activated.
  String get compactDatePickerHint;

  /// The label of what lies around a compact date picker's calendar or
  /// wheels, whose tap dismisses them.
  String get datePickerDismissLabel;
}

/// The English [GlassLocalizations], used where an app loaded none.
///
/// See also:
///
///  * [GlassLocalizations], whose strings it gives in English.
///  * [DefaultWidgetsLocalizations], Flutter's English strings for widgets.
class const DefaultGlassLocalizations() extends GlassLocalizations {
  /// Creates the English strings.
  this;

  /// A delegate that loads the English strings for an English locale, for
  /// an app that lists its delegates.
  ///
  /// It supports English alone, as Flutter's
  /// `DefaultCupertinoLocalizations.delegate` does, so an app's own delegate
  /// listed after it loads every other language.
  static const LocalizationsDelegate<GlassLocalizations> delegate =
      _DefaultGlassLocalizationsDelegate();

  @override
  String get alertLabel => 'Alert';

  @override
  String get actionSheetDismissLabel => 'Dismiss action sheet';

  @override
  String get sheetDismissLabel => 'Dismiss sheet';

  @override
  String get popoverDismissLabel => 'Dismiss popover';

  @override
  String get menuDismissLabel => 'Dismiss menu';

  @override
  String get menuLabel => 'Menu';

  @override
  String menuItemInSubmenuLabel(String submenu, String item) =>
      '$submenu, $item';

  @override
  String get sheetDragHandleLabel => 'Sheet grabber';

  @override
  String get sheetLargeDetentValue => 'Large';

  @override
  String get sheetMediumDetentValue => 'Medium';

  @override
  String sheetDetentValue(int position, int count) =>
      'Detent $position of $count';

  @override
  String get backButtonLabel => 'Back';

  @override
  String get closeButtonLabel => 'Close';

  @override
  String get searchLabel => 'Search';

  @override
  String get sectionIndexLabel => 'Section index';

  @override
  String get loadingLabel => 'Loading...';

  @override
  String get clearTextLabel => 'Clear text';

  @override
  String get moreInfoLabel => 'More info';

  @override
  String get moreLabel => 'More';

  @override
  String get expandLabel => 'Expand';

  @override
  String get collapseLabel => 'Collapse';

  @override
  String pageValue(int page, int count) => 'page $page of $count';

  @override
  String get incrementLabel => 'Increment';

  @override
  String get decrementLabel => 'Decrement';

  @override
  String percentValue(double fraction) => '${(fraction * 100).round()}%';

  @override
  String get deleteLabel => 'Delete';

  @override
  String get insertLabel => 'Insert';

  @override
  String get reorderLabel => 'Reorder';

  @override
  String get moveUpLabel => 'Move up';

  @override
  String get moveDownLabel => 'Move down';

  @override
  int get firstDayOfWeek => DateTime.sunday;

  @override
  String formatDecimal(int number) {
    final digits = number.abs().toString();
    final grouped = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) grouped.write(',');
      grouped.write(digits[i]);
    }
    return number < 0 ? '-$grouped' : '$grouped';
  }

  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  String monthName(int month) => _months[month - 1];

  @override
  String weekdayAbbreviation(int weekday) =>
      _weekdays[weekday - 1].substring(0, 3).toUpperCase();

  @override
  String weekdayNarrow(int weekday) => _weekdays[weekday - 1].substring(0, 1);

  @override
  String monthYear(DateTime month) => '${monthName(month.month)} ${month.year}';

  @override
  String dayLabel(DateTime date, {required bool today}) =>
      '${date.day}, ${_weekdays[date.weekday - 1]}, '
      '${monthName(date.month)} ${date.day}, ${date.year}'
      '${today ? ', Today' : ''}';

  @override
  String compactDate(DateTime date) =>
      '${monthName(date.month).substring(0, 3)} ${date.day}, ${date.year}';

  @override
  String compactNumericDate(DateTime date) =>
      '${date.month}/${date.day}/${date.year}';

  @override
  String compactTime(DateTime time, {required bool use24HourFormat}) {
    String two(int v) => v.toString().padLeft(2, '0');
    if (use24HourFormat) return '${two(time.hour)}:${two(time.minute)}';
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final period = time.hour < 12
        ? anteMeridiemAbbreviation
        : postMeridiemAbbreviation;
    return '$hour:${two(time.minute)} $period';
  }

  @override
  String compactDatePickerLabel(String label, String value) => '$label, $value';

  @override
  String get previousMonthLabel => 'Previous month';

  @override
  String get nextMonthLabel => 'Next month';

  @override
  String get showYearPickerLabel => 'Show year picker';

  @override
  String get hideYearPickerLabel => 'Hide year picker';

  @override
  String get monthLabel => 'Month';

  @override
  String get yearLabel => 'Year';

  @override
  String get hourLabel => 'Hour';

  @override
  String get minuteLabel => 'Minute';

  @override
  String get dayPeriodLabel => 'AM/PM';

  @override
  String countDownHoursUnit(int hours) => hours == 1 ? 'hour' : 'hours';

  @override
  String get countDownMinutesUnit => 'min';

  @override
  String get anteMeridiemAbbreviation => 'AM';

  @override
  String get postMeridiemAbbreviation => 'PM';

  @override
  String get compactDatePickerHint => 'Shows the picker';

  @override
  String get datePickerDismissLabel => 'Dismiss picker';

  @override
  String get showSidebarLabel => 'Show Sidebar';

  @override
  String get hideSidebarLabel => 'Hide Sidebar';

  @override
  String get columnDividerLabel => 'Column divider';
}

class const _DefaultGlassLocalizationsDelegate()
    extends LocalizationsDelegate<GlassLocalizations> {
  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';

  @override
  Future<GlassLocalizations> load(Locale locale) =>
      SynchronousFuture<GlassLocalizations>(const DefaultGlassLocalizations());

  @override
  bool shouldReload(_DefaultGlassLocalizationsDelegate old) => false;
}
