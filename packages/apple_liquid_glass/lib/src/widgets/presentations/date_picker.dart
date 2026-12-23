import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show DisplayFeature;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/presentation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/foundation/media.dart';
import 'package:apple_liquid_glass/src/raw/control_group.dart';
import 'package:apple_liquid_glass/src/widgets/controls/date_picker.dart';
import 'package:apple_liquid_glass/src/widgets/controls/date_picker_style.dart';
import 'package:apple_liquid_glass/src/widgets/controls/wheel_look.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

part 'package:apple_liquid_glass/src/widgets/presentations/date_picker_label.dart';
part 'package:apple_liquid_glass/src/widgets/presentations/date_picker_look.dart';
part 'package:apple_liquid_glass/src/widgets/presentations/date_picker_overlay.dart';

/// What a [GlassCompactDatePicker] picks.
enum GlassDatePickerMode() {
  /// A day: one label that opens a month calendar.
  date,

  /// A time of day: one label that opens the hour and minute wheels.
  time,

  /// A day and a time: a date label and a time label side by side.
  dateAndTime,
}

/// [value] floored to [interval] as [GlassCompactDatePicker.minuteInterval]
/// describes; unchanged for an interval of 1.
DateTime _floorToMinuteInterval(DateTime value, int interval) {
  if (interval < 2) return value;
  return value.copyWith(
    minute: value.minute - value.minute % interval,
    second: 0,
    millisecond: 0,
    microsecond: 0,
  );
}

