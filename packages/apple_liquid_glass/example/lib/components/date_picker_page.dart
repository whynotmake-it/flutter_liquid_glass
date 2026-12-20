import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/looks/moon_day.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// The date pickers on the bench, in every form they take.
class const DatePickerPage({super.key}) extends StatefulWidget {
  @override
  State<DatePickerPage> createState() => _DatePickerPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'The pickers as they ship.'),
  style(
    'Style',
    'GlassDatePickerStyle: the days, the chosen one and the accent in your '
        'color.',
  ),
  parts(
    'Parts',
    'GlassDatePickerStyle.dayBuilder: each day under its moon, for who sows '
        'by it. The calendar and the compact field show it.',
  ),
}

enum _Form() {
  inline,
  compact,
  wheels,
  timer,
  month,
}

class _DatePickerPageState() extends State<DatePickerPage> {
  static const _violet = Color(0xFF7A5AF8);
  static const _moss = Color(0xFF2E7D4F);

  var _date = DateTime(2026, 6, 12, 8, 30);
  var _mode = GlassDatePickerMode.date;
  var _form = _Form.inline;
  var _fives = false;
  var _timer = const Duration(hours: 1, minutes: 30);
  var _repot = DateTime(2026, 8, 3);
  var _mist = DateTime(2026, 1, 1, 7, 15);

  static GlassDatePickerStyle? _styleOf(_Level level) => switch (level) {
    _Level.ios => null,
    _Level.style => GlassDatePickerStyle(
      accentColor: _violet,
      labelColor: _violet,
      weekdayColor: _violet.withValues(alpha: 0.6),
      labelFillColor: _violet.withValues(alpha: 0.16),
    ),
    _Level.parts => GlassDatePickerStyle(
      accentColor: _moss,
      dayBuilder: (context, day) => MoonDay(day: day, accent: _moss),
    ),
  };

  void _onChanged(DateTime date) => setState(() => _date = date);

  Widget _build(BuildContext context, _Level level) {
    final style = _styleOf(level);
    final interval = _fives ? 5 : 1;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: switch (_form) {
        _Form.inline => GlassDatePicker(
          value: _date,
          style: style,
          onChanged: _onChanged,
        ),
        _Form.wheels => GlassTimePicker(
          value: _date,
          minuteInterval: interval,
          style: style,
          onChanged: _onChanged,
        ),
        _Form.timer => GlassCountDownPicker(
          value: _timer,
          minuteInterval: interval,
          style: style,
          onChanged: (timer) => setState(() => _timer = timer),
        ),
        _Form.month => GlassMonthYearPicker(
          value: _date,
          style: style,
          onChanged: _onChanged,
        ),
        _Form.compact => GlassCompactDatePicker(
          value: _date,
          mode: _mode,
          minuteInterval: interval,
          style: style,
          onChanged: _onChanged,
        ),
      },
    );
  }

  Widget _preview(BuildContext context, _Level level) {
    final Widget picture;
    if (level == _Level.parts) {
      picture = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, date) in const [12, 19, 26].indexed)
            MoonDay(
              accent: _moss,
              day: GlassDatePickerDayDetails(
                date: DateTime(2026, 6, date),
                size: const Size(36, 44),
                selected: index == 1,
                today: false,
                enabled: true,
                statesListenable: const AlwaysStoppedAnimation({}),
              ),
            ),
        ],
      );
    } else {
      picture = GlassCompactDatePicker(
        value: _date,
        style: _styleOf(level),
        onChanged: _onChanged,
      );
    }
    return FittedBox(fit: BoxFit.scaleDown, child: picture);
  }

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassDatePicker',
    summary:
        'A date, a time or both: a calendar in place, a compact field that '
        'opens one, or wheels.',
    stageHeight: 310,
    levels: _Level.values,
    builder: _build,
    preview: _preview,
    onReset: () => setState(() {
      _mode = GlassDatePickerMode.date;
      _form = _Form.inline;
      _fives = false;
    }),
    knobs: [
      BenchChoice<_Form>(
        'Form',
        value: _form,
        options: const {
          _Form.inline: 'Calendar',
          _Form.compact: 'Compact',
          _Form.wheels: 'Wheels',
          _Form.timer: 'Timer',
          _Form.month: 'Month',
        },
        onChanged: (form) => setState(() => _form = form),
      ),
      BenchChoice<GlassDatePickerMode>(
        'The compact field sets',
        value: _mode,
        options: const {
          GlassDatePickerMode.date: 'Date',
          GlassDatePickerMode.time: 'Time',
          GlassDatePickerMode.dateAndTime: 'Both',
        },
        onChanged: (mode) => setState(() {
          _mode = mode;
          _form = _Form.compact;
        }),
      ),
      BenchToggle(
        'By fives',
        semanticLabel: 'Minutes by five',
        icon: CupertinoIcons.timer,
        value: _fives,
        onChanged: (on) => setState(() => _fives = on),
      ),
    ],
    notes: [
      BenchNote(
        'The field opens itself',
        icon: CupertinoIcons.arrow_up_left_arrow_down_right,
        'The compact field grows into its calendar or its wheels and closes '
            'back into itself.',
        action: 'Show the field',
        onAction: () => setState(() => _form = _Form.compact),
      ),
      const BenchNote(
        'The title is a button',
        icon: CupertinoIcons.calendar,
        'Tap the month over the calendar: its days give way to the wheels of '
            'a month and a year.',
      ),
    ],
    uses: [
      BenchUse(
        'In a list',
        'The compact field at the end of a row.',
        flush: true,
        child: GlassListSection(
          children: [
            GlassListRow(
              title: const Text('Repot'),
              accessories: [
                GlassListAccessory.custom(
                  GlassCompactDatePicker(
                    value: _repot,
                    style: _styleOf(_Level.parts),
                    onChanged: (date) => setState(() => _repot = date),
                  ),
                ),
              ],
            ),
            GlassListRow(
              title: const Text('Morning mist'),
              accessories: [
                GlassListAccessory.custom(
                  GlassCompactDatePicker(
                    value: _mist,
                    mode: GlassDatePickerMode.time,
                    onChanged: (date) => setState(() => _mist = date),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}
