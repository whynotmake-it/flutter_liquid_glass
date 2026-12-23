import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/raw/date_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The moments a date picker offers: from [minimum] to [maximum], either
/// open.
///
/// Bounds whose maximum lies before their minimum offer every moment, as
/// `UIDatePicker` ignores a maximum before its minimum.
///
/// See also:
///
///  * [GlassDatePickerDayDetails.enabled], which follows them in a calendar.
///  * `RawGlassDatePicker`, whose `minimumDate` and `maximumDate` they are.
@immutable
final class const GlassDateBounds._(
  /// The earliest moment offered, or null for none before it.
  final DateTime? minimum,

  /// The latest moment offered, or null for none after it.
  final DateTime? maximum,
) {
  /// The bounds from [minimum] to [maximum].
  factory GlassDateBounds(DateTime? minimum, DateTime? maximum) =>
      minimum != null && maximum != null && maximum.isBefore(minimum)
      ? const GlassDateBounds._(null, null)
      : GlassDateBounds._(minimum, maximum);

  /// [value] moved to the nearest moment offered.
  DateTime clamp(DateTime value) {
    if (minimum case final minimum? when value.isBefore(minimum)) {
      return minimum;
    }
    if (maximum case final maximum? when value.isAfter(maximum)) {
      return maximum;
    }
    return value;
  }

  /// Whether any moment of [day] is offered.
  bool offersDay(DateTime day) {
    final date = dateOnly(day);
    return !(minimum != null && date.isBefore(dateOnly(minimum!))) &&
        !(maximum != null && date.isAfter(dateOnly(maximum!)));
  }

  /// [value] moved to the nearest day offered, at its own time of day.
  DateTime clampDay(DateTime value) {
    DateTime at(DateTime day) =>
        DateTime(day.year, day.month, day.day, value.hour, value.minute);
    final date = dateOnly(value);
    if (minimum case final minimum? when date.isBefore(dateOnly(minimum))) {
      return at(minimum);
    }
    if (maximum case final maximum? when date.isAfter(dateOnly(maximum))) {
      return at(maximum);
    }
    return value;
  }

  /// Whether any day of [month]'s month is offered.
  bool offersMonth(DateTime month) => clampMonth(month) == _monthOf(month);

  /// The first day of [month]'s month, at midnight, moved to the nearest
  /// month with a day offered.
  DateTime clampMonth(DateTime month) {
    final shown = _monthOf(month);
    if (minimum case final minimum? when shown.isBefore(_monthOf(minimum))) {
      return _monthOf(minimum);
    }
    if (maximum case final maximum? when shown.isAfter(_monthOf(maximum))) {
      return _monthOf(maximum);
    }
    return shown;
  }

  @override
  bool operator ==(Object other) =>
      other is GlassDateBounds &&
      other.minimum == minimum &&
      other.maximum == maximum;

  @override
  int get hashCode => Object.hash(minimum, maximum);

  @override
  String toString() => 'GlassDateBounds(minimum: $minimum, maximum: $maximum)';
}

/// Midnight of [moment]'s day.
DateTime dateOnly(DateTime moment) =>
    DateTime(moment.year, moment.month, moment.day);

DateTime _monthOf(DateTime moment) => DateTime(moment.year, moment.month);

/// What a [GlassDatePickerDayBuilder] builds one day of the month from.
///
/// See also:
///
///  * `RawGlassDatePicker`, the calendar that describes its days.
///  * `GlassDatePickerDayCell`, the iOS day a builder may keep.
@immutable
final class const GlassDatePickerDayDetails({
  /// The day, at midnight.
  required final DateTime date,

  /// The day's cell: as wide as a seventh of the grid, as tall as its
  /// week's row.
  required final Size size,

  /// Whether the day is the picked one.
  required final bool selected,

  /// Whether the day is today.
  required final bool today,

  /// Whether the day can be picked: the picker is enabled, the day lies
  /// between its minimum and maximum dates, and its selectable-day predicate,
  /// if any, allows it.
  required final bool enabled,

  /// The day's states as they change: pressed, hovered and focused (only
  /// while focus should show), selected and disabled.
  ///
  /// The builder runs when the month's days change, not when their states
  /// do: a look hands it to what follows it, such as a focus ring.
  required final ValueListenable<Set<WidgetState>> statesListenable,
}) {
  /// Describes a day.
  this;
}