/// The iOS 27 compact date picker: a label that opens its picker in an
/// overlay.
///
/// UIKit: `UIDatePicker` with `.compact`. SwiftUI: `DatePicker` with
/// `.compact`. Flutter: `showDatePicker` and `showTimePicker`.
///
/// The label is a tinted capsule showing [value]; a touch dims its text, and a
/// tap opens the overlay out of it: a [GlassDatePicker] for a date, the hour
/// and minute wheels for a time. The overlay grows out of the label's center on
/// a spring while it fades in and reveals its content from the label's side,
/// hangs below the label (above it when there is no room), and extends toward
/// the leading side. While it is open the label's text takes the accent color.
/// Choosing a day calls [onChanged] at once, a time wheel when it comes to
/// rest, and the overlay stays open; a tap outside or Escape closes it, turning
/// an overlay that still opens around. A tap on the label while the overlay
/// closes opens a new one after a shorter delay than a first open, as UIKit
/// does, while the old one finishes its close. With both labels, a tap on the
/// other label turns the open overlay into its picker.
///
/// The labels follow the text size up to AX3. With both, they stand in one
/// row, the time at its own width and the date in what is left, and the
/// time stands under the date, at the trailing side, at every accessibility
/// size, as UIKit's do. A date that does not fit shows its numeric form
/// ([GlassLocalizations.compactNumericDate]), and a label that still does
/// not fit ends in an ellipsis at its own size: the text never wraps.
///
/// In 12-hour time the wheels are the hour (1 to 12), the minute and AM/PM,
/// as UIKit lays them out; the hour wheel turning past 11 and 12 switches
/// AM and PM.
///
/// The texts come from [GlassLocalizations]. The label is a button and a
/// Tab stop; Space and Enter open it, and screen readers hear it expand. The
/// overlay is a dialog to screen readers, with a barrier that dismisses it;
/// it takes the focus at the picked day, and the focus returns to the label
/// when it closes. Focused from the keyboard, the label draws Flutter's
/// Cupertino focus ring, and a mouse over it washes it as a glass body's
/// hover does (an approximation, not measured). A disabled picker draws
/// its labels as text without their capsules and does not open.
///
/// Fidelity. Fitted to iPhone 16 Pro frames: the springs and delays of the
/// overlay (date picker passport, "Overlay"). NEAR: the content fades inside
/// the overlay's clip, so the clip's anti-aliased edge row differs by up to 23
/// of 255 in the first frames of the opening. NEAR: a label dims under the
/// finger through the alpha of its text color instead of an opacity layer, one
/// rounding instead of two, at most 1 of 255 per channel, except where the
/// anti-aliased edges of two glyphs share a pixel, which a layer would cover
/// once and the color covers twice.
///
/// See also:
///
///  * [GlassDatePicker], the calendar it opens.
///  * [GlassTimePicker], the wheels of a time.
///  * [GlassCountDownPicker], a picker of a duration.
class const GlassCompactDatePicker({
  /// The picked moment.
  required final DateTime value,

  /// Called with the new moment when the user picks one; null disables
  /// the picker.
  required final ValueChanged<DateTime>? onChanged,

  /// What the picker picks.
  final GlassDatePickerMode mode = GlassDatePickerMode.date,

  /// The colors, over the theme's and the picker's defaults.
  final GlassDatePickerStyle? style,

  /// The step of the minute wheel in minutes, a divisor of 60 from 1 to 30
  /// (UIKit `minuteInterval`).
  ///
  /// As UIKit's `roundsToMinuteInterval` does, a time between two multiples is
  /// rounded DOWN to the earlier one with its seconds dropped, in the label and
  /// on the wheel alike, and the picker reports only such times.
  ///
  /// Measured on the iOS 27.2 simulator (date picker passport, "Count-down
  /// layout, rounding off").
  final int minuteInterval = 1,

  /// Whether a time between two multiples of [minuteInterval] shows floored in
  /// the label (UIKit `roundsToMinuteInterval`, true by default).
  ///
  /// False shows it as it is; the wheels still stand on the earlier multiple
  /// and a turn reports multiples, as UIKit's wheels show 12:00 for 12:07 with
  /// an interval of 15 while `date` keeps 12:07.
  ///
  /// Measured on the iOS 27.2 simulator (date picker passport, "Count-down
  /// layout, rounding off").
  final bool roundsToMinuteInterval = true,

  /// The earliest moment that can be picked; null for no limit.
  ///
  /// The calendar disables earlier days and the time wheels honor the time on
  /// the boundary day. Later than [maximumDate], both are ignored, as UIKit
  /// ignores them.
  final DateTime? minimumDate,

  /// The latest moment that can be picked; null for no limit.
  ///
  /// The time wheels honor its time on the boundary day.
  final DateTime? maximumDate,

  /// Whether times use 24 hours; null follows the platform's
  /// [MediaQueryData.alwaysUse24HourFormat] (the device's 24-Hour Time
  /// setting on iOS), as UIKit follows the locale's.
  final bool? use24HourFormat,

  /// The first column of the calendar, as a [DateTime] weekday; null for
  /// the locale's ([GlassLocalizations.firstDayOfWeek]).
  final int? firstDayOfWeek,

  /// The day to tint as today; null for the current day.
  final DateTime? today,

  /// The label screen readers announce before the value.
  final String? semanticLabel,

  /// The picker's focus node, which has focus while either label does;
  /// focusing it focuses the first label, the date's in date-and-time mode.
  /// Null makes one.
  final FocusNode? focusNode,

  /// Whether the first label takes focus when the picker is first built.
  final bool autofocus = false,

  /// The picker's states: disabled without [onChanged], pressed while a
  /// finger holds a label, focused while a label has focus, and hovered
  /// while a pointer is over one. A state the app writes there, such as
  /// selected or error, stays.
  final WidgetStatesController? statesController,
  super.key,
}) extends StatefulWidget {
  /// Creates a picker.
  this
    : assert(
        minuteInterval >= 1 && minuteInterval <= 30 && 60 % minuteInterval == 0,
        'minuteInterval must divide 60 and lie in 1 to 30.',
      );

  @override
  State<GlassCompactDatePicker> createState() => _GlassCompactDatePickerState();
}

enum _Part() {
  date,
  time,
}

// What the open overlay shows of its picker; null once the picker is gone.
typedef _PickerConfig = ({GlassCompactDatePicker picker, bool twentyFour});

class _GlassCompactDatePickerState() extends State<GlassCompactDatePicker> {
  _Part? _open;
  DatePickerMotion? _overlay;
  final _config = ValueNotifier<_PickerConfig?>(null);
  final Map<_Part, GlobalKey> _labels = {
    _Part.date: GlobalKey(debugLabel: 'date'),
    _Part.time: GlobalKey(debugLabel: 'time'),
  };
  final Map<_Part, FocusNode> _focus = {
    for (final part in _Part.values)
      part: FocusNode(debugLabel: 'GlassCompactDatePicker ${part.name}'),
  };
  final Map<_Part, WidgetStatesController> _states = {
    for (final part in _Part.values) part: WidgetStatesController(),
  };
  late final Listenable _partStates = Listenable.merge([..._states.values]);

  GlassAnchor? _anchorOf(_Part part) => switch (_labels[part]!.currentContext) {
    final label? => GlassAnchor.context(label),
    null => null,
  };

