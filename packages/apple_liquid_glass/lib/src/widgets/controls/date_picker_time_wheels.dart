part of 'date_picker.dart';

class _TimeWheelsState() extends State<GlassTimePicker> {
  late int _hour = _bounded(widget.value).hour;
  late int _minute = _rounded(_bounded(widget.value).minute);
  // Whether a time was reported since the last build: the answer, the same
  // time, a bounded one or none, is what the wheels show next.
  bool _asked = false;
  bool? _twentyFourShown;
  bool _meridiemSteps = false;

  bool get _twentyFour => use24HourFormatAt(context, widget.use24HourFormat);
  int get _hourCount => _twentyFour ? 24 : 12;
  int get _step => widget.minuteInterval;
  int get _minuteCount => 60 ~/ _step;
  bool get _enabled => widget.onChanged != null;
  bool get _pm => _hour >= 12;

  int _rounded(int minute) => minute - minute % _step;

  @override
  void didUpdateWidget(GlassTimePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_formatChanged() ||
        widget.value != oldWidget.value ||
        widget.minuteInterval != oldWidget.minuteInterval ||
        widget.minimumDate != oldWidget.minimumDate ||
        widget.maximumDate != oldWidget.maximumDate) {
      _sync(_bounded(widget.value));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_formatChanged()) _sync(_bounded(widget.value));
  }

  bool _formatChanged() {
    final was = _twentyFourShown;
    _twentyFourShown = _twentyFour;
    return was != null && was != _twentyFourShown;
  }

  DateTime _bounded(DateTime value) =>
      GlassDateBounds(widget.minimumDate, widget.maximumDate).clamp(value);

  void _sync(DateTime value) {
    // An hour the app sets jumps the day period; only the hour wheel's own
    // wrap turns it in a step.
    if (value.hour != _hour) _meridiemSteps = false;
    _hour = value.hour;
    _minute = _rounded(value.minute);
  }

  void _rested(int _) {
    final shown = _bounded(widget.value);
    if (_hour == shown.hour && _minute == _rounded(shown.minute)) return;
    final v = widget.value;
    widget.onChanged?.call(
      _bounded(DateTime(v.year, v.month, v.day, _hour, _minute)),
    );
    if (mounted) setState(() => _asked = true);
  }

  String _hourText(int h) {
    if (_twentyFour) return _two(h);
    return '${h == 0 ? 12 : h}';
  }

  void _hourArrived(int row, int laps) {
    final pm = laps.isOdd != _pm;
    setState(() {
      _meridiemSteps = pm != _pm;
      _hour = _twentyFour ? row : row + (pm ? 12 : 0);
    });
  }

  void _minuteArrived(int row, int laps) =>
      setState(() => _minute = row * _step);

  void _meridiemArrived(int row, int laps) {
    final pm = row == 1;
    if (pm == _pm) return;
    setState(() => _hour = _hour % 12 + (pm ? 12 : 0));
  }

  Widget _column(_WheelColumn column, Widget wheel, {double shift = 0}) =>
      Positioned(
        left: column.left + shift - _WheelMetrics.inset,
        width: column.width,
        top: 0,
        bottom: 0,
        child: wheel,
      );

  @override
  Widget build(BuildContext context) {
    if (_asked) {
      _asked = false;
      _sync(_bounded(widget.value));
    }
    final look = GlassDatePickerStyleInternal.resolve(context, widget.style);
    final loc = GlassLocalizations.of(context);
    final twelve = !_twentyFour;
    final hour = twelve ? _WheelMetrics.hour12 : _WheelMetrics.hour24;
    final minute = twelve ? _WheelMetrics.minute12 : _WheelMetrics.minute24;
    final rtl = twelve && Directionality.of(context) == TextDirection.rtl;
    final shift = rtl ? _WheelMetrics.meridiemWheel : 0.0;
    const meridiem = _WheelMetrics.meridiem;
    const geometry = _WheelMetrics.geometry;
    final wheelLook = GlassPickerStyleInternal.resolve(context, look.wheels);
    final wheels = _WheelGroup(
      wheels: twelve ? 3 : 2,
      enabled: _enabled,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      statesController: widget.statesController,
      builder: (context, parts) => Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _WheelMetrics.inset,
          vertical: _WheelMetrics.top,
        ),
        child: GlassWheelFrame(
          bandColor: wheelLook.bandColor!,
          bandHeight: _WheelMetrics.band,
          bandInset: _WheelMetrics.bandInset,
          fade: geometry.fade,
          child: Stack(
            children: [
              _column(
                hour,
                _wheel(
                  geometry: geometry,
                  look: wheelLook,
                  count: _hourCount,
                  text: _hourText,
                  value: _hour % _hourCount,
                  label: loc.hourLabel,
                  alignment: twelve ? Alignment.centerRight : Alignment.center,
                  padding: EdgeInsets.only(
                    right: twelve ? _WheelMetrics.hour12End : 0,
                  ),
                  onChanged: _enabled ? _rested : null,
                  onRowChanged: _hourArrived,
                  part: parts[0],
                  rowsKey: _twentyFour,
                  context: context,
                ),
                shift: shift,
              ),
              _column(
                minute,
                _wheel(
                  geometry: geometry,
                  look: wheelLook,
                  count: _minuteCount,
                  text: (int i) => _two(i * _step),
                  value: _minute ~/ _step,
                  label: loc.minuteLabel,
                  onChanged: _enabled ? _rested : null,
                  onRowChanged: _minuteArrived,
                  part: parts[1],
                  rowsKey: _step,
                  context: context,
                ),
                shift: shift,
              ),
              if (twelve)
                _column(
                  rtl
                      ? (
                          left:
                              DatePickerMotion.timeSize.width -
                              meridiem.left -
                              meridiem.width,
                          width: meridiem.width,
                        )
                      : meridiem,
                  _wheel(
                    geometry: geometry,
                    look: wheelLook,
                    count: 2,
                    looping: false,
                    animatesValue: _meridiemSteps,
                    text: (int i) => i == 0
                        ? loc.anteMeridiemAbbreviation
                        : loc.postMeridiemAbbreviation,
                    value: _pm ? 1 : 0,
                    label: loc.dayPeriodLabel,
                    alignment: AlignmentDirectional.centerStart,
                    padding: const EdgeInsetsDirectional.only(
                      start: _WheelMetrics.meridiemStart,
                    ),
                    onChanged: _enabled ? _rested : null,
                    onRowChanged: _meridiemArrived,
                    part: parts[2],
                    rowsKey: loc,
                    context: context,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return DefaultTextStyle(
      style: look.labelStyle(context, GlassTextScale.fixed(context)),
      child: SizedBox.fromSize(
        size: DatePickerMotion.timeSize,
        child: AbsorbPointer(absorbing: !_enabled, child: wheels),
      ),
    );
  }
}
