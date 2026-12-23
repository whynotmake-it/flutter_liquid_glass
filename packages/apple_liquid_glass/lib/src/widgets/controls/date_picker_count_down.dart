part of 'date_picker.dart';

/// A duration in hours and minutes on two wheels, as a timer sets it.
///
/// UIKit: `UIDatePicker` with `datePickerMode = .countDownTimer` and
/// `countDownDuration`. Flutter: `CupertinoTimerPicker` in
/// `CupertinoTimerPickerMode.hm`.
///
/// The hour wheel runs from 0 to 23 and stops at its ends; the minute
/// wheel loops through the multiples of [minuteInterval]. Each number
/// stands right-aligned before its unit, "hour" or "hours" and "min" in 17
/// point semibold, which stay where they are while the wheels turn. A
/// wheel coming to rest on a new row calls [onChanged] once with the
/// duration; a count-down never rests at zero: wheels that stop on 0:00
/// report one [minuteInterval] and the minute wheel turns on to it. A
/// [value] between two multiples of the interval shows floored to the
/// earlier one, and one under an interval shows as one.
///
/// ```dart
/// GlassCountDownPicker(
///   value: timer,
///   onChanged: (picked) => setState(() => timer = picked),
/// )
/// ```
///
/// Fidelity. Measured on the iOS 27.2 simulator: the size, the columns, the
/// units and the rules for zero and for values set from code (date picker
/// passport, "Recheck: count-down layout"; date picker API passport, "Time,
/// dateAndTime and countDownTimer wheels"). The wheels' rows and fade are the
/// calendar's month and year wheels'.
///
/// See also:
///
///  * [GlassTimePicker], the wheels of a time of day.
///  * [GlassDatePickerStyle], its look.
///  * [RawGlassWheel], the wheel it is built on.
class const GlassCountDownPicker({
  /// The duration shown, as [shownFor] gives it.
  required final Duration value,

  /// Called with the duration when a wheel comes to rest on a new row;
  /// null disables the wheels.
  required final ValueChanged<Duration>? onChanged,

  /// The step of the minute wheel in minutes, a divisor of 60 from 1 to
  /// 30 (UIKit `minuteInterval`).
  final int minuteInterval = 1,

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
  /// Creates wheels showing [value].
  this
    : assert(
        minuteInterval >= 1 && minuteInterval <= 30 && 60 % minuteInterval == 0,
        'minuteInterval must divide 60 and lie in 1 to 30.',
      );

  /// The size of the wheels.
  static const Size _size = Size(320, 216);

  /// The duration the wheels show for [value]: floored to [minuteInterval],
  /// at least one interval and at most 23 hours and the last multiple of
  /// the interval, as UIKit reads back `countDownDuration` (3725 seconds
  /// with an interval of 5 read 3600; 100 with 15 read 900).
  static Duration shownFor(Duration value, {int minuteInterval = 1}) {
    final minutes = value.inMinutes - value.inMinutes % minuteInterval;
    return Duration(
      minutes: minutes.clamp(minuteInterval, 24 * 60 - minuteInterval),
    );
  }

  @override
  State<GlassCountDownPicker> createState() => _CountDownState();
}

class _CountDownState() extends State<GlassCountDownPicker> {
  late int _hours;
  late int _minutes;
  // Whether a duration was reported since the widget last changed: the
  // answer, the same duration or none, is what the wheels show next.
  bool _asked = false;

  int get _step => widget.minuteInterval;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(GlassCountDownPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final asked = _asked;
    _asked = false;
    if (asked ||
        widget.value != oldWidget.value ||
        widget.minuteInterval != oldWidget.minuteInterval) {
      _sync();
    }
  }

  void _sync() {
    final shown = GlassCountDownPicker.shownFor(
      widget.value,
      minuteInterval: _step,
    );
    _hours = shown.inHours;
    _minutes = shown.inMinutes % 60;
  }

  void _rested(int _) {
    if (_hours == 0 && _minutes == 0) setState(() => _minutes = _step);
    final shown = GlassCountDownPicker.shownFor(
      widget.value,
      minuteInterval: _step,
    );
    if (_hours == shown.inHours && _minutes == shown.inMinutes % 60) return;
    _asked = true;
    widget.onChanged?.call(Duration(hours: _hours, minutes: _minutes));
  }

  @override
  Widget build(BuildContext context) {
    final look = GlassDatePickerStyleInternal.resolve(context, widget.style);
    final loc = GlassLocalizations.of(context);
    final enabled = widget.onChanged != null;
    const geometry = _MonthYearMetrics.geometry;
    final wheelLook = GlassPickerStyleInternal.resolve(context, look.wheels);
    final fixed = GlassTextScale.fixed(context);
    final unit = fixed.resolve(
      GlassTheme.textStyleOf(
        context,
        GlassTextRole.headline,
      ).merge(TextStyle(color: look.labelColor)),
    );
    Widget column({
      required double start,
      required double end,
      required double digitsEnd,
      required int count,
      required int value,
      required bool looping,
      required String Function(int) text,
      required String label,
      required void Function(int row, int laps) onRowChanged,
      required _WheelPart part,
    }) => PositionedDirectional(
      start: start,
      width: end - start,
      top: 0,
      bottom: 0,
      child: _wheel(
        geometry: geometry,
        look: wheelLook,
        count: count,
        looping: looping,
        animatesValue: true,
        text: text,
        value: value,
        label: label,
        alignment: AlignmentDirectional.centerEnd,
        padding: EdgeInsetsDirectional.only(end: end - digitsEnd),
        onChanged: enabled ? _rested : null,
        onRowChanged: onRowChanged,
        part: part,
        context: context,
      ),
    );
    Widget units(double start, String text) => PositionedDirectional(
      start: start,
      top: _CountDownMetrics.unitTop,
      child: IgnorePointer(
        child: Text(
          text,
          style: unit,
          maxLines: 1,
          textScaler: fixed.scaler,
        ),
      ),
    );
    return _WheelGroup(
      wheels: 2,
      enabled: enabled,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      statesController: widget.statesController,
      builder: (context, parts) => DefaultTextStyle(
        style: look.labelStyle(context, fixed),
        child: SizedBox.fromSize(
          size: GlassCountDownPicker._size,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: GlassWheelFrame(
                  bandColor: wheelLook.bandColor!,
                  bandHeight: _MonthYearMetrics.band,
                  fade: geometry.fade,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      column(
                        start: 0,
                        end: _CountDownMetrics.minutesStart,
                        digitsEnd: _CountDownMetrics.hoursEnd,
                        count: 24,
                        looping: false,
                        value: _hours,
                        text: (int i) => '$i',
                        label: loc.hourLabel,
                        onRowChanged: (row, laps) =>
                            setState(() => _hours = row),
                        part: parts[0],
                      ),
                      column(
                        start: _CountDownMetrics.minutesStart,
                        end: _CountDownMetrics.minutesColumnEnd,
                        digitsEnd: _CountDownMetrics.minutesEnd,
                        count: 60 ~/ _step,
                        looping: true,
                        value: _minutes ~/ _step,
                        text: (int i) => '${i * _step}',
                        label: loc.minuteLabel,
                        onRowChanged: (row, laps) =>
                            setState(() => _minutes = row * _step),
                        part: parts[1],
                      ),
                    ],
                  ),
                ),
              ),
              units(
                _CountDownMetrics.hoursUnit,
                loc.countDownHoursUnit(_hours),
              ),
              units(_CountDownMetrics.minutesUnit, loc.countDownMinutesUnit),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where a count-down's numbers and units stand in its 320 points (measured on
/// the iOS 27.2 simulator's picker): the numbers right-aligned to 103.33 and
/// 188.33 points in, the units at 112.67 and 197.67, their 21.33 point line
/// 98.33 down. Each wheel takes the touches of its column, UIKit's 78 to 158
/// and 163 to 243 (date picker passport): the hour wheel from the start to 158,
/// its unit included, and the minute wheel from 158 to 243. A wheel magnifies
/// its band about its box's middle, where UIKit grows the number from its
/// leading edge: the band's hours stand within a point of UIKit's, its minutes
/// about 5 points before them (NEAR).
abstract final class _CountDownMetrics() {
  static const double hoursEnd = 103.33;
  static const double minutesEnd = 188.33;
  static const double hoursUnit = 112.67;
  static const double minutesUnit = 197.67;
  static const double unitTop = 98.33;
  static const double minutesStart = 158;
  static const double minutesColumnEnd = 243;
}
