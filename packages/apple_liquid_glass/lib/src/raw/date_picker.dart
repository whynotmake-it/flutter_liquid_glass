import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/foundation/direction.dart';
import 'package:apple_liquid_glass/src/raw/control_group.dart';
import 'package:apple_liquid_glass/src/raw/date_picker_header.dart';
import 'package:apple_liquid_glass/src/raw/date_picker_values.dart';
import 'package:apple_liquid_glass/src/raw/still.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

part 'package:apple_liquid_glass/src/raw/date_picker_support.dart';
part 'package:apple_liquid_glass/src/raw/date_picker_views.dart';

/// A month calendar with the measured motion and layout of iOS 27's
/// inline `UIDatePicker` and no look of its own: its builders decide how
/// each part looks.
///
/// UIKit: `UIDatePicker` with `.inline` (its calendar). SwiftUI:
/// `DatePicker` with `.graphical`. Flutter: `CalendarDatePicker`.
///
/// It lays out UIKit's calendar, 320 by 332 points: the month title with its
/// chevron, the two month arrows, the weekday initials and the days of the
/// shown month in weeks starting at [firstDayOfWeek]; a month of six weeks
/// packs its rows into the five rows' height. An arrow turns the month with a
/// slide (0.3 s on a sine ease). A finger drags the day grid sideways and the
/// next or previous month comes in beside it, as UIKit's calendar pages: let
/// go, it turns one month the way the finger moves faster than 300 points a
/// second, and otherwise to the nearer month, so a slow release short of half a
/// page goes back; the page settles on the paging spring ([PagingPhysics]), and
/// the title names the month of the nearer page throughout, changing as the
/// page passes half way, as UIKit's does. A month outside the bounds does not
/// move in. A tap on a day picks it; the time of [value] is kept.
///
/// At the accessibility text sizes ([GlassTextScale.isAccessibilitySize])
/// it keeps that frame and its columns, as UIKit keeps the inline calendar's
/// frame: the header grows to 51 points with arrows 51.67 wide, the weekday
/// row to one 27.67 point line that heads each column with the first letter
/// of its initials, and the rows of a month share what remains of the five
/// rows' height, 40.6 points in a month of five weeks or fewer and 33.84 in
/// one of six. The pages paint a day as far as 22 points around its center.
///
/// A day can be picked when it lies between [minimumDate] and [maximumDate]
/// and [selectableDayPredicate] allows it; any other day is described to
/// [dayBuilder] as disabled and takes no tap, focus or key. [value]'s day must
/// be one that can be picked, as `CalendarDatePicker` asserts.
///
/// A tap on the title fades the grid out and [monthYearBuilder]'s wheels in,
/// and a wheel at rest moves the picked day to its month and year, keeping its
/// day of the month where the month has it (the 31st turned to November is the
/// 30th). Where that day cannot be picked, the pick moves to the nearest day of
/// that month that can, the earlier of two as near, and where none can, it
/// stays. That rule is this package's own: no capture records what UIKit does
/// with a day its delegate refuses there.
///
/// [onDisplayedMonthChanged] hears the month the user brings into view, once
/// per change: by an arrow, a swipe that turns the page, a key that leaves the
/// month or the wheels, as UIKit tells its delegate the visible month changed.
/// A new [value] that moves the month does not call it.
///
/// Keys and accessibility follow Flutter's `CalendarDatePicker`. The title
/// and each arrow are buttons and Tab stops of their own, with targets of
/// 44 points; Space and Enter press them. The days are one Tab stop,
/// entered at the picked day: an arrow key
/// moves the focus a day back or forward, or a week up or down, mirrored
/// in a right-to-left context, past the days that cannot be picked, and turns
/// the month when it leaves it; within the bounds and, where a bound is open,
/// a year from the focused day, as Flutter's stops at its first and last
/// dates. Space and Enter pick the focused day. Screen readers read each day
/// as its number and its full date, "Today" after today's, as a button, with
/// the picked day selected and the days that cannot be picked disabled.
///
/// A frame of motion rebuilds no builder. [dayBuilder] runs when the shown
/// month's days change: the month, its picked day, today, the days that can
/// be picked, the builder itself or what it reads from its context. A build
/// that changes none of them, such as one with a new [selectableDayPredicate]
/// that allows the same days, keeps the days it built.
///
/// Fidelity. Measured on the iOS 27 simulator: the 320 by 332 layout and the
/// six week month (date picker passport, "Spec - overlay" and "Spec -
/// calendar"), and the accessibility sizes' header, arrows and one-letter
/// weekdays (calendar passport, "Geometry"); their rows are derived from
/// the frame UIKit keeps. Fitted to the iOS 27 frames: the arrows' month
/// slide, 0.3 s on a sine ease (date picker passport, "Spec - calendar").
/// Measured: the 300 points a second a release turns the page at (scroll
/// passport, "Paging").
///
/// See also:
///
///  * `GlassDatePicker`, the iOS calendar built on it.
///  * `GlassDatePickerStyle`, the look of that calendar.
///  * `GlassDatePickerDayCell`, its day, which a [dayBuilder] may keep.
///  * `RawGlassWheel`, the wheel the default month and year wheels turn on.
class const RawGlassDatePicker({
  /// The picked day; its time of day is kept when another day is picked, as
  /// far as [minimumDate] and [maximumDate] let it.
  required final DateTime value,

  /// Called with the day the user picks, at [value]'s time of day; null
  /// disables the picker.
  required final ValueChanged<DateTime>? onChanged,

  /// Builds each day, laid out as wide as what it returns: give that its
  /// cell's size ([GlassDatePickerDayDetails.size]), so the days of a week
  /// stand under their weekdays.
  required final GlassDatePickerDayBuilder dayBuilder,

  /// Builds the month title.
  required final GlassDatePickerTitleBuilder titleBuilder,

  /// Builds each month arrow.
  required final GlassDatePickerArrowBuilder arrowBuilder,

  /// Builds the head of each weekday's column.
  required final GlassDatePickerWeekdayBuilder weekdayBuilder,

  /// Builds the month and year wheels.
  required final GlassDatePickerMonthYearBuilder monthYearBuilder,

  /// The earliest moment that can be picked; null for no limit.
  ///
  /// Later than [maximumDate], both are ignored, as UIKit ignores them.
  final DateTime? minimumDate,

  /// The latest moment that can be picked; null for no limit.
  final DateTime? maximumDate,

  /// Whether a day, given at midnight, can be picked; null for every day
  /// between [minimumDate] and [maximumDate].
  ///
  /// Asked for the days of a month as the calendar builds it, never on a
  /// frame of its motion; a new function that allows the same days builds
  /// no day again.
  ///
  /// UIKit: `UICalendarSelectionSingleDateDelegate`'s
  /// `dateSelection(_:canSelectDate:)`. Flutter:
  /// `CalendarDatePicker.selectableDayPredicate`.
  final bool Function(DateTime day)? selectableDayPredicate,

  /// Called with the first day, at midnight, of the month the user brings
  /// into view; null for none.
  ///
  /// UIKit: `UICalendarViewDelegate`'s
  /// `calendarView(_:didChangeVisibleDateComponentsFrom:)`. Flutter:
  /// `CalendarDatePicker.onDisplayedMonthChanged`.
  final ValueChanged<DateTime>? onDisplayedMonthChanged,

  /// The first column of the calendar, as a [DateTime] weekday.
  final int firstDayOfWeek = DateTime.sunday,

  /// The day to show as today; null for the current day.
  final DateTime? today,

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
}) extends StatefulWidget {
  /// Creates a calendar showing [value]'s month with [value] picked.
  this;

  @override
  State<RawGlassDatePicker> createState() => _RawGlassDatePickerState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<DateTime>('value', value))
      ..add(
        ObjectFlagProperty<ValueChanged<DateTime>>.has('onChanged', onChanged),
      )
      ..add(
        DiagnosticsProperty<DateTime>(
          'minimumDate',
          minimumDate,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<DateTime>(
          'maximumDate',
          maximumDate,
          defaultValue: null,
        ),
      )
      ..add(
        ObjectFlagProperty<bool Function(DateTime day)>.has(
          'selectableDayPredicate',
          selectableDayPredicate,
        ),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<DateTime>>.has(
          'onDisplayedMonthChanged',
          onDisplayedMonthChanged,
        ),
      )
      ..add(
        IntProperty(
          'firstDayOfWeek',
          firstDayOfWeek,
          defaultValue: DateTime.sunday,
        ),
      )
      ..add(DiagnosticsProperty<DateTime>('today', today, defaultValue: null))
      ..add(
        DiagnosticsProperty<FocusNode>(
          'focusNode',
          focusNode,
          defaultValue: null,
        ),
      )
      ..add(FlagProperty('autofocus', value: autofocus, ifTrue: 'autofocus'))
      ..add(
        DiagnosticsProperty<WidgetStatesController>(
          'statesController',
          statesController,
          defaultValue: null,
        ),
      )
      ..add(StringProperty('restorationId', restorationId, defaultValue: null))
      ..add(
        FlagProperty('defersDays', value: defersDays, ifTrue: 'defersDays'),
      );
  }
}

