import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/foundation/direction.dart';
import 'package:apple_liquid_glass/src/raw/control_group.dart';
import 'package:apple_liquid_glass/src/widgets/controls/chevron.dart';
import 'package:apple_liquid_glass/src/widgets/controls/date_picker_style.dart';
import 'package:apple_liquid_glass/src/widgets/controls/picker.dart';
import 'package:apple_liquid_glass/src/widgets/controls/wheel_frame.dart';
import 'package:apple_liquid_glass/src/widgets/controls/wheel_look.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassTextScale;
export 'package:apple_liquid_glass/raw.dart'
    show
        GlassDatePickerArrowDetails,
        GlassDatePickerDayDetails,
        GlassDatePickerTitleDetails;
export 'package:apple_liquid_glass/surfaces.dart' show GlassHighlightLook;

part 'package:apple_liquid_glass/src/widgets/controls/date_picker_calendar.dart';
part 'package:apple_liquid_glass/src/widgets/controls/date_picker_count_down.dart';
part 'package:apple_liquid_glass/src/widgets/controls/date_picker_month_year.dart';
part 'package:apple_liquid_glass/src/widgets/controls/date_picker_time_wheels.dart';
part 'package:apple_liquid_glass/src/widgets/controls/date_picker_wheels.dart';

// The opacity of the wheels' rows outside the band, drawn in the label
// color at the smaller size (21 points against the band's 23.5), before
// they darken toward the cylinder's edges. UIKit's labels report 0.447; 0.4
// matches the screen (the rows next to the band read 0.36 of black on an
// iPhone 16 Pro).
const double _wheelFadedOpacity = 0.4;

// The opacity of a month chevron that leads past the picker's range. Source
// not recorded: the date picker API passport ("Available date range, paging,
// month and year picker") reads such a month button as a gray of the iOS
// 27.2 simulator's pixels, not as a UIKit color.
const double _unavailableChevronOpacity = 0.35;

/// Whether a picker shows 24-hour time at [context]: [given], else the
/// platform's setting.
@internal
bool use24HourFormatAt(BuildContext context, bool? given) =>
    given ?? MediaQuery.maybeAlwaysUse24HourFormatOf(context) ?? false;

