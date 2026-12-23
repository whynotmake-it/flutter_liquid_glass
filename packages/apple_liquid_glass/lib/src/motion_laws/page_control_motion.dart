import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/painting.dart'
    show AxisDirection, axisDirectionIsReversed;
import 'package:meta/meta.dart';

/// The geometry and motion of iOS 27's `UIPageControl`.
///
/// Fidelity: a value from another source says so on itself.
///
/// Measured on the iOS 27.2 simulator: the geometry (page-control passport,
/// "Spec"). Measured: the interaction constants (page-control passport, "How
/// the interaction constants are used").
@internal
abstract final class PageControlTuning() {
  /// The box of one page's indicator at the default text size (Large).
  static const double indicatorSize = 9.67;

  /// How much narrower than its box a drawn dot is: 7.67 in 9.67.
  static const double dotInset = 2;

  /// How much taller than an indicator's box the control and its platter
  /// are: 25.67 at Large.
  static const double platterRise = 16;

  /// The gap between two indicators.
  static const double spacing = 8;

  /// The width of the current indicator while it shows a progress.
  static const double progressIndicatorWidth = 27.33;

  /// How far a timer's fill grows from one frame to the next, a pixel of an
  /// iPhone's screen, where iOS draws every frame: NEAR.
  static const double timerStep = 1 / 3;

  /// The padding between the dots and the platter's ends; none without a
  /// platter (`UIPageControl.BackgroundStyle.minimal`).
  static const double padding = 14;

  /// The spring an indicator's width changes on when the current page of
  /// a control showing progress changes.
  ///
  /// Fitted to the iOS 27.2 simulator (page-control passport, "Spec").
  static const widthSpring = Spring.response(0.398, dampingRatio: 0.927);

  /// The spring the finished progress fades out on.
  ///
  /// Fitted to the iOS 27.2 simulator (page-control passport, "Spec").
  static const fadeSpring = Spring.response(0.381, dampingRatio: 0.963);

  /// Seconds a touch rests on the control before its platter shows (and
  /// the dots take the platter's colors) under
  /// `GlassPageControlBackground.automatic`.
  ///
  /// Fitted to an iPhone 16 Pro (page-control passport, "Spec").
  static const double platterDelay = 0.193;

  /// The spring the platter fades in on, critically damped.
  ///
  /// Fitted to an iPhone 16 Pro (page-control passport, "Spec").
  static const platterInSpring = Spring.response(0.100);

  /// The spring the platter fades out on.
  ///
  /// Fitted to an iPhone 16 Pro (page-control passport, "Spec").
  static const platterOutSpring = Spring.response(0.100);

  /// Seconds between the lift of the touch and the platter's fade out.
  ///
  /// Fitted to an iPhone 16 Pro (page-control passport, "Spec").
  static const double platterOutDelay = 0.032;

  /// Seconds a finger rests on the control before it scrubs, moved or not:
  /// UIKit's scrub is a long press of this minimum duration with no limit on
  /// movement, and a finger lifted sooner taps.
  static const double scrubDelay = 0.15;

  /// Seconds a tap is remembered: a tap this soon after the last, within
  /// [spacing] of it, steps the same way whichever side of the current dot it
  /// lands on.
  static const double tapMemory = 0.75;

  /// The spring the shown page moves on, which the window of a control of more
  /// pages than it shows glides on (damping 1, response 0.15; with a progress
  /// the page moves on [widthSpring]).
  static const pageSpring = Spring.response(0.15);

  /// The spring a scrub walks on toward the end while the finger jogs past
  /// the first or last dot, the page stepping each time it crosses a dot's
  /// threshold (damping 1, response 0.392).
  ///
  /// Fitted to the iOS 27.2 simulator: a finger that jumps past the last dot
  /// from the third of five steps the page at 67 and 184 ms (page control
  /// passport, "Scrub tracking with step jumps"), where [pageSpring], the
  /// spring UIKit gives the shown page, would step at 26 and 70 ms. The 0.995
  /// projection UIKit retargets that spring with is not resolved.
  static const walkSpring = Spring.response(0.392);

  /// How far past the midpoint between two dots a scrubbing finger goes
  /// before the page changes, either way.
  ///
  /// Measured: 1 - 2 points, a frame of latency included (page-control
  /// passport, "Spec").
  static const double scrubHysteresis = 1.5;

