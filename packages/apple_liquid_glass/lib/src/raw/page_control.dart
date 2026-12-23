import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// When a page control shows the platter behind its dots.
///
/// UIKit: `UIPageControl.BackgroundStyle`.
enum GlassPageControlBackground() {
  /// Only while the user interacts with the control.
  automatic,

  /// Always.
  prominent,

  /// Never; the control drops the platter's padding and height, so one page is
  /// a 9.67 point square.
  ///
  /// Measured on the iOS 27.2 simulator (page control passport, "Recheck").
  minimal,
}

/// Builds a page control from [details]; it runs again when the control's
/// states or progress change, never while it moves.
typedef GlassPageControlBuilder = Widget Function(
  BuildContext context,
  GlassPageControlDetails details,
);

/// What a [GlassPageControlBuilder] builds a page control from.
///
/// See also:
///
///  * [RawGlassPageControl], which describes its look with these.
///  * `GlassPageControlIndicators`, the iOS indicators a builder may keep.
@immutable
final class const GlassPageControlDetails({
  /// Where the indicators sit and how they show, as the control moves.
  required final MotionSelection<GlassPageControlPose> pose,

  /// How far the current page has progressed, 0 to 1, or null for plain dots.
  ///
  /// Under a [GlassPageControlTimer] it is where the timer stood when the look
  /// was built; the pose's [GlassPageControlPose.progress] moves with the
  /// timer.
  required final double? progress,

  /// The states the control is in: [WidgetState.disabled] while it ignores
  /// input, and what its input region writes (pressed, hovered, focused).
  required final Set<WidgetState> states,

  /// The control's states as they change, or null for a look that shows
  /// neither focus nor hover: a builder hands it to the `GlassSurface` of
  /// the platter, whose renderer then draws the focus ring and the hover
  /// response.
  final ValueListenable<Set<WidgetState>>? statesListenable,
}) {
  /// Describes a page control.
  this;
}