/// The iOS 27 calendar date picker: a month calendar in place.
///
/// UIKit: `UIDatePicker` with `.inline` and `.date`. SwiftUI: `DatePicker`
/// with `.graphical`. Flutter: `CalendarDatePicker`.
///
/// Its behaviour, keys and accessibility are [RawGlassDatePicker]'s: the arrows
/// and a swipe on the days turn the month with a slide, a tap on the month
/// title turns the day grid into month and year wheels (the title takes the
/// accent color at once and its chevron turns to point down over 0.25 s, as
/// UIKit does), and a tap on a day picks it. Each day is a
/// [GlassDatePickerDayCell]: the picked day sits on a disc in the label color,
/// or in the accent when it is today, its number in the color that reads on it
/// ([GlassThemeData.primaryContrastingColor]; on the accent the prominent glass
/// button's rule, not measured on the calendar), and today's number takes the
/// accent on a disc of the accent at 12 percent, in light and dark; a day
/// outside [minimumDate] and [maximumDate], or one [selectableDayPredicate]
/// refuses, draws its number in quaternaryLabel with no disc, as UIKit draws a
/// day it cannot select. Texts come from [GlassLocalizations]. Below the
/// accessibility text sizes the calendar follows the text scale up to 1.2,
/// except the day numbers, which keep their size. At the accessibility sizes
/// it draws its accessibility layout ([RawGlassDatePicker]) with its text at
/// the first accessibility size, 28 / 17, the day numbers too: the
/// title 28 points, the weekdays one letter of 23, the days 31 on discs 44
/// across, as UIKit draws its calendar at AX3. It works with any renderer.
///
/// Focused from the keyboard, the title, an arrow or a day draws Flutter's
/// Cupertino focus ring inside it, and a mouse over one washes it as a
/// glass body's hover does (the rule of the glass controls; an
/// approximation, not measured). Each month grid is a layer of its own, so
/// a page turn moves recorded grids instead of painting every day again
/// (IDENTICAL). The calendar resolves its look once per build and its days
/// read it: a build that resolves the same look, with the same days to pick,
/// builds no day again.
///
/// Fidelity. Measured: the 0.25 s of the title's chevron (date picker passport,
/// "Spec - month and year wheels"), today's disc of the accent at 12 percent
/// and the look of a day that cannot be picked (calendar passport,
/// "Decorations, multi-date selection and unselectable days"). Measured on
/// the iOS 27.2 simulator at AX3: the text sizes and the disc there (calendar
/// passport, "Geometry").
///
/// See also:
///
///  * [RawGlassDatePicker], the core it is built on.
///  * [GlassDatePickerStyle], its colors and text.
///  * [GlassTimePicker], the wheels of a time of day.
///  * `GlassCompactDatePicker`, which shows it in an overlay.
class const GlassDatePicker({
  /// The picked day; its time of day is kept when another day is picked, as
  /// far as [minimumDate] and [maximumDate] let it.
  required final DateTime value,

  /// Called with the day the user picks; null disables the picker.
  required final ValueChanged<DateTime>? onChanged,

  /// The earliest moment that can be picked; null for no limit.
  ///
  /// Later than [maximumDate], both are ignored, as UIKit ignores them.
  final DateTime? minimumDate,

  /// The latest moment that can be picked; null for no limit.
  final DateTime? maximumDate,

  /// Whether a day, given at midnight, can be picked; null for every day
  /// between [minimumDate] and [maximumDate].
  ///
  /// [value]'s day must be one it allows. See
  /// [RawGlassDatePicker.selectableDayPredicate].
  final bool Function(DateTime day)? selectableDayPredicate,

  /// Called with the first day, at midnight, of the month the user brings
  /// into view; null for none.
  ///
  /// See [RawGlassDatePicker.onDisplayedMonthChanged].
  final ValueChanged<DateTime>? onDisplayedMonthChanged,

  /// The first column of the calendar, as a [DateTime] weekday; null for
  /// the locale's ([GlassLocalizations.firstDayOfWeek]).
  final int? firstDayOfWeek,

  /// The day to tint as today; null for the current day.
  final DateTime? today,

  /// The colors, over the theme's and the picker's defaults.
  final GlassDatePickerStyle? style,

  /// The picker's focus node, which has focus while any of its parts does;
  /// focusing it focuses the picked day, or the title while the month and
  /// year wheels show. Null makes one.
  final FocusNode? focusNode,

  /// Whether the picked day takes focus when the days first appear.
  final bool autofocus = false,

  /// The picker's states: disabled without [onChanged], focused while the
  /// title, an arrow or a day has focus, hovered while a pointer is over
  /// one, and dragged while a finger drags the month pages. A state the app
  /// writes there, such as selected or error, stays.
  final WidgetStatesController? statesController,

  /// Restores the month the calendar shows under this id, when a page or a
  /// swipe turned it from the picked day's; null restores nothing.
  final String? restorationId,

  /// Whether the days build one frame after the calendar first appears, so
  /// that a presentation's first frame does not pay for the grid.
  final bool defersDays = false,
  super.key,
}) extends StatelessWidget {
  /// Creates a calendar with [value] picked.
  this;

  /// The largest text scale the calendar follows below the accessibility
  /// sizes (source not recorded).
  static const double _standardTextScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final look = GlassDatePickerStyleInternal.resolve(context, style);
    final accessible = GlassTextScale.of(context).isAccessibilitySize;
    final cap = accessible
        ? GlassDatePickerStyleInternal.maxTextScale
        : _standardTextScale;
    final text = GlassTextScale.of(
      context,
      max: cap,
      role: GlassDatePickerStyleInternal.labelRole,
    );
    final heading = GlassTextScale.of(
      context,
      max: cap,
      role: GlassDatePickerStyleInternal.titleRole,
    );
    final weekdays = GlassTextScale.of(
      context,
      max: cap,
      role: GlassDatePickerStyleInternal.weekdayRole,
    );
    final days = accessible
        ? GlassTextScale.of(
            context,
            max: cap,
            role: GlassDatePickerStyleInternal.dayRole,
          )
        : GlassTextScale.fixed(context);
    final title = heading.resolve(look.titleTextStyle!);
    final weekday = weekdays.resolve(look.weekdayTextStyle!);
    final highlights = look.highlightsAt(context);
    final accent = look.accentColor!;
    return text.apply(
      DefaultTextStyle(
        style: look.labelStyle(context, text),
        child: _DayLookScope(
          look: (
            color: look.labelColor!,
            accentColor: accent,
            selectedColor: look.selectedDayTextColor!,
            onAccentColor: GlassTheme.contentColorOf(context)(accent),
            unavailableColor: look.unavailableDayTextColor!,
            todayFillColor: look.todayFillColor!,
            style: days.resolve(look.dayTextStyle!),
            selectedStyle: days.resolve(look.selectedDayTextStyle!),
            scale: days,
            highlights: highlights,
          ),
          child: RawGlassDatePicker(
            value: value,
            onChanged: onChanged,
            minimumDate: minimumDate,
            maximumDate: maximumDate,
            selectableDayPredicate: selectableDayPredicate,
            onDisplayedMonthChanged: onDisplayedMonthChanged,
            firstDayOfWeek:
                firstDayOfWeek ?? GlassLocalizations.of(context).firstDayOfWeek,
            today: today,
            focusNode: focusNode,
            autofocus: autofocus,
            statesController: statesController,
            restorationId: restorationId,
            defersDays: defersDays,
            dayBuilder: look.dayBuilder ?? _DayLookScope.day,
            titleBuilder:
                look.titleBuilder ??
                (context, details) => glassPickerHighlight(
                  highlights,
                  states: details.statesListenable,
                  child: heading.apply(
                    GlassDatePickerTitleLabel(
                      details: details,
                      color: look.labelColor!,
                      accentColor: accent,
                      style: title,
                    ),
                  ),
                ),
            arrowBuilder:
                look.arrowBuilder ??
                (context, details) => glassPickerHighlight(
                  highlights,
                  states: details.statesListenable,
                  shape: const LiquidOval(),
                  child: GlassDatePickerArrowChevron(
                    details: details,
                    color: look.labelColor!,
                  ),
                ),
            weekdayBuilder:
                look.weekdayBuilder ??
                (context, details) => Text(
                  details.label,
                  textAlign: TextAlign.center,
                  textScaler: weekdays.scaler,
                  style: weekday,
                ),
            monthYearBuilder:
                look.monthYearBuilder ??
                (context, details) =>
                    _MonthYearWheels(details: details, look: look),
          ),
        ),
      ),
    );
  }
}