  /// The most indicators a control shows: more pages scroll through a
  /// window of this many slots, 161.33 points wide with the platter at 12
  /// pages.
  ///
  /// Measured on the iOS 27.2 simulator (page-control passport, "Recheck: the
  /// 8-slot window").
  static const int windowSlots = 8;

  /// The scale of the indicator in the second and the outermost slot at an
  /// end of the window that more pages lie beyond.
  ///
  /// Measured on the iOS 27.2 simulator (page-control passport, "Recheck: the
  /// 8-slot window").
  static const double windowNearScale = 0.7588;
  static const double windowFarScale = 0.4461;
}

/// The motion of an iOS 27 page control's indicators.
///
/// Without a progress every dot is [indicatorSize] wide and a
/// page change is instant, as UIKit's is, but for the window of a control
/// of more pages than it shows, which glides on
/// [PageControlTuning.pageSpring]. With a progress the current indicator
/// is a capsule [PageControlTuning.progressIndicatorWidth] wide whose fill
/// shows the progress; when the page changes, the old capsule shrinks to a dot
/// and the new one grows on [PageControlTuning.widthSpring] while the old fill
/// fades out on [PageControlTuning.fadeSpring]. Times are seconds.
///
/// The platter and the old fill rest within [MotionRest.opacity] and the
/// widths within [MotionRest.length]: invisible, NEAR. A scrub stops at the
/// first and the last dot, where UIKit lets its scrub position run up to 20
/// points past them first, with no visible effect: NEAR. UIKit's flick of
/// more than 800 points a second is not followed: what it does is not
/// measured. A resting finger
/// holds nothing: its moves and lift arrive as stamped commands, and the
/// steps of a scrub's walk ([walksAt]) are reactions on its timeline. Each
/// pick goes to [onEvent] as the command or the reaction that makes it runs.
///
/// See also:
///
///  * [PageControlEvent], what it tells its host.
///  * [PageControlTuning], its geometry and springs.
///  * `GlassPageControl`, the widget that runs it.
final class PageControlMotion({
  required int count,
  required int page,
  var bool _showsProgress = false,

  /// Whether a finger resting on the control scrubs through the pages
  /// (UIKit's `allowsContinuousInteraction`); without, a touch only taps.
  var bool scrubs = true,
  var bool _platterless = false,

  /// Hears each page a touch picks.
  final void Function(PageControlEvent event)? onEvent,
  super.clock,
}) extends Motion {
  /// Creates a motion of [count] pages showing [page].
  this : _page = count > 0 ? page.clamp(0, count - 1) : 0 {
    _widths = [for (var i = 0; i < count; i++) _indicator(current: i == _page)];
    _windowStart = _windowFor(_page);
    _window.snap(now, _windowStart.toDouble());
  }

  MotionValue<double> _indicator({required bool current}) => own(
    MotionValue<double>(
      _restWidth(current, _showsProgress),
      spring: PageControlTuning.widthSpring,
      converter: MotionConverter.length,
    ),
  );

  // The first page in the window of a control of more pages than it shows,
  // and where the window stands as it glides there.
  int _windowStart = 0;
  late final _window = own(
    MotionValue<double>(
      0,
      restDistance: () => MotionRest.scale(_pitch),
    ),
  );

  bool get _windowed => count > PageControlTuning.windowSlots;

  // The window that keeps [page] among its full-size indicators, moved
  // from the current one as little as that takes, as UIKit's moves.
  int _windowFor(int page) {
    if (!_windowed) return 0;
    const slots = PageControlTuning.windowSlots;
    final last = count - slots;
    var start = _windowStart.clamp(0, last);
    final low = start > 0 ? start + 2 : start;
    final high = start < last ? start + slots - 3 : start + slots - 1;
    if (page < low) start = page - 2 <= 0 ? 0 : page - 2;
    if (page > high) start = math.min(page - (slots - 3), last);
    return start.clamp(0, last);
  }

  // A value of the layout as the window glides: between its values for
  // the two whole windows the gliding one lies between (UIKit lays the
  // window out again from the moving page each frame; how its edge
  // indicators scale in between is not read, so they scale linearly).
  double _gliding(double Function(int first) of) {
    if (!_windowed) return of(0);
    final last = count - PageControlTuning.windowSlots;
    final at = _window.valueAt(now).clamp(0.0, last.toDouble());
    final low = at.floor();
    final share = at - low;
    final from = of(low);
    return share == 0 ? from : from + (of(low + 1) - from) * share;
  }

  /// The scale an indicator draws at: 1, smaller in the window's slots
  /// next to pages beyond it, and 0 for a page outside it.
  double scaleOf(int index) => _gliding((first) => _scaleIn(index, first));

  double _scaleIn(int index, int first) {
    if (!_windowed) return 1;
    const slots = PageControlTuning.windowSlots;
    final slot = index - first;
    if (slot < 0 || slot >= slots) return 0;
    final before = first > 0;
    final after = first + slots < count;
    if (before && slot == 0 || after && slot == slots - 1) {
      return PageControlTuning.windowFarScale;
    }
    if (before && slot == 1 || after && slot == slots - 2) {
      return PageControlTuning.windowNearScale;
    }
    return 1;
  }

  // The indicators the control lays out: all of them, or its window's.
  (int, int) get _shown => _windowed
      ? (_windowStart, _windowStart + PageControlTuning.windowSlots)
      : (0, count);

  @override
  bool get needsFullFrameRate => !_timing || !_restsBesideTimer;

  bool get _restsBesideTimer =>
      !_scrubbing &&
      _window.restsAt(now) &&
      _platter.restsAt(now) &&
      _fade.restsAt(now) &&
      _widths.every((width) => width.restsAt(now));

  double _restWidth(bool current, bool progress) => current && progress
      ? PageControlTuning.progressIndicatorWidth
      : indicatorSize;

  /// The box of one page's indicator where footnotes are [footnote] points:
  /// 8.67 up to Medium, 9.67 at Large, 11 at Extra Large, 12 from Extra
  /// Extra Large on.
  ///
  /// Measured on the iOS 27.2 simulator.
  static double indicatorSizeFor(double footnote) => footnote < 12.5
      ? 8.67
      : footnote < 14
      ? 9.67
      : footnote < 16
      ? 11
      : 12;

  /// The box of one page's indicator, which the text size sets
  /// ([indicatorSizeFor]).
  double get indicatorSize => _indicatorSize;
  double _indicatorSize = PageControlTuning.indicatorSize;
  set indicatorSize(double value) {
    if (value == _indicatorSize) return;
    _indicatorSize = value;
    _restWidths();
    changed();
  }

  /// Whether the current indicator shows a progress: a capsule
  /// [PageControlTuning.progressIndicatorWidth] wide, its page changes on
  /// springs.
  ///
  /// A change puts every indicator at its width at once.
  bool get showsProgress => _showsProgress;
  set showsProgress(bool value) {
    if (value == _showsProgress) return;
    _showsProgress = value;
    _restWidths();
    _fading = -1;
    changed();
  }

  void _restWidths() {
    final t = now;
    for (var i = 0; i < count; i++) {
      _widths[i].snap(t, _restWidth(i == _page, _showsProgress));
    }
  }

  // The distance between two dot centers.
  double get _pitch => indicatorSize + PageControlTuning.spacing;

  /// Whether the control never shows its platter, and so drops the
  /// platter's padding and height: one page is a 9.67 point square.
  bool get platterless => _platterless;
  set platterless(bool value) {
    if (value == _platterless) return;
    _platterless = value;
    changed();
  }

  double get _padding => _platterless ? 0 : PageControlTuning.padding;

  int _page;
  late final List<MotionValue<double>> _widths;
  late final _platter = own(
    MotionValue<double>(
      0,
      spring: PageControlTuning.platterInSpring,
      converter: MotionConverter.opacity,
    ),
  );
  late final _fade = own(
    MotionValue<double>(
      0,
      spring: PageControlTuning.fadeSpring,
      converter: MotionConverter.opacity,
    ),
  );
  int _fading = -1;
  bool _touched = false;
  bool _precise = false;
  bool _scrubbing = false;
  double? _scrubsAt;
  double _lastX = 0;
  double _scrubOffset = 0;
  double _tapX = 0;
  double _tapAt = double.negativeInfinity;
  int _tapDirection = 0;
  static const _platterSlot = #platter;
  static const _scrubSlot = #scrub;
  static const _walkSlot = #walk;

  // Where a scrub shows the page, in pages from the first. It draws nothing,
  // so no frame needs to step it: the motion does not own it, and the steps
  // it makes are reactions at their own times.
  final _walk = MotionValue<double>(0, spring: PageControlTuning.walkSpring);
  bool _walking = false;
  double? _walksAt;

  late final _timer = own(
    MotionValue<double>(
      0,
      restDistance: () =>
          PageControlTuning.timerStep /
          PageControlTuning.progressIndicatorWidth,
    ),
  );
  double _timerDuration = 0;
  bool _timing = false;
  VoidCallback? _cancelTimerEnd;

  /// Called when a running timer reaches the end of the current page, at
  /// the time it does.
  void Function(double t)? onTimerEnd;

  /// How far a timer has run through the current page, 0 to 1: a linear
  /// course of the page's duration.
  ///
  /// Measured on the iOS 27.2 simulator (page-control-api passport, "The end
  /// of the last page, refusal, attached durations").
  double get timerProgress => _timer.valueAt(now).clamp(0.0, 1.0);

  /// Whether a timer runs through the pages.
  bool get isTiming => _timing;

  /// A page starts at time [t] for a timer: its progress goes back to 0,
  /// and it lasts [duration] seconds, running on if the timer runs.
  void startTimerPage(double t, double duration) {
    advance(t);
    _timerDuration = duration;
    _timer.snap(t, 0);
    if (_timing) _runTimer(t);
  }

  /// The timer runs on from where it stands at time [t]; a page already at
  /// its end ends again, at once.
  void resumeTimer(double t) {
    if (_timing) return;
    _timing = true;
    _runTimer(t);
  }

  /// The timer stops at time [t], its progress kept.
  void pauseTimer(double t) {
    if (!_timing) return;
    _timing = false;
    _cancelTimerEnd?.call();
    _cancelTimerEnd = null;
    advance(t);
    _timer.snap(t, _timer.valueAt(t));
  }

  void _runTimer(double t) {
    advance(t);
    final from = _timer.valueAt(t).clamp(0.0, 1.0);
    final left = (1 - from) * _timerDuration;
    _timer.animate(t, 1, animation: TimingCurve.linear(duration: left));
    _cancelTimerEnd?.call();
    _cancelTimerEnd = clock.schedule(t + left, (time) {
      _cancelTimerEnd = null;
      onTimerEnd?.call(time);
    });
  }

  /// The opacity of the platter under a touch, 0 to 1.
  double get platter => _platter.valueAt(now).clamp(0.0, 1.0);

  /// The number of pages.
  ///
  /// A new count keeps the indicators that stay, their springs running;
  /// those it adds rest at their width. The page clamps to the last, the
  /// window moves at once to the slots that keep the page in view, and a
  /// scrub goes on.
  int get count => _widths.length;
  set count(int value) {
    assert(value >= 0, 'count must not be negative');
    if (value == count) return;
    final t = now;
    while (_widths.length > value) {
      disown(_widths.removeLast());
    }
    while (_widths.length < value) {
      _widths.add(_indicator(current: _widths.length == _page));
    }
    if (_fading >= value) _fading = -1;
    final page = value > 0 ? _page.clamp(0, value - 1) : 0;
    if (page != _page) {
      _page = page;
      if (_showsProgress && value > 0) {
        _widths[page].retarget(t, PageControlTuning.progressIndicatorWidth);
      }
    }
    final start = _windowFor(_page);
    if (start != _windowStart) {
      _windowStart = start;
      _window.snap(t, start.toDouble());
    }
    if (_walking) {
      if ((_walk.valueAt(t) - _page).abs() > _reach) {
        _walk.snap(t, _page.toDouble());
      }
      _walk.retarget(t, _walk.target.clamp(0.0, _lastPage));
      _walkOn(t);
    }
    changed();
  }

  /// The current page.
  int get page => _page;

  /// Whether a finger is on the control.
  bool get isTouched => _touched;

  /// Whether a finger scrubs through the pages: it has rested
  /// [PageControlTuning.scrubDelay] on a control that [scrubs].
  bool get isScrubbing => _scrubbing;

  /// When the finger on the control starts to scrub, or null when it
  /// scrubs already or never will.
  double? get scrubsAt => _scrubsAt;

  /// When a scrub whose finger jogs past the first or last dot next steps
  /// the page, or null when it does not walk.
  double? get walksAt => _walksAt;

  /// A finger touched the control at [x], measured from the start of the
  /// dots; a [precise] pointer (a mouse or a trackpad) picks the indicator
  /// it lifts over, as UIKit's pointer touches do.
  void pointerDown(double t, double x, {bool precise = false}) {
    advance(t);
    if (count == 0) return;
    _touched = true;
    _precise = precise;
    _scrubbing = false;
    _lastX = x;
    changed();
    at(
      t + PageControlTuning.platterDelay,
      (s) => _platter.retarget(s, 1, spring: PageControlTuning.platterInSpring),
      slot: _platterSlot,
    );
    if (!scrubs) return;
    final due = t + PageControlTuning.scrubDelay;
    _scrubsAt = due;
    at(due, (s) {
      _scrubsAt = null;
      _scrubbing = true;
      _beginScrub(s);
      changed();
    }, slot: _scrubSlot);
  }

  // The scrub starts from the current page's dot whatever dot the finger rests
  // on: its position runs the finger's travel on from there, unless a precise
  // pointer takes the page to the dot under it first.
  void _beginScrub(double t) {
    final touched = _nearest(_lastX);
    if (_precise && touched != _page) {
      setPage(t, touched);
      onEvent?.call(PageControlPicked(touched, scrubbed: true));
    }
    _scrubOffset = center(_page) - center(touched);
    _walk.snap(t, _fingerAt(_lastX));
  }

  // Where the scrubbing finger at [x] stands, in pages from the first:
  // past the first or last dot it jogs, as UIKit's scrub position stops at
  // either end.
  double _positionAt(double x) =>
      _page + (x + _scrubOffset - center(_page)) / _pitch;

  double _fingerAt(double x) => _positionAt(x).clamp(0.0, _lastPage);

  double get _lastPage => math.max(0, count - 1).toDouble();

  // How far from a page's dot, in pages, the scrub goes before the page
  // changes.
  double get _reach => 0.5 + PageControlTuning.scrubHysteresis / _pitch;

  // The page a scrub at [at] reaches from the current one past each
  // threshold it crosses.
  int _reached(double at) {
    final ahead = at - _page;
    final reach = _reach;
    if (ahead > reach) return _page + (ahead - reach).floor() + 1;
    if (ahead < -reach) return _page - (-ahead - reach).floor() - 1;
    return _page;
  }

  int _nearest(double x) {
    final (first, end) = _shown;
    var nearest = first;
    for (var i = first + 1; i < end; i++) {
      if ((x - center(i)).abs() < (x - center(nearest)).abs()) nearest = i;
    }
    return nearest;
  }

  /// The finger moved to [x].
  ///
  /// Once it scrubs, its travel since the scrub began moves a position from the
  /// current page's dot, and the page follows the dot that position nears; the
  /// long press that starts the scrub picks nothing by itself (a finger resting
  /// on another page's dot keeps the page: recorded on an iPhone 16 Pro).
  ///
  /// Within the dots, a move that crosses a dot's threshold steps the page
  /// one dot toward the finger on that move, however many thresholds it
  /// crosses, as UIKit steps once per touch sample. Past the first or last
  /// dot, where the finger jogs, the page walks: it steps one dot at a time
  /// as a position running on [PageControlTuning.walkSpring] crosses each
  /// threshold, at the times [walksAt] gives, until it reaches the end
  /// (page control passport, scrub tracking with step jumps, iOS 27.2
  /// simulator).
  void pointerMove(double t, double x) {
    advance(t);
    _lastX = x;
    if (!_scrubbing || count == 0) return;
    final position = _positionAt(x);
    final at = position.clamp(0.0, _lastPage);
    if (position != at) {
      _walk.retarget(t, at);
      _walking = true;
      _walkOn(t);
      return;
    }
    _stopWalk();
    _walk.snap(t, at);
    final reached = _reached(at);
    if (reached == _page) return;
    final next = _page + (reached > _page ? 1 : -1);
    setPage(t, next);
    onEvent?.call(PageControlPicked(next, scrubbed: true));
  }

  void _stopWalk() {
    _walking = false;
    _walksAt = null;
    unschedule(_walkSlot);
  }

  void _walkOn(double t) {
    final due = _walking ? _exit(t) : null;
    if (due == null) {
      _stopWalk();
      return;
    }
    _walksAt = due;
    at(due, _step, slot: _walkSlot);
  }

  void _step(double t) {
    final next = _walk.valueAt(t) > _page ? _page + 1 : _page - 1;
    _show(t, next);
    onEvent?.call(PageControlPicked(next, scrubbed: true));
    _walkOn(t);
  }

  bool _leaves(double t) {
    final ahead = _walk.valueAt(t) - _page;
    final reach = _reach;
    return (ahead > reach && _page < count - 1) ||
        (ahead < -reach && _page > 0);
  }

  // The first time from [t] the walk leaves the current page's reach toward
  // a page there is, or null when it never does.
  double? _exit(double t) {
    if (_leaves(t)) return t;
    const step = 1 / 240;
    final end = math.max(t, _walk.restTime(1e-4) ?? t) + step;
    for (var a = t; a < end; a += step) {
      final b = a + step;
      if (!_leaves(b)) continue;
      var low = a;
      var high = b;
      while (high - low > 1e-6) {
        final mid = (low + high) / 2;
        if (_leaves(mid)) {
          high = mid;
        } else {
          low = mid;
        }
      }
      return high;
    }
    return null;
  }

  /// The finger lifted at [x].
  ///
  /// Unless it scrubbed, it taps: a step toward the side of the current page's
  /// dot it lifted on, or the way the last tap went when it lands within
  /// [PageControlTuning.spacing] of it within [PageControlTuning.tapMemory]; a
  /// toggle between two pages; or the indicator under a precise pointer.
  void pointerUp(double t, double x) {
    advance(t);
    final touched = _touched;
    final scrubbed = _scrubbing;
    _end(t);
    if (count == 0 || !touched || scrubbed) return;
    final next = _tapped(t, x);
    if (next != _page) {
      setPage(t, next);
      onEvent?.call(PageControlPicked(next, scrubbed: false));
    }
  }

  int _tapped(double t, double x) {
    if (_precise) {
      final (first, end) = _shown;
      for (var i = first; i < end; i++) {
        if ((x - center(i)).abs() <= _pitch / 2) return i;
      }
    }
    if (count == 2) return 1 - _page;
    final remembered =
        t - _tapAt <= PageControlTuning.tapMemory &&
        (x - _tapX).abs() <= PageControlTuning.spacing;
    final direction = remembered ? _tapDirection : (x > center(_page) ? 1 : -1);
    _tapX = x;
    _tapAt = t;
    _tapDirection = direction;
    return (_page + direction).clamp(0, count - 1);
  }

  /// The touch was cancelled.
  void pointerCancel(double t) {
    advance(t);
    _end(t);
  }

  void _end(double t) {
    _touched = false;
    _scrubbing = false;
    _scrubsAt = null;
    unschedule(_scrubSlot);
    _stopWalk();
    changed();
    _hidePlatter(t);
  }

  void _hidePlatter(double t) {
    at(
      t + PageControlTuning.platterOutDelay,
      (s) =>
          _platter.retarget(s, 0, spring: PageControlTuning.platterOutSpring),
      slot: _platterSlot,
    );
  }

  /// Shows [page] from time [t]; animated only while showing progress.
  ///
  /// A scrub that walks goes on from there to its finger.
  void setPage(double t, int page) {
    advance(t);
    _show(t, page);
    if (_walking) _walkOn(t);
  }

  void _show(double t, int page) {
    if (count == 0) return;
    final next = page.clamp(0, count - 1);
    if (next == _page) return;
    final previous = _page;
    _page = next;
    _windowStart = _windowFor(next);
    _window.retarget(
      t,
      _windowStart.toDouble(),
      spring: showsProgress
          ? PageControlTuning.widthSpring
          : PageControlTuning.pageSpring,
    );
    changed();
    if (!showsProgress) {
      for (var i = 0; i < count; i++) {
        _widths[i].snap(t, indicatorSize);
      }
      return;
    }
    _widths[previous].retarget(t, indicatorSize);
    _widths[next].retarget(t, PageControlTuning.progressIndicatorWidth);
    _fade.snap(t, 1);
    _fade.retarget(t, 0);
    _fading = previous;
  }

  /// The width of indicator [index].
  double width(int index) =>
      index >= 0 && index < count ? _widths[index].valueAt(now) : 0;

  /// The opacity of the fill of indicator [index]: 1 on the current page,
  /// fading on the page just left, 0 elsewhere.
  double fillOpacity(int index) {
    if (index == _page) return 1;
    if (index == _fading) return _fade.valueAt(now).clamp(0.0, 1.0);
    return 0;
  }

  /// The width of all indicators and the gaps between them.
  double get contentWidth {
    if (count == 0) return 0;
    final (first, end) = _shown;
    var w = PageControlTuning.spacing * (end - first - 1);
    for (var i = first; i < end; i++) {
      w += width(i);
    }
    return w;
  }

  /// The size at rest of a control of [count] pages without a progress,
  /// on a platter, its indicators [indicatorSize] each
  /// (`sizeForNumberOfPages`).
  static Size sizeFor(
    int count, {
    double indicatorSize = PageControlTuning.indicatorSize,
  }) {
    final shown = math.min(count, PageControlTuning.windowSlots);
    return Size(
      count <= 0
          ? 0
          : 2 * PageControlTuning.padding +
                shown * indicatorSize +
                (shown - 1) * PageControlTuning.spacing,
      indicatorSize + PageControlTuning.platterRise,
    );
  }

  /// The size of the control: the dots between the platter's paddings,
  /// [PageControlTuning.platterRise] taller than an indicator, or the dots
  /// alone when [platterless].
  Size get size => Size(
    contentWidth + 2 * _padding,
    _platterless
        ? indicatorSize
        : indicatorSize + PageControlTuning.platterRise,
  );

  /// Each page's indicator box in the control's box, laid along its width:
  /// a dot tall and as wide as the indicator less the dot's inset, centered
  /// across; mirrored when [direction] runs from the far end (left or up).
  List<Rect> indicatorRects({required AxisDirection direction}) {
    final dot = indicatorSize - PageControlTuning.dotInset;
    const inset = PageControlTuning.dotInset / 2;
    final box = size;
    final rects = <Rect>[];
    for (var i = 0; i < count; i++) {
      final w = width(i);
      final scale = scaleOf(i);
      var cx = _padding + center(i);
      if (axisDirectionIsReversed(direction)) cx = box.width - cx;
      rects.add(
        Rect.fromCenter(
          center: Offset(cx, box.height / 2),
          width: (w - 2 * inset) * scale,
          height: dot * scale,
        ),
      );
    }
    return rects;
  }

  /// The position along the dots, from their start, of a touch at [x] along
  /// the control's box; a [direction] that runs from the far end (left or
  /// up) counts from that end.
  double contentX(double x, {required AxisDirection direction}) =>
      (axisDirectionIsReversed(direction) ? size.width - x : x) - _padding;

  /// The center of indicator [index] from the start of the dots; a page
  /// outside the window stands at the window's end nearest it.
  double center(int index) {
    if (index < 0 || index >= count) return 0;
    return _gliding((first) => _centerIn(index, first));
  }

  double _centerIn(int index, int first) {
    final end = _windowed ? first + PageControlTuning.windowSlots : count;
    final at = index.clamp(first, end - 1);
    var x = 0.0;
    for (var i = first; i < at; i++) {
      x += width(i) + PageControlTuning.spacing;
    }
    return x + width(at) / 2;
  }
}

/// What a [PageControlMotion] tells its host.
///
/// See also:
///
///  * [PageControlMotion], which raises them.
sealed class const PageControlEvent();

/// A touch picked [page]: a tap on either half, or a scrubbing finger
/// ([scrubbed]) that moved the control to another page.
final class const PageControlPicked(
  /// The page picked.
  final int page, {

  /// Whether a scrubbing finger picked it.
  required final bool scrubbed,
}) extends PageControlEvent {
  /// Creates the event.
  this;
}