/// A page control's indicators at one moment, in the control's box.
///
/// See also:
///
///  * [GlassPageControlDetails], which carries it as the control moves.
///  * [PageControlMotion], which moves the indicators.
@immutable
final class const GlassPageControlPose({
  /// Each page's indicator box, a dot across and as long as the indicator
  /// along [direction], in which a look draws a capsule.
  required final List<Rect> indicators,

  /// How far each indicator's fill shows, 0 to 1: 1 on the current page, fading
  /// on the page just left, 0 elsewhere.
  ///
  /// A look draws the fill only while the control shows a progress.
  required final List<double> fills,

  /// How far the platter behind the indicators shows, 0 to 1.
  required final double platter,

  /// The page the indicators show as current.
  required final int page,

  /// The way the pages run from the first: [AxisDirection.right] across the
  /// control, [AxisDirection.left] in right-to-left, and [AxisDirection.down]
  /// or [AxisDirection.up] on a vertical control.
  ///
  /// A progress fills an indicator this way.
  final AxisDirection direction = AxisDirection.right,

  /// How far a [GlassPageControlTimer] has run through the current page,
  /// 0 to 1, as it moves; null without a timer, where the look's progress is
  /// [GlassPageControlDetails.progress].
  ///
  /// It changes as often as a fill along the current indicator shows a step,
  /// not in every frame.
  final double? progress,
}) {
  /// Describes the indicators.
  this;

  factory GlassPageControlPose._of(
    PageControlMotion motion, {
    required GlassPageControlBackground background,
    required AxisDirection direction,
    required double? progress,
  }) {
    final rects = motion.indicatorRects(direction: direction);
    final vertical = axisDirectionToAxis(direction) == Axis.vertical;
    return GlassPageControlPose(
      direction: direction,
      progress: progress,
      indicators: vertical
          ? [
              for (final r in rects)
                Rect.fromLTWH(r.top, r.left, r.height, r.width),
            ]
          : rects,
      fills: [for (var i = 0; i < motion.count; i++) motion.fillOpacity(i)],
      platter: switch (background) {
        GlassPageControlBackground.prominent => 1,
        GlassPageControlBackground.minimal => 0,
        GlassPageControlBackground.automatic => motion.platter,
      },
      page: motion.page,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassPageControlPose &&
      other.platter == platter &&
      other.page == page &&
      other.direction == direction &&
      other.progress == progress &&
      listEquals(other.indicators, indicators) &&
      listEquals(other.fills, fills);

  @override
  int get hashCode => Object.hash(
    platter,
    page,
    direction,
    progress,
    Object.hashAll(indicators),
    Object.hashAll(fills),
  );

  @override
  String toString() =>
      'GlassPageControlPose(indicators: $indicators, fills: $fills, '
      'platter: $platter, page: $page, direction: $direction, '
      'progress: $progress)';
}

/// Turns a page control's pages on a timer, a stories-style progress.
///
/// UIKit: `UIPageControlTimerProgress`. SwiftUI: none. Flutter: none.
///
/// Pass it to a [RawGlassPageControl], or a `GlassPageControl`, as `timer`.
/// While [isRunning] the current indicator fills over [duration], and at
/// its end the control calls `onChanged` with the next page, whose
/// indicator starts empty. A page set otherwise, by the app or a tap,
/// starts empty too. Past the last page the timer goes on from the first
/// with [resetsToInitialPageAfterEnd], and otherwise stops there, full.
/// [shouldAdvanceToPage] may refuse a page: the timer then stops where it
/// is, and [resume] asks again.
///
/// A timer starts paused, as UIKit's does: [resume] runs it. It tells its
/// listeners when it starts or stops running, not as it fills; [progress]
/// reads how far it is. As Flutter's `MenuController`, a timer follows the
/// newest control that takes it, and a control lets it go only while it
/// still holds it, so a control swapped for another hands it over.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the timing, pausing, the
/// refusal, the loop and a [duration] changed while it runs, the running page
/// keeping the duration it started with (page control API passport, "The end of
/// the last page, refusal, attached durations" and "Changing durations on a
/// running timer, resuming after a refusal"). UIKit's per-page
/// `setDuration(_:forPage:)` had no effect in 27.2 and is left out.
///
/// See also:
///
///  * [RawGlassPageControl.timer], which runs one.
///  * `GlassPageControl`, which takes one as `timer`.
class GlassPageControlTimer({
  /// Seconds a page lasts; a page that starts takes it, the one running
  /// keeps its own.
  required var double duration,

  /// Whether the timer goes on from the first page after the last.
  var bool resetsToInitialPageAfterEnd = false,

  /// Asked with the next page as the current one ends; false stops the
  /// timer on the current page, full.
  var bool Function(int page)? shouldAdvanceToPage,
}) extends ChangeNotifier {
  /// Creates a paused timer that gives each page [duration] seconds.
  this;

  _RawGlassPageControlState? _control;
  bool _running = false;

  /// Whether the timer runs.
  bool get isRunning => _running;

  /// How far the current page has run, 0 to 1; 0 with no control.
  double get progress => _control?._motion.timerProgress ?? 0;

  /// Runs the timer on from where it stands.
  void resume() {
    if (_running) return;
    _running = true;
    _control?._resumeTimer();
    notifyListeners();
  }

  /// Stops the timer, keeping its progress.
  void pause() {
    if (!_running) return;
    _running = false;
    _control?._pauseTimer();
    notifyListeners();
  }

  void _stopped() => notifyListeners();

  void _attach(_RawGlassPageControlState control) {
    final held = _control;
    _control = control;
    if (held != null && !identical(held, control)) held._loseTimer();
  }

  void _detach(_RawGlassPageControlState control) {
    if (identical(_control, control)) _control = null;
  }
}

/// A page control with the measured motion of iOS 27's `UIPageControl` and
/// no look of its own: [builder] decides how it looks.
///
/// UIKit: `UIPageControl`. SwiftUI: the page style of a `TabView`.
/// Flutter: none.
///
/// It has an indicator for each of [count] pages. A tap moves a page toward the
/// side of the current page's indicator it lands on, on the lift; with two
/// pages it toggles, and a mouse picks the indicator under it. A finger that
/// rests 0.15 s scrubs, moved or not: from then on it picks the indicator it
/// nears and plays a selection haptic each time it changes the page, one page
/// at a time, walking there on a spring when the finger jumps further; a
/// `MotionHapticScope` turns that off. A finger takes it within a 44 point tall
/// area around its box, 25.67 points tall with the platter's padding around the
/// dots and 9.67 under [GlassPageControlBackground.minimal], where its parent
/// leaves that room. With [progress] the current indicator widens into a
/// capsule (`UIPageControlProgress`), and a page change grows and shrinks the
/// capsules on the measured springs. The platter shows per [backgroundStyle],
/// fading in after a touch rests 0.193 s. The value commands of the arrow keys
/// (mirrored in right-to-left), Home and End, and the accessibility increase
/// and decrease step through the pages or go to the first and last; it has no
/// larger step, so Page Up and Page Down do nothing, and neither do Space and
/// Enter, as on Flutter's `Slider`. In a right-to-left context the pages run
/// from the right; [direction] runs them another way, down or up a vertical
/// control as UIKit's `direction` does, where the arrow keys still step as on a
/// horizontal control (up, and right or left with the reading direction, for
/// the next page).
///
/// Fidelity. Measured: the scrub after 0.15 s at rest (page control passport,
/// "How the interaction constants are used"). Fitted to the iOS 27.2 simulator:
/// the spring a jump walks on, which steps a jump of two pages at 67 and 184 ms
/// (page control passport, "Scrub tracking with step jumps"); a walk ends with
/// the touch. Measured on the iOS 27.2 simulator: the heights of 25.67 and 9.67
/// points (page control passport, "Recheck"). Fitted to an iPhone 16 Pro's 120
/// Hz frames: the platter fading in 0.193 s into a touch (page control
/// passport, "Spec").
///
/// See also:
///
///  * `GlassPageControl`, the iOS page control built on it.
///  * `GlassPageControlStyle`, the look of that control.
///  * [PageControlMotion], how its indicators move.
///  * [GlassPageControlTimer], which turns its pages.
class const RawGlassPageControl({
  /// The number of pages.
  required final int count,

  /// The current page.
  required final int page,

  /// Called with the page the user picks; null disables the control.
  ///
  /// A control whose [page] does not follow returns to it.
  required final ValueChanged<int>? onChanged,

  /// Builds the control's look.
  required final GlassPageControlBuilder builder,

  /// How far the current page has progressed, 0 to 1, or null for plain
  /// indicators.
  final double? progress,

  /// Turns the pages on a timer and shows how far it has run through the
  /// current page, which moves [GlassPageControlPose.progress]; null for no
  /// timer.
  ///
  /// The look `GlassPageControl` draws shows the timer's progress, not
  /// [progress], where both are given.
  final GlassPageControlTimer? timer,

  /// When the platter shows.
  final GlassPageControlBackground backgroundStyle =
      GlassPageControlBackground.automatic,

  /// The way the pages run from the first, or null for the reading direction:
  /// [AxisDirection.down] and [AxisDirection.up] stand the control on end,
  /// 25.67 points wide, and [AxisDirection.right] and [AxisDirection.left] run
  /// it across whatever the reading direction.
  ///
  /// Measured on the iOS 27.2 simulator (page control API passport, "Vertical
  /// layout in a tall frame").
  final AxisDirection? direction,

  /// Whether a finger that rests 0.15 s on the control scrubs through the
  /// pages, moved or not, as UIKit's long press does; without, a touch only
  /// taps, a page back or forward at its release.
  ///
  /// Measured (page control passport, "How the interaction constants are
  /// used").
  final bool allowsContinuousInteraction = true,

  /// What accessibility reads for the control.
  final String? semanticLabel,

  /// Formats the adjustable value from a one-based page and the page count;
  /// null reads [GlassLocalizations.pageValue].
  ///
  /// An empty control has no value.
  final String Function(int page, int count)? semanticFormatterCallback,

  /// Where the control publishes its states, or null for its own.
  ///
  /// The control writes disabled and the states its input keeps; a state an
  /// app puts there, such as selected or error, stays. UIKit's
  /// `interactionState` reads off it: pressed while a finger holds the control
  /// (`.discrete`), dragged too while it scrubs (`.continuous`).
  final WidgetStatesController? statesController,

  /// The control's focus node, or null for its own.
  final FocusNode? focusNode,

  /// Whether the control takes focus when it first appears.
  final bool autofocus = false,
  super.key,
}) extends StatefulWidget {
  /// Creates a page control of [count] pages showing [page].
  this;

  /// The way the pages run where the reading direction is [textDirection]:
  /// [direction], or else the reading direction's.
  AxisDirection directionIn(TextDirection? textDirection) =>
      direction ??
      (textDirection == TextDirection.rtl
          ? AxisDirection.left
          : AxisDirection.right);

  @override
  State<RawGlassPageControl> createState() => _RawGlassPageControlState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('count', count))
      ..add(IntProperty('page', page))
      ..add(ObjectFlagProperty<ValueChanged<int>>.has('onChanged', onChanged))
      ..add(DoubleProperty('progress', progress, defaultValue: null))
      ..add(
        DiagnosticsProperty<GlassPageControlTimer>(
          'timer',
          timer,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<GlassPageControlBackground>(
          'backgroundStyle',
          backgroundStyle,
          defaultValue: GlassPageControlBackground.automatic,
        ),
      )
      ..add(
        EnumProperty<AxisDirection>('direction', direction, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'allowsContinuousInteraction',
          allowsContinuousInteraction,
          defaultValue: true,
        ),
      )
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null))
      ..add(
        ObjectFlagProperty<String Function(int page, int count)>.has(
          'semanticFormatterCallback',
          semanticFormatterCallback,
        ),
      )
      ..add(
        DiagnosticsProperty<WidgetStatesController>(
          'statesController',
          statesController,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<FocusNode>(
          'focusNode',
          focusNode,
          defaultValue: null,
        ),
      )
      ..add(FlagProperty('autofocus', value: autofocus, ifTrue: 'autofocus'));
  }
}

