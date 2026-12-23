part of 'date_picker.dart';

/// A month and a year on two wheels in place.
///
/// UIKit: `UIDatePicker` with `datePickerMode = .yearAndMonth` and the
/// wheels style. Flutter: `CupertinoDatePicker` in
/// `CupertinoDatePickerMode.monthYear`.
///
/// The wheels are the calendar's own, those a tap on its month title
/// shows: the month wheel loops and the year wheel runs from 1 to 9999. A
/// wheel coming to rest on a new row calls [onChanged] once with the first
/// day of that month, at midnight, moved into [minimumDate] and
/// [maximumDate] by month; a new [value] turns the wheels to it, so an app
/// that sets the value it gets turns a wheel back from a month out of
/// bounds, as UIKit's roll back.
///
/// ```dart
/// GlassMonthYearPicker(
///   value: month,
///   onChanged: (picked) => setState(() => month = picked),
/// )
/// ```
///
/// Fidelity. Measured on iOS 27: the wheels, their rows and their fade in the
/// calendar's overlay, with a month column of 133 points (date picker passport,
/// "Spec - month and year wheels" and "Recheck"). They stand alone in that
/// overlay's 288 by 216, where UIKit's yearAndMonth picker is 320 by 216 like
/// its other wheels, its columns not measured.
///
/// See also:
///
///  * [GlassDatePicker], whose title shows the same wheels.
///  * [RawGlassDatePicker.monthYearBuilder], which places them in a calendar.
///  * [GlassDatePickerStyle], their look.
class const GlassMonthYearPicker({
  /// The month shown; its day and time are not read.
  required final DateTime value,

  /// Called with the first day of the month a wheel comes to rest on;
  /// null disables the wheels.
  required final ValueChanged<DateTime>? onChanged,

  /// The earliest month that can be picked; null for no limit.
  ///
  /// Later than [maximumDate], both are ignored, as UIKit ignores them.
  final DateTime? minimumDate,

  /// The latest month that can be picked; null for no limit.
  final DateTime? maximumDate,

  /// The picker's focus node, which has focus while any of its wheels does;
  /// focusing it focuses the first wheel, the month's. Null makes one.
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
}) extends StatelessWidget {
  /// Creates wheels showing [value]'s month and year.
  this;

  /// The size of the wheels.
  static const Size _size = Size(288, 216);

  @override
  Widget build(BuildContext context) {
    final look = GlassDatePickerStyleInternal.resolve(context, style);
    final onChanged = this.onChanged;
    final bounds = GlassDateBounds(minimumDate, maximumDate);
    final wheels = _MonthYearWheels(
      look: look,
      enabled: onChanged != null,
      focusNode: focusNode,
      autofocus: autofocus,
      statesController: statesController,
      details: GlassDatePickerMonthYearDetails(
        month: DateTime(value.year, value.month),
        bounds: bounds,
        onChanged: (month) => onChanged?.call(bounds.clampMonth(month)),
      ),
    );
    return DefaultTextStyle(
      style: look.labelStyle(context, GlassTextScale.fixed(context)),
      child: SizedBox.fromSize(
        size: _size,
        child: wheels,
      ),
    );
  }
}

/// The calendar's month and year wheels, shown in place of the day grid
/// after a tap on the month title.
///
/// The month wheel loops and the year wheel runs from 1 to 9999 whatever
/// the bounds, as UIKit's do. A wheel coming to rest on a new row reports
/// the year and month, as UIKit sends its value change when the wheel
/// settles; a month outside the bounds comes back clamped, and the wheels
/// turn to it.
class const _MonthYearWheels({
  required final GlassDatePickerMonthYearDetails details,
  required final GlassDatePickerStyle look,
  final bool enabled = true,
  final FocusNode? focusNode,
  final bool autofocus = false,
  final WidgetStatesController? statesController,
}) extends StatefulWidget {
  @override
  State<_MonthYearWheels> createState() => _MonthYearWheelsState();
}

class _MonthYearWheelsState() extends State<_MonthYearWheels> {
  GlassDatePickerMonthYearDetails get _details => widget.details;
  static const _years = 9999;
  late int _month;
  late int _year;
  // Whether a month was reported since the last build: the answer, the same
  // month, a clamped one or none, is what the wheels show next.
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_MonthYearWheels oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_details.month != oldWidget.details.month) _sync();
  }

  void _sync() {
    _month = _details.month.month;
    _year = _details.month.year.clamp(1, _years);
  }

  void _rested(int _) {
    final shown = _details.month;
    if (_year == shown.year && _month == shown.month) return;
    _details.onChanged(DateTime(_year, _month));
    if (mounted) setState(() => _asked = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_asked) {
      _asked = false;
      _sync();
    }
    final look = widget.look;
    final loc = GlassLocalizations.of(context);
    const geometry = _MonthYearMetrics.geometry;
    final wheelLook = GlassPickerStyleInternal.resolve(context, look.wheels);
    return _WheelGroup(
      wheels: 2,
      enabled: widget.enabled,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      statesController: widget.statesController,
      builder: (context, parts) => GlassWheelFrame(
        bandColor: wheelLook.bandColor!,
        bandHeight: _MonthYearMetrics.band,
        fade: geometry.fade,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            PositionedDirectional(
              start: _MonthYearMetrics.monthColumn.left,
              width: _MonthYearMetrics.monthColumn.width,
              top: 0,
              bottom: 0,
              child: _wheel(
                geometry: geometry,
                look: wheelLook,
                count: 12,
                animatesValue: true,
                text: (int i) => loc.monthName(i + 1),
                value: _month - 1,
                label: loc.monthLabel,
                alignment: AlignmentDirectional.centerStart,
                padding: const EdgeInsetsDirectional.only(
                  start: _MonthYearMetrics.monthStart,
                ),
                onChanged: widget.enabled ? _rested : null,
                onRowChanged: (row, laps) => setState(() => _month = row + 1),
                part: parts[0],
                context: context,
              ),
            ),
            PositionedDirectional(
              start: _MonthYearMetrics.yearColumn.left,
              width: _MonthYearMetrics.yearColumn.width,
              top: 0,
              bottom: 0,
              child: _wheel(
                geometry: geometry,
                look: wheelLook,
                count: _years,
                looping: false,
                animatesValue: true,
                text: (int i) => '${i + 1}',
                value: _year - 1,
                label: loc.yearLabel,
                onChanged: widget.enabled ? _rested : null,
                onRowChanged: (row, laps) => setState(() => _year = row + 1),
                part: parts[1],
                context: context,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