class _RawGlassDatePickerState()
    extends State<RawGlassDatePicker>
    with RestorationMixin<RawGlassDatePicker> {
  late final DatePickerCalendarMotion _motion = DatePickerCalendarMotion(
    clock: MotionClockScope.of(context),
  );
  final InputZonesController<DateTime> _zones =
      InputZonesController<DateTime>();
  final _HeaderStates _header = _HeaderStates();
  final WidgetStatesController _pages = WidgetStatesController();
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _daysFocus = FocusNode();
  late final Listenable _parts = Listenable.merge([
    _header.title,
    _header.previous,
    _header.next,
    _pages,
    _zones,
  ]);
  final Map<DateTime, List<Interaction>> _presses = {};
  late final List<Interaction> _titlePress = [
    PressInteraction(role: InteractionRole.content, onTap: _toggleYearPicker),
  ];
  late final List<Interaction> _previousPress = [
    PressInteraction(
      role: InteractionRole.content,
      onTap: (t) => _motion.turnPage(t, -1),
    ),
  ];
  late final List<Interaction> _nextPress = [
    PressInteraction(
      role: InteractionRole.content,
      onTap: (t) => _motion.turnPage(t, 1),
    ),
  ];
  late final DragInteraction _pageDrag = DragInteraction(
    axis: Axis.horizontal,
    followsTextDirection: true,
    onStart: _dragPage,
    onUpdate: _dragPage,
    onEnd: (details) => _releasePage(details.time, -details.velocity.dx),
    onCancel: (t) => _releasePage(t, 0),
  );
  late final List<Interaction> _gridDrag = [_pageDrag];
  // The month a finger's page drag started from: while the drag and its
  // settle run, the title shows the month of the nearer page, as UIKit's
  // calendar does.
  DateTime? _swipeFrom;
  late final MotionSelection<bool> _swipePastHalf = _motion.select(
    (m) => m.page >= 0.5,
  );
  late final MotionSelection<bool> _swipeDone = _motion.select(
    (m) => !m.pageDragged && m.page >= 1,
  );
  late final MotionSelection<bool> _pageTurning = _motion.select(
    (m) => m.page < 1,
  );
  late final MotionSelection<bool> _yearsVisible = _motion.select(
    (m) => m.yearPicker.clamp(0.0, 1.0) > 0,
  );
  late final MotionSelection<double> _gridOpacity = _motion.select(
    (m) => 1 - m.yearPicker.clamp(0.0, 1.0),
  );
  late final MotionSelection<double> _wheelsOpacity = _motion.select(
    (m) => m.yearPicker.clamp(0.0, 1.0),
  );
  late MotionSelection<double> _chevronAngle = _angle(rtl: false);
  bool _rtl = false;
  bool _showsYears = false;
  late DateTime _month = DateTime(_shown.year, _shown.month);
  final RestorableIntN _restoredMonth = RestorableIntN(null);
  bool _keepsMonth = false;
  DateTime? _previousMonth;
  DateTime? _focusAfterTurn;
  late DateTime _reported;
  late bool _daysReady = !widget.defersDays;
  VoidCallback? _cancelDays;
  VoidCallback? _cancelFocus;
  _Grid? _liveGrid;
  _Grid? _stillGrid;
  _Layout _layout = _Layout.standard;

  DateTime get _shown => _bounded(widget.value);

  bool get enabled => widget.onChanged != null;

  bool _selectable(DateTime day) =>
      widget._bounds.offersDay(day) &&
      (widget.selectableDayPredicate?.call(dateOnly(day)) ?? true);

  // The days of [month] that can be picked, the first day's bit lowest: what
  // the predicate answers is compared, not the function that answers it.
  int _offeredIn(DateTime month) {
    if (!enabled) return 0;
    final bounds = widget._bounds;
    final predicate = widget.selectableDayPredicate;
    var offered = 0;
    for (var d = 1; d <= _daysIn(month); d++) {
      final day = DateTime(month.year, month.month, d);
      if (bounds.offersDay(day) && (predicate?.call(day) ?? true)) {
        offered |= 1 << (d - 1);
      }
    }
    return offered;
  }

  @override
  void initState() {
    super.initState();
    _reported = _month;
    _motion.onTurn = _turned;
    _swipePastHalf.addListener(_swipeMoved);
    _swipeDone.addListener(_swipeMoved);
    if (!_daysReady) {
      _cancelDays = _motion.clock.schedulePublish(() {
        _cancelDays = null;
        // The deferred days mount once, a frame after the rest.
        if (mounted) setState(() => _daysReady = true);
      });
    }
  }

  @override
  String? get restorationId => widget.restorationId;

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_restoredMonth, 'month');
    _keepsMonth = true;
    final months = _restoredMonth.value;
    if (months != null) {
      final month = DateTime(months ~/ 12, months % 12 + 1);
      if (widget._bounds.offersMonth(month)) {
        _month = month;
        _previousMonth = null;
        _reported = month;
      }
    }
    _keepMonth();
  }

  // A month the user brings into view, once per change.
  void _report() {
    if (_month == _reported) return;
    _reported = _month;
    widget.onDisplayedMonthChanged?.call(_month);
  }

  void _keepMonth() {
    if (_keepsMonth) _restoredMonth.value = _month.year * 12 + _month.month - 1;
  }

  @override
  void didUpdateWidget(RawGlassDatePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final value = _shown;
    final month = DateTime(value.year, value.month);
    final before = oldWidget._bounds.clamp(oldWidget.value);
    if (month != _month &&
        (!_sameDay(before, value) || !widget._bounds.offersMonth(_month))) {
      _month = month;
      _previousMonth = null;
      _reported = _month;
      _keepMonth();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _layout = GlassTextScale.of(context).isAccessibilitySize
        ? _Layout.accessible
        : _Layout.standard;
    // What a day builder read from the context changed.
    _forgetGrids();
  }

  @override
  void reassemble() {
    super.reassemble();
    _forgetGrids();
  }

  void _forgetGrids() {
    _liveGrid = null;
    _stillGrid = null;
  }

  @override
  void dispose() {
    _cancelDays?.call();
    _cancelFocus?.call();
    _motion.onTurn = null;
    _swipePastHalf.removeListener(_swipeMoved);
    _swipeDone.removeListener(_swipeMoved);
    _zones.dispose();
    _header.dispose();
    _pages.dispose();
    _titleFocus.dispose();
    _daysFocus.dispose();
    _restoredMonth.dispose();
    super.dispose();
  }

  MotionSelection<double> _angle({required bool rtl}) => _motion.select(
    (m) => (rtl ? -1 : 1) * m.yearPickerTurn * math.pi / 2,
  );

  DateTime _bounded(DateTime value) => widget._bounds.clamp(value);

  bool _canTurn(int direction) => widget._bounds.offersMonth(
    DateTime(_month.year, _month.month + direction),
  );

  void _dragPage(DragInteractionDetails details) {
    if (_swipeFrom == null) setState(() => _swipeFrom = _month);
    _motion.dragPage(
      details.time,
      -details.translation.dx,
      width: _Metrics.grid,
    );
  }

  void _releasePage(double t, double velocity) =>
      _motion.releasePage(t, velocity, width: _Metrics.grid);

  void _swipeMoved() {
    if (_swipeFrom == null || !mounted) return;
    final done = _swipeDone.value;
    setState(() {
      if (done) _swipeFrom = null;
    });
    // A swipe that settles back on its month reports nothing.
    if (done) _report();
  }

  bool _turned(int direction) {
    if (!mounted || !_canTurn(direction)) return false;
    // Once per turn, as it starts: the new month's days are built.
    setState(() {
      _previousMonth = _month;
      _month = DateTime(_month.year, _month.month + direction);
    });
    _keepMonth();
    // A month a finger pulls in reports once its page settles.
    if (_swipeFrom == null) _report();
    return true;
  }

  void _toggleYearPicker(double t) {
    // The title's label, its chevron's state and which half takes input
    // and semantics follow the tap at once.
    setState(() => _showsYears = !_showsYears);
    _motion.showYearPicker(t, show: _showsYears);
  }

  void _pick(DateTime day) {
    final onChanged = widget.onChanged;
    if (onChanged == null || !_selectable(day)) return;
    final v = widget.value;
    onChanged(
      _bounded(DateTime(day.year, day.month, day.day, v.hour, v.minute)),
    );
  }

  void _pickMonth(DateTime picked) {
    final v = _shown;
    final DateTime(:year, :month) = picked;
    final day = widget._bounds.clampDay(
      DateTime(
        year,
        month,
        math.min(v.day, _daysIn(DateTime(year, month))),
        v.hour,
        v.minute,
      ),
    );
    final next = switch (_nearestSelectable(day)) {
      final day? => _bounded(day),
      null => null,
    };
    // A wheel at rest shows its month without a turn.
    setState(() {
      _previousMonth = null;
      _month = DateTime(day.year, day.month);
    });
    _keepMonth();
    _report();
    if (next != null && next != v) widget.onChanged?.call(next);
  }

  // The day of [from]'s month nearest to it that can be picked, at its time
  // of day, the earlier of two as near; null when none can.
  DateTime? _nearestSelectable(DateTime from) {
    final days = _daysIn(from);
    for (var gap = 0; gap < days; gap++) {
      for (final day in {from.day - gap, from.day + gap}) {
        if (day < 1 || day > days) continue;
        final at = DateTime(from.year, from.month, day, from.hour, from.minute);
        if (_selectable(at)) return at;
      }
    }
    return null;
  }

  // An arrow key that finds no day to focus in its direction on screen
  // steps a day or a week at a time from the focused one, past the days that
  // cannot be picked, as Flutter's CalendarDatePicker does, and shows the
  // month of the day it reaches. It stops at a bound, and [_arrowReach] days
  // out where the bound is open.
  bool _edge(DateTime from, TraversalDirection direction) {
    final step = switch (direction) {
      TraversalDirection.up => -DateTime.daysPerWeek,
      TraversalDirection.down => DateTime.daysPerWeek,
      TraversalDirection.left => _rtl ? 1 : -1,
      TraversalDirection.right => _rtl ? -1 : 1,
    };
    final bounds = widget._bounds;
    var next = from;
    for (var n = 0; n < _arrowReach ~/ step.abs(); n++) {
      next = DateTime(next.year, next.month, next.day + step);
      if (!bounds.offersDay(next)) return true;
      if (_selectable(next)) {
        _focusDay(next);
        return true;
      }
    }
    return true;
  }

  static const int _arrowReach = 366;

  void _focusDay(DateTime day) {
    final months = (day.year - _month.year) * 12 + day.month - _month.month;
    if (months == 0) {
      _zones.requestFocus(day);
      return;
    }
    _focusAfterTurn = day;
    if (months.abs() == 1) {
      _motion.turnPage(_motion.clock.now, months);
      return;
    }
    // A month further away shows at once, as one the wheels pick does.
    setState(() {
      _previousMonth = null;
      _month = DateTime(day.year, day.month);
    });
    _keepMonth();
    _report();
  }

  // The day Tab enters the grid at: the picked day when it is shown, else
  // today, else the first day of the month.
  DateTime _entry() {
    final value = dateOnly(_shown);
    if (value.year == _month.year && value.month == _month.month) {
      return value;
    }
    final today = _today;
    if (today.year == _month.year && today.month == _month.month) {
      return today;
    }
    return _month;
  }

  DateTime get _today => dateOnly(widget.today ?? DateTime.now());

  List<Interaction> _pressOf(DateTime day) => _presses.putIfAbsent(
    day,
    () => [
      PressInteraction(
        role: InteractionRole.content,
        onTap: (_) => _pick(day),
      ),
    ],
  );

  void _forgetOtherMonths() => _presses.removeWhere(
    (day, _) => day.year != _month.year || day.month != _month.month,
  );

  int _leadOf(DateTime month) =>
      (DateTime(month.year, month.month).weekday - widget.firstDayOfWeek) % 7;

  int _weeksOf(DateTime month) =>
      ((_leadOf(month) + _daysIn(month)) / 7).ceil();

  double _rowOf(DateTime month) => _layout.rowFor(_weeksOf(month));

  InputZoneFrame? _dayFrame(DateTime day) {
    if (day.year != _month.year || day.month != _month.month) return null;
    final index = _leadOf(day) + day.day - 1;
    final column = index % 7;
    final row = _rowOf(day);
    final left = _rtl
        ? _Metrics.grid - (column + 1) * _Metrics.cell
        : column * _Metrics.cell;
    return InputZoneFrame(
      Rect.fromLTWH(left, (index ~/ 7) * row, _Metrics.cell, row),
    );
  }

  int? _dayIn(DateTime month, DateTime moment) =>
      moment.year == month.year && moment.month == month.month
      ? moment.day
      : null;

  // The days of [month], built again only when what they show changes: a
  // build that changes none of it, a parent's or a turn's, keeps them.
  Widget _monthGrid(
    BuildContext context,
    DateTime month, {
    required bool live,
    required int offered,
  }) {
    final key = (
      month: month,
      picked: _dayIn(month, _shown),
      today: _dayIn(month, _today),
      offered: offered,
      builder: widget.dayBuilder,
      firstDayOfWeek: widget.firstDayOfWeek,
    );
    final kept = live ? _liveGrid : _stillGrid;
    if (kept != null && kept.key == key) return kept.grid;
    final grid = _buildGrid(context, month, live: live, offered: offered);
    if (live) {
      _liveGrid = (key: key, grid: grid);
    } else {
      _stillGrid = (key: key, grid: grid);
    }
    return grid;
  }

  Widget _buildGrid(
    BuildContext context,
    DateTime month, {
    required bool live,
    required int offered,
  }) {
    final lead = _leadOf(month);
    final days = _daysIn(month);
    final weeks = _weeksOf(month);
    final row = _rowOf(month);
    final value = _shown;
    final today = _today;
    DateTime at(int day) => DateTime(month.year, month.month, day);
    // Its own layer: a page turn moves the recorded grid instead of
    // painting every day again on each frame.
    return RepaintBoundary(
      child: Column(
        children: [
          for (var w = 0; w < weeks; w++)
            SizedBox(
              height: row,
              child: Row(
                children: [
                  for (var d = 0; d < 7; d++)
                    if (w * 7 + d - lead + 1 case final day
                        when day >= 1 && day <= days)
                      widget.dayBuilder(
                        context,
                        GlassDatePickerDayDetails(
                          date: at(day),
                          size: Size(_Metrics.cell, row),
                          selected: _sameDay(at(day), value),
                          today: _sameDay(at(day), today),
                          enabled: _offers(offered, day),
                          statesListenable: live
                              ? _zones.states(at(day))
                              : still,
                        ),
                      )
                    else
                      const SizedBox(width: _Metrics.cell),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _days(BuildContext context, DateTime month) {
    _forgetOtherMonths();
    final value = dateOnly(_shown);
    final today = _today;
    final focus = _focusAfterTurn;
    if (focus != null &&
        focus.year == month.year &&
        focus.month == month.month) {
      _focusAfterTurn = null;
      // The focus scope hands the focus back to its last holder when the
      // old month's days leave, so autofocus on the new day would not
      // apply; the new day takes it once its zone is mounted.
      _cancelFocus?.call();
      _cancelFocus = _motion.clock.schedulePublish(() {
        _cancelFocus = null;
        if (mounted) _zones.requestFocus(focus);
      });
    }
    final days = [
      for (var d = 1; d <= _daysIn(month); d++)
        DateTime(month.year, month.month, d),
    ];
    final offered = _offeredIn(month);
    final loc = GlassLocalizations.of(context);
    return InputZones<DateTime>(
      zones: [
        for (final day in days)
          InputZone<DateTime>(
            id: day,
            interactions: _pressOf(day),
            enabled: _offers(offered, day.day),
            states: {if (_sameDay(day, value)) WidgetState.selected},
            reach: glassTargetReach,
            semantics: SemanticsProperties(
              label: loc.dayLabel(day, today: _sameDay(day, today)),
              button: true,
              selected: _sameDay(day, value),
            ),
          ),
      ],
      frameOf: _dayFrame,
      frames: still,
      controller: _zones,
      arrows: InputZoneArrows.grid,
      stops: InputZoneStops.one,
      current: _entry(),
      focusNode: _daysFocus,
      onEdge: _edge,
      child: _monthGrid(context, month, live: true, offered: offered),
    );
  }

  Widget _faded(MotionSelection<double> opacity, Widget child) =>
      MotionTransition(opacity: opacity, child: child);

  @override
  Widget build(BuildContext context) {
    assert(
      _selectable(_shown),
      'The picked day ${dateOnly(_shown)} must satisfy selectableDayPredicate.',
    );
    final rtl = context.isRightToLeft;
    if (rtl != _rtl) {
      _rtl = rtl;
      _chevronAngle = _angle(rtl: rtl);
    }
    final loc = GlassLocalizations.of(context);
    final layout = _layout;
    final years = _showsYears;
    final month = _month;
    final from = _swipeFrom;
    final titleText = loc.monthYear(
      from == null || _motion.page >= 0.5 ? month : from,
    );
    final canPrevious = enabled && _canTurn(-1);
    final canNext = enabled && _canTurn(1);
    Widget arrow({required bool next}) {
      final enabled = next ? canNext : canPrevious;
      final states = next ? _header.next : _header.previous;
      return DatePickerHeaderPart(
        states: states,
        interactions: next ? _nextPress : _previousPress,
        enabled: enabled,
        label: next ? loc.nextMonthLabel : loc.previousMonthLabel,
        child: SizedBox(
          width: layout.chevronButton,
          height: layout.headerHeight,
          child: widget.arrowBuilder(
            context,
            GlassDatePickerArrowDetails(
              next: next,
              pointsRight: next != rtl,
              enabled: enabled,
              statesListenable: states,
            ),
          ),
        ),
      );
    }

    final previous = _previousMonth;
    final previousGrid = previous == null
        ? null
        : ExcludeSemantics(
            child: IgnorePointer(
              child: _monthGrid(
                context,
                previous,
                live: false,
                offered: _offeredIn(previous),
              ),
            ),
          );
    final monthGrid = _days(context, month);
    final calendar = Padding(
      padding: const EdgeInsets.only(top: _Metrics.top),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: layout.headerHeight,
            child: Row(
              children: [
                const SizedBox(width: _Metrics.titleButtonStart),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: DatePickerHeaderPart(
                          states: _header.title,
                          focusNode: _titleFocus,
                          interactions: _titlePress,
                          enabled: enabled,
                          label: years
                              ? loc.hideYearPickerLabel
                              : loc.showYearPickerLabel,
                          value: titleText,
                          liveRegion: true,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start:
                                  _Metrics.titleInset -
                                  _Metrics.titleButtonStart,
                              end: _Metrics.titleButtonEnd,
                            ),
                            child: SizedBox(
                              height: layout.headerHeight,
                              child: widget.titleBuilder(
                                context,
                                GlassDatePickerTitleDetails(
                                  text: titleText,
                                  showsYearPicker: years,
                                  chevronAngle: _chevronAngle,
                                  statesListenable: _header.title,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _faded(
                  _gridOpacity,
                  IgnorePointer(
                    ignoring: years,
                    child: ExcludeSemantics(
                      excluding: years,
                      child: ExcludeFocus(
                        excluding: years,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [arrow(next: false), arrow(next: true)],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: _Metrics.chevronEnd),
              ],
            ),
          ),
          Expanded(
            child: _faded(
              _gridOpacity,
              IgnorePointer(
                ignoring: years,
                child: ExcludeSemantics(
                  excluding: years,
                  child: ExcludeFocus(
                    excluding: years,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: _Metrics.weekdayTop),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: _Metrics.gridInset,
                          ),
                          child: SizedBox(
                            height: layout.weekdayHeight,
                            child: ExcludeSemantics(
                              child: Row(
                                children: [
                                  for (var i = 0; i < 7; i++)
                                    SizedBox(
                                      width: _Metrics.cell,
                                      child: widget.weekdayBuilder(
                                        context,
                                        _weekday(
                                          loc,
                                          (widget.firstDayOfWeek + i - 1) % 7 +
                                              1,
                                          narrow: layout == _Layout.accessible,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              _Metrics.gridInset - _Metrics.reach,
                              _Metrics.gridTop,
                              _Metrics.gridInset - _Metrics.reach,
                              0,
                            ),
                            child: InputRegion(
                              interactions: _gridDrag,
                              enabled: enabled && !years,
                              statesController: _pages,
                              child: _PageClip(
                                inset: layout.clipInset,
                                overhang: layout.clipOverhang,
                                // A page turn repaints the moving grids'
                                // offsets only, not the weekday row above;
                                // mounting or swapping a grid lays out only
                                // this area.
                                child: _ScopedRepaintBoundary(
                                  builder: (context, _) => ListenableBuilder(
                                    listenable: _pageTurning,
                                    builder: (context, _) => _daysReady
                                        ? _turning(
                                            rtl: rtl,
                                            previous: previous,
                                            previousGrid: previousGrid,
                                            month: month,
                                            monthGrid: monthGrid,
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    final wheels = widget.monthYearBuilder(
      context,
      GlassDatePickerMonthYearDetails(
        month: month,
        bounds: widget._bounds,
        onChanged: _pickMonth,
      ),
    );
    return MotionScope(
      motion: _motion,
      child: ControlGroup(
        focusNode: widget.focusNode,
        entry: years ? _titleFocus : _daysFocus,
        autofocus: widget.autofocus && enabled,
        enabled: enabled,
        statesController: widget.statesController,
        parts: _parts,
        states: _partStates,
        child: SizedBox.fromSize(
          size: DatePickerCalendarMotion.calendarSize,
          child: Stack(
            children: [
              Positioned.fill(child: calendar),
              PositionedDirectional(
                start: _Metrics.wheelsStart,
                top: _Metrics.wheelsTop,
                width: _Metrics.wheelsWidth,
                height: _Metrics.wheelsHeight,
                child: ListenableBuilder(
                  listenable: _yearsVisible,
                  builder: (context, child) {
                    if (!years && !_yearsVisible.value) {
                      return const SizedBox.shrink();
                    }
                    return IgnorePointer(
                      ignoring: !years,
                      child: ExcludeSemantics(
                        excluding: !years,
                        child: _faded(_wheelsOpacity, child!),
                      ),
                    );
                  },
                  child: wheels,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // What the parts show: the header's own states, the days' focus and
  // hover, and only the drag of the pages, whose region a pointer hovers
  // wherever it hovers a day.
  Set<WidgetState> _partStates() => {
    ..._header.title.value,
    ..._header.previous.value,
    ..._header.next.value,
    if (_pages.value.contains(WidgetState.dragged)) WidgetState.dragged,
    if (_zones.showsFocus) WidgetState.focused,
    if (_dayHovered) WidgetState.hovered,
  };

  bool get _dayHovered {
    final month = _month;
    for (var d = 1; d <= _daysIn(month); d++) {
      final day = DateTime(month.year, month.month, d);
      if (_zones.states(day).value.contains(WidgetState.hovered)) return true;
    }
    return false;
  }

  Widget _turning({
    required bool rtl,
    required DateTime? previous,
    required Widget? previousGrid,
    required DateTime month,
    required Widget monthGrid,
  }) {
    final turning = _pageTurning.value;
    double dir(DatePickerCalendarMotion m) =>
        m.pageDirection * (rtl ? -1.0 : 1.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (previousGrid != null && previous != null && turning)
          Positioned(
            key: ValueKey<DateTime>(previous),
            left: _Metrics.reach,
            top: 0,
            width: _Metrics.grid,
            child: MotionTransition(
              offset: _motion.select(
                (m) => Offset(-dir(m) * _Metrics.grid * m.page, 0),
              ),
              child: previousGrid,
            ),
          ),
        Positioned(
          key: ValueKey<DateTime>(month),
          left: 0,
          top: 0,
          width: _Metrics.grid + 2 * _Metrics.reach,
          child: MotionTransition(
            offset: _motion.select((m) {
              final q = m.page;
              return Offset(
                previousGrid != null && q < 1
                    ? dir(m) * _Metrics.grid * (1 - q)
                    : 0,
                0,
              );
            }),
            // The outer days' targets reach past the grid.
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: _Metrics.reach),
              child: monthGrid,
            ),
          ),
        ),
      ],
    );
  }
}