  void _switched(_Part part) {
    if (mounted) setState(() => _open = part);
  }

  bool get _enabled => widget.onChanged != null;

  bool get _twentyFour => use24HourFormatAt(context, widget.use24HourFormat);

  void _configure() =>
      _config.value = (picker: widget, twentyFour: _twentyFour);

  Future<void> _show(_Part part, BuildContext anchor) async {
    if (!_enabled || _open != null) return;
    final label = GlassAnchor.context(anchor);
    if (label.locate() == null) return;
    setState(() => _open = part);
    final reopening = _overlay?.presence == PresenceStatus.leaving;
    final days = FocusNode(debugLabel: 'GlassCompactDatePicker days');
    final loc = GlassLocalizations.of(context);
    await showPresentation<void>(
      context,
      PresentationRoute(
        presentation: Presentation<void, DatePickerMotion>(
          motion: (environment) => _overlay = DatePickerMotion(
            reopening: reopening,
            clock: environment.clock,
          ),
          onDismissed: (_) => days.dispose(),
          semanticsRole: SemanticsRole.dialog,
          barrierLabel: loc.datePickerDismissLabel,
          initialFocus: part == _Part.date ? days : null,
          builder: (context, motion) => GlassPresentationBoundary(
            level: GlassInterfaceLevel.elevated,
            child: _OverlayView(
              config: _config,
              anchorOf: _anchorOf,
              onSwitched: _switched,
              onChanged: _changed,
              motion: motion,
              part: part,
              anchor: label,
              days: days,
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() => _open = null);
  }

  void _changed(DateTime value) => widget.onChanged?.call(value);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _configure();
  }

  @override
  void didUpdateWidget(GlassCompactDatePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    _configure();
  }

  @override
  void dispose() {
    _config.value = null;
    _config.dispose();
    for (final node in _focus.values) {
      node.dispose();
    }
    for (final states in _states.values) {
      states.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = GlassLocalizations.of(context);
    final value = widget.roundsToMinuteInterval
        ? _floorToMinuteInterval(widget.value, widget.minuteInterval)
        : widget.value;
    final date = loc.compactDate(value);
    final numericDate = loc.compactNumericDate(value);
    final time = loc.compactTime(value, use24HourFormat: _twentyFour);
    final parts = switch (widget.mode) {
      GlassDatePickerMode.date => [(_Part.date, date)],
      GlassDatePickerMode.time => [(_Part.time, time)],
      GlassDatePickerMode.dateAndTime => [
        (_Part.date, date),
        (_Part.time, time),
      ],
    };
    final look = GlassDatePickerStyleInternal.resolve(context, widget.style);
    // At the accessibility sizes the date stands above the time, even where
    // both would fit in one row (iOS 27.2 simulator).
    final stacked =
        parts.length > 1 && GlassTextScale.of(context).isAccessibilitySize;
    Widget label(int i) => _CompactLabel(
      key: _labels[parts[i].$1],
      text: parts[i].$2,
      fallback: parts[i].$1 == _Part.date ? numericDate : null,
      minHeight: parts[i].$1 == _Part.date && (parts.length == 1 || stacked)
          ? _DatePickerLook.dateLabelHeight
          : _DatePickerLook.timeLabelHeight,
      open: _open == parts[i].$1,
      enabled: _enabled,
      focusNode: _focus[parts[i].$1]!,
      statesController: _states[parts[i].$1]!,
      look: look,
      semanticLabel: widget.semanticLabel,
      onOpen: (BuildContext anchor) => _show(parts[i].$1, anchor),
    );
    return ControlGroup(
      focusNode: widget.focusNode,
      entry: _focus[parts.first.$1]!,
      autofocus: widget.autofocus && _enabled,
      enabled: _enabled,
      statesController: widget.statesController,
      parts: _partStates,
      states: () => {
        for (final (part, _) in parts) ..._states[part]!.value,
      },
      shown: const {
        WidgetState.pressed,
        WidgetState.focused,
        WidgetState.hovered,
      },
      child: stacked
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                label(0),
                const SizedBox(height: _DatePickerLook.labelGap),
                label(1),
              ],
            )
          : Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: 1,
              heightFactor: 1,
              child: parts.length > 1
                  ? _LabelRow(children: [label(0), label(1)])
                  : label(0),
            ),
    );
  }
}