/// The iOS 27 time picker: the hour and minute wheels, with an AM/PM wheel
/// in 12-hour time.
///
/// UIKit: `UIDatePicker` with `.wheels` and `.time`. SwiftUI: `DatePicker`
/// with `.wheel` and `.hourAndMinute`. Flutter: `CupertinoTimerPicker` or
/// `CupertinoDatePicker` in time mode.
///
/// A wheel coming to rest on a new row calls [onChanged] once with
/// [value]'s day at the new time, bounded by [minimumDate] and
/// [maximumDate], as UIKit sends its value change when the wheel settles;
/// each row passed on the way plays a selection haptic. A new [value] turns
/// the wheels to it. In 12-hour time the hour wheel turning past 11
/// and 12 switches AM and PM, as UIKit's does. A time between two multiples
/// of [minuteInterval] is shown, and reported, rounded down to the earlier
/// one. It is 232 by 204 points and works with any renderer.
///
/// ```dart
/// GlassTimePicker(
///   value: time,
///   minuteInterval: 5,
///   onChanged: (picked) => setState(() => time = picked),
/// )
/// ```
///
/// Fidelity. Measured on iOS 27: the 232 by 204 wheels (date picker passport,
/// "Spec - overlay"). Not measured: the order right to left, where the wheel
/// of AM and PM stands on the left and the hours stay left of the minutes.
///
/// See also:
///
///  * [GlassDatePicker], the calendar of a day.
///  * [GlassCountDownPicker], the wheels of a duration.
///  * [GlassDatePickerStyle], its look.
///  * [RawGlassWheel], the wheel it is built on.
class const GlassTimePicker({
  /// The time shown; its day is kept when a wheel turns.
  required final DateTime value,

  /// Called with the new time when a wheel comes to rest on a new row;
  /// null disables the wheels.
  required final ValueChanged<DateTime>? onChanged,

  /// The step of the minute wheel in minutes, a divisor of 60 from 1 to 30
  /// (UIKit `minuteInterval`).
  final int minuteInterval = 1,

  /// Whether times use 24 hours; null follows the platform's
  /// [MediaQueryData.alwaysUse24HourFormat] (the device's 24-Hour Time
  /// setting on iOS), as UIKit follows the locale's.
  final bool? use24HourFormat,

  /// The earliest moment that can be picked; null for no limit.
  ///
  /// The wheels honor its time on its day.
  final DateTime? minimumDate,

  /// The latest moment that can be picked; null for no limit.
  ///
  /// The wheels honor its time on its day.
  final DateTime? maximumDate,

  /// The picker's focus node, which has focus while any of its wheels does;
  /// focusing it focuses the first wheel, the hours'. Null makes one.
  final FocusNode? focusNode,

  /// Whether the first wheel takes focus when the picker is first built.
  final bool autofocus = false,

  /// The picker's states: disabled without [onChanged], focused while any
  /// of its wheels has focus, hovered while a pointer is over one, and
  /// dragged while a finger drags one. A state the app writes there, such
  /// as selected or error, stays.
  final WidgetStatesController? statesController,

  /// The look, over the theme's and the picker's defaults.
  final GlassDatePickerStyle? style,
  super.key,
}) extends StatefulWidget {
  /// Creates wheels showing [value]'s time.
  this
    : assert(
        minuteInterval >= 1 && minuteInterval <= 30 && 60 % minuteInterval == 0,
        'minuteInterval must divide 60 and lie in 1 to 30.',
      );

  @override
  State<GlassTimePicker> createState() => _TimeWheelsState();
}