/// Builds one day of a [RawGlassDatePicker]; it runs when the picker builds
/// a month or that month's days change, never on a frame of its motion.
typedef GlassDatePickerDayBuilder = Widget Function(
  BuildContext context,
  GlassDatePickerDayDetails day,
);

/// What a [GlassDatePickerWeekdayBuilder] builds the head of a weekday's
/// column from.
///
/// See also:
///
///  * `RawGlassDatePicker`, the calendar that describes its weekdays.
@immutable
final class const GlassDatePickerWeekdayDetails({
  /// The initial the locale heads the column with, such as "SUN", or one
  /// letter, such as "S", at the accessibility text sizes.
  required final String label,

  /// The weekday, as a [DateTime] weekday: 1 for Monday to 7 for Sunday.
  required final int weekday,
}) {
  /// Describes a weekday.
  this;
}

/// Builds the head of a weekday's column of a [RawGlassDatePicker].
typedef GlassDatePickerWeekdayBuilder = Widget Function(
  BuildContext context,
  GlassDatePickerWeekdayDetails weekday,
);

/// What a [GlassDatePickerTitleBuilder] builds the month title from.
///
/// See also:
///
///  * `RawGlassDatePicker`, the calendar that describes its title.
///  * `GlassDatePickerTitleLabel`, the iOS title a builder may keep.
@immutable
final class const GlassDatePickerTitleDetails({
  /// The shown month and its year, such as "October 2026".
  required final String text,

  /// Whether the picker shows, or turns to, its month and year wheels.
  required final bool showsYearPicker,

  /// The angle in radians the title's chevron turns by from pointing
  /// toward the trailing side: a quarter turn, toward pointing down, as
  /// the wheels show, mirrored in right-to-left.
  required final MotionSelection<double> chevronAngle,

  /// The title's states as they change: pressed, hovered, focused and
  /// disabled.
  required final ValueListenable<Set<WidgetState>> statesListenable,
}) {
  /// Describes the title.
  this;
}

/// Builds the month title of a [RawGlassDatePicker], a button that shows
/// and hides the month and year wheels.
typedef GlassDatePickerTitleBuilder = Widget Function(
  BuildContext context,
  GlassDatePickerTitleDetails title,
);

/// What a [GlassDatePickerArrowBuilder] builds a month arrow from.
///
/// See also:
///
///  * `RawGlassDatePicker`, the calendar that describes its arrows.
///  * `GlassDatePickerArrowChevron`, the iOS chevron a builder may keep.
@immutable
final class const GlassDatePickerArrowDetails({
  /// Whether the arrow turns to the next month, or else the previous one.
  required final bool next,

  /// Whether the arrow points to the right: the next month's arrow in a
  /// left-to-right context, the previous month's in a right-to-left one.
  required final bool pointsRight,

  /// Whether the month it turns to may be shown.
  required final bool enabled,

  /// The arrow's states as they change: pressed, hovered, focused and
  /// disabled.
  required final ValueListenable<Set<WidgetState>> statesListenable,
}) {
  /// Describes an arrow.
  this;
}

/// Builds a month arrow of a [RawGlassDatePicker].
typedef GlassDatePickerArrowBuilder = Widget Function(
  BuildContext context,
  GlassDatePickerArrowDetails arrow,
);

/// What a [GlassDatePickerMonthYearBuilder] builds the month and year
/// wheels from.
///
/// See also:
///
///  * `RawGlassDatePicker`, the calendar that shows the wheels.
///  * `GlassMonthYearPicker`, month and year wheels of their own.
@immutable
final class const GlassDatePickerMonthYearDetails({
  /// The shown month, its first day at midnight.
  required final DateTime month,

  /// Called with the month a wheel comes to rest on, its first day at
  /// midnight: the picker shows that month, moved into [bounds]
  /// ([GlassDateBounds.clampMonth]), and moves the picked day there.
  ///
  /// A clamped month comes back as a new [month], which the default wheels turn
  /// to, as UIKit's roll back.
  required final ValueChanged<DateTime> onChanged,

  /// The moments the picker offers; the wheels themselves show every month
  /// of every year, as UIKit's do.
  required final GlassDateBounds bounds,
}) {
  /// Describes the wheels.
  this;
}

/// Builds the month and year wheels a [RawGlassDatePicker] shows in place
/// of its day grid while its title is turned.
typedef GlassDatePickerMonthYearBuilder = Widget Function(
  BuildContext context,
  GlassDatePickerMonthYearDetails details,
);