class _RawGlassPageControlState()
    extends State<RawGlassPageControl>
    with
        ControlStates<RawGlassPageControl>,
        ControlledValue<RawGlassPageControl> {
  late final PageControlMotion _motion = PageControlMotion(
    count: _count,
    page: _page,
    showsProgress: _showsProgress(widget),
    scrubs: widget.allowsContinuousInteraction,
    platterless: _platterless,
    onEvent: _deliver,
    clock: MotionClockScope.of(context),
  )..onTimerEnd = _timerEnded;
  GlassPageControlTimer? _timer;
  AxisDirection _direction = AxisDirection.right;
  late MotionSelection<GlassPageControlPose> _pose = _poseOf();
  late final MotionSelection<bool> _touched = _motion.select(
    (motion) => motion.isTouched,
  );
  late final _PageControlInput _input = _PageControlInput(this);
  late final List<Interaction> _interactions = [_input];

  int get _count => math.max(0, widget.count);

  int get _page => _count == 0 ? 0 : widget.page.clamp(0, _count - 1);

  static bool _showsProgress(RawGlassPageControl widget) =>
      widget.progress != null || widget.timer != null;

  @override
  void dispose() {
    _timer?._detach(this);
    _motion.pauseTimer(_motion.clock.now);
    super.dispose();
  }

  // Takes the widget's timer, starting the current page for it.
  void _takeTimer() {
    final timer = widget.timer;
    final now = _motion.clock.now;
    if (!identical(timer, _timer)) {
      _timer?._detach(this);
      _timer = timer?.._attach(this);
    }
    _motion.pauseTimer(now);
    if (timer == null) return;
    _motion.startTimerPage(now, timer.duration);
    if (timer.isRunning) _motion.resumeTimer(now);
  }

  // Another control took the timer: this one stops running it.
  void _loseTimer() {
    _timer = null;
    _motion.pauseTimer(_motion.clock.now);
  }

  void _resumeTimer() => _motion.resumeTimer(_motion.clock.now);

  void _pauseTimer() => _motion.pauseTimer(_motion.clock.now);

  void _timerEnded(double t) {
    final timer = _timer;
    if (timer == null) return;
    var next = _page + 1;
    if (next >= _count) {
      if (!timer.resetsToInitialPageAfterEnd) return _stopTimer(timer, t);
      next = 0;
    }
    if (timer.shouldAdvanceToPage?.call(next) == false) {
      return _stopTimer(timer, t);
    }
    _motion.startTimerPage(t, timer.duration);
    notifyChanged(() {
      if (next != _page) widget.onChanged?.call(next);
    });
  }

  void _stopTimer(GlassPageControlTimer timer, double t) {
    _motion.pauseTimer(t);
    timer._running = false;
    runOutsideBuild(timer._stopped);
  }

  bool get _platterless =>
      widget.backgroundStyle == GlassPageControlBackground.minimal;

  MotionSelection<GlassPageControlPose> _poseOf() {
    final background = widget.backgroundStyle;
    final direction = _direction;
    final timed = widget.timer != null;
    return _motion.select(
      (m) => GlassPageControlPose._of(
        m,
        background: background,
        direction: direction,
        progress: timed ? m.timerProgress : null,
      ),
    );
  }

  bool get _vertical => axisDirectionToAxis(_direction) == Axis.vertical;

  AxisDirection _directionIn(BuildContext context) =>
      widget.directionIn(Directionality.maybeOf(context));

  @override
  WidgetStatesController? get statesController => widget.statesController;

  @override
  MotionClock get valueClock => _motion.clock;

  @override
  ValueListenable<bool> get userDriving => _touched;

  @override
  void syncFromWidget() {
    final page = _page;
    if (page == _motion.page) return;
    _motion.setPage(_motion.clock.now, page);
    if (_timer case final timer?) {
      _motion.startTimerPage(_motion.clock.now, timer.duration);
    }
  }

  bool get enabled => widget.onChanged != null && _count > 0;

  @override
  void didUpdateWidget(RawGlassPageControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    _motion
      ..advance(_motion.clock.now)
      ..count = _count
      ..showsProgress = _showsProgress(widget)
      ..scrubs = widget.allowsContinuousInteraction;
    if (!identical(widget.timer, oldWidget.timer)) _takeTimer();
    if ((widget.timer == null) != (oldWidget.timer == null)) {
      _pose = _poseOf();
    }
    if (widget.backgroundStyle != oldWidget.backgroundStyle) {
      _motion.platterless = _platterless;
      _pose = _poseOf();
    }
    _follow(_directionIn(context));
  }

  void _follow(AxisDirection direction) {
    if (direction == _direction) return;
    _direction = direction;
    _pose = _poseOf();
  }

  void _deliver(PageControlEvent event) {
    switch (event) {
      case PageControlPicked(:final page, :final scrubbed):
        if (scrubbed) _input.feel(page);
        notifyChanged(() {
          if (page != _page) widget.onChanged?.call(page);
        });
    }
  }

  static MotionHaptic? _feedback(InteractionEvent event) =>
      event is ScrubChangeEvent ? MotionHaptic.selection : null;

  void _command(ValueCommand command) {
    if (!enabled) return;
    final next = switch (command) {
      ValueCommand.increase => _page + 1,
      ValueCommand.decrease => _page - 1,
      ValueCommand.toMinimum => 0,
      ValueCommand.toMaximum => _count - 1,
      ValueCommand.increaseLarge || ValueCommand.decreaseLarge => _page,
    }.clamp(0, _count - 1);
    if (next != _page) widget.onChanged?.call(next);
  }

  Size get _size => _vertical ? _motion.size.flipped : _motion.size;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow(_directionIn(context));
    _scaleIndicator();
    if (!_tookTimer) {
      _tookTimer = true;
      _takeTimer();
    }
  }

  void _scaleIndicator() {
    _motion.indicatorSize = PageControlMotion.indicatorSizeFor(
      GlassTextRole.footnote.sizeFor(GlassTextScale.of(context).scaler),
    );
  }

  bool _tookTimer = false;

  @override
  Widget buildControl(BuildContext context) {
    final count = _count;
    final page = _page;
    final strings = GlassLocalizations.of(context);
    String value(int page) =>
        widget.semanticFormatterCallback?.call(page, count) ??
        strings.pageValue(page, count);
    return InputRegion(
      interactions: _interactions,
      enabled: enabled,
      statesController: widgetStates,
      feedback: _feedback,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      semantics: SemanticsProperties(
        label: widget.semanticLabel,
        value: count == 0 ? null : value(page + 1),
        increasedValue: count == 0 ? null : value(math.min(page + 2, count)),
        decreasedValue: count == 0 ? null : value(math.max(page, 1)),
      ),
      reach: glassTargetReach,
      child: SizedBox.fromSize(
        size: _size,
        // Its layer keeps a timer's fill out of the page's picture, which
        // glass may be reading.
        child: VisibleTickerMode(
          child: MotionScope(
            motion: _motion,
            child: withStates(
              (context, states) => widget.builder(
                context,
                GlassPageControlDetails(
                  pose: _pose,
                  progress:
                      widget.progress ??
                      (_timer == null ? null : _motion.timerProgress),
                  states: states,
                  statesListenable: widgetStates,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A page control's touch: taps and scrubs anywhere on it, held against a
/// scroll. A scrub onto another page reaches the region as a
/// [ScrubChangeEvent], for its haptic, at the time it changes the page: a
/// walk's steps come due with no pointer event.
final class _PageControlInput(final _RawGlassPageControlState state)
    extends Interaction {
  this : super(role: InteractionRole.control);

  bool _touching = false;
  final List<InteractionEvent> _felt = [];

  @override
  bool get pressed => _touching;

  @override
  bool get dragged => _touching && state._motion.isScrubbing;

  @override
  double? get nextDue {
    if (_felt.isNotEmpty) return _felt.first.time;
    if (!_touching) return null;
    final motion = state._motion;
    return motion.scrubsAt ?? motion.walksAt;
  }

  @override
  InteractionUpdate advance(double time) {
    state._motion.advance(time);
    return _withFelt(InteractionUpdate.none);
  }

  @override
  Set<InputKind> get takes => const {InputKind.pointer, InputKind.adjustment};

  void feel(int page) => _felt.add(
    ScrubChangeEvent(time: state._motion.now),
  );

  double _x(Offset position) => state._motion.contentX(
    state._vertical ? position.dy : position.dx,
    direction: state._direction,
  );

  @override
  InteractionUpdate handle(InteractionInput input) => _withFelt(_handle(input));

  InteractionUpdate _withFelt(InteractionUpdate update) {
    if (_felt.isEmpty) return update;
    final events = [...update.events, ..._felt];
    _felt.clear();
    return InteractionUpdate(
      verdict: update.verdict,
      fails: update.fails,
      events: events,
    );
  }

  InteractionUpdate _handle(InteractionInput input) {
    final motion = state._motion;
    switch (input) {
      case AdjustInput(:final command):
        state._command(command);
      case PointerDownInput() when accepts(input):
        _touching = true;
        motion.pointerDown(
          input.time,
          _x(input.position),
          precise:
              input.kind == PointerDeviceKind.mouse ||
              input.kind == PointerDeviceKind.trackpad,
        );
        return const InteractionUpdate(verdict: .claimed);
      case PointerMoveInput():
        motion.pointerMove(input.time, _x(input.position));
      case PointerUpInput():
        _touching = false;
        motion.pointerUp(input.time, _x(input.position));
        return const InteractionUpdate(verdict: .recognized);
      case PointerCancelInput():
        _touching = false;
        motion.pointerCancel(input.time);
        return const InteractionUpdate(fails: true);
      default:
    }
    return InteractionUpdate.none;
  }
}
