import 'dart:async';
import 'dart:developer' show Timeline;
import 'dart:math' as math;

import 'package:apple_liquid_glass/src/motion/animation/frame_time.dart';
import 'package:apple_liquid_glass/src/motion/animation/pointer_clock_stub.dart'
    if (dart.library.ffi) 'package:apple_liquid_glass/src/motion/animation/pointer_clock_io.dart';
import 'package:apple_liquid_glass/src/motion/animation/timeline.dart';
import 'package:apple_liquid_glass/src/motion/animation/transaction.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// A value the clock steps and publishes while it moves and something
/// listens to it.
@internal
abstract interface class MotionStepped() {
  /// Moves to [time] in the step phase; returns whether it needs another
  /// frame.
  bool stepTo(double time);

  /// The time before which it does not move, or null when it moves now.
  double? get wakeTime;

  /// Tells its render followers where it is, and its other followers too
  /// when [widgets]: in the resolve phase only render followers hear.
  void publish({required bool widgets});

  /// Whether it has followers that are not render followers.
  bool get hasWidgetFollowers;
}

/// A value derived from others and recomputed after the values publish.
@internal
abstract interface class MotionDerived() {
  /// Recomputes and tells its render followers when the result changed,
  /// and its other followers too when [widgets].
  void recompute({required bool widgets});

  /// Whether it has followers that are not render followers.
  bool get hasWidgetFollowers;
}

/// Runs [body], reporting what it throws as the error of [context] in
/// apple_liquid_glass, as `ChangeNotifier` does for its listeners, so one
/// failing listener does not stop the frame.
@internal
void guardMotion(VoidCallback body, String context) {
  try {
    body();
  } on Object catch (exception, stack) {
    reportMotionError(exception, stack, context);
  }
}

/// Reports [exception], thrown at [stack], as the error of [context] in
/// apple_liquid_glass.
@internal
void reportMotionError(Object exception, StackTrace stack, String context) =>
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: exception,
        stack: stack,
        library: 'apple_liquid_glass',
        context: ErrorDescription(context),
      ),
    );

/// Owns motion time and the frame: the one ordered step in which every
/// value of the app advances.
///
/// A frame runs in phases: scheduled actions (each at its own time), the
/// step (values and motions advance to the frame's time, running their due
/// reactions and delayed changes, and are declared at rest once they
/// rest), then publish (values tell their followers, derived values
/// recompute once each), all before build; then, after layout, resolve
/// (layouts place what they just laid out, and the values that change
/// tell their render followers before paint). Every read in a frame
/// answers at one time, and a value commanded while the frame runs, by a
/// step, a listener or a layout in resolve, joins that frame.
///
/// Times are seconds on one monotonic timeline. Every operation of a
/// `MotionValue` also has a form with an explicit time; a clock supplies
/// [now] for the ambient forms (`MotionValue.target`, `MotionValue.value`).
///
/// UIKit: Core Animation's media time (`CACurrentMediaTime`) with a
/// `CADisplayLink`. Flutter: `SchedulerBinding`'s frame callbacks and the
/// tickers they drive.
///
/// See also:
///
///  * [ManualMotionClock], a clock that moves only when told to.
///  * `MotionClockScope`, which gives a subtree its clock.
///  * [SchedulerBinding], whose frames the default clock rides.
sealed class MotionClock() {
  static MotionClock? _instance;

  /// The clock values use when none is given: the binding's frame clock,
  /// shared by every view, as Flutter frames all views in one pass.
  static MotionClock get instance => _instance ??= _BindingClock();

  /// Replaces [instance], for tests.
  ///
  /// A replaced frame clock gives `PlatformDispatcher.onDrawFrame` back;
  /// what it already moves still steps.
  static set instance(MotionClock clock) {
    if (_instance case final _BindingClock replaced
        when !identical(replaced, clock)) {
      _BindingClock._unwrapDraw();
    }
    _instance = clock;
  }

  /// Replaces the engine clock the frame clock compares frame and input
  /// time stamps with in debug builds, for tests that drive it like a
  /// device's.
  static Duration Function()? debugEngineNow;

  /// Replaces how far the engine clock runs ahead of pointer time stamps
  /// in debug builds.
  static Duration Function()? debugPointerClockOffset;

  /// Drops [instance] in debug builds, so the next read creates a fresh
  /// frame clock: for tests.
  static void debugReset() {
    if (!kDebugMode) return;
    final clock = _instance;
    if (clock is _BindingClock) clock._stop();
    _BindingClock._unwrapDraw();
    _instance = null;
    clearLayoutTransaction();
  }

  /// Whether nothing moves or waits on the clock: no value it publishes is
  /// on its way or waits out a delay, and no action is scheduled on it.
  ///
  /// A test checks it to tell a tree keeps its motion off a clock, such as
  /// [instance] under a `MotionClockScope`.
  bool get isIdle => isSettled && _timeline.isEmpty;

  /// Whether every value the clock publishes rests: none is on its way or
  /// waits out a delay. An action scheduled for later ([schedule]), such as
  /// the end of a toast's stay, does not count.
  ///
  /// A test waits for it before it takes the motion for settled.
  bool get isSettled => _stepped.isEmpty && !_owesPublish;

  bool get _owesPublish =>
      _dirty.isNotEmpty || _owed.isNotEmpty || _owedDerived.isNotEmpty;

  final MotionTimeline _timeline = MotionTimeline();
  final Set<MotionStepped> _stepped = {};
  final Set<MotionDerived> _dirty = {};
  final Set<MotionStepped> _owed = {};
  final Set<MotionDerived> _owedDerived = {};

  // A frame runs in passes. A value that starts stepping in a step joins
  // the pass that steps; one commanded later is stepped and published in the
  // next pass, resolve's own in the resolve phase.
  bool _inFrame = false;
  bool _stepping = false;
  final List<MotionStepped> _pass = [];
  final Set<MotionStepped> _inPass = {};
  final Set<MotionStepped> _commanded = {};
  final Set<MotionStepped> _resolved = {};

  // The resolve phase is the frame's, not one clock's: the clocks whose
  // values it changed, and while it runs.
  static Set<MotionClock> _resolveClocks = {};
  static Set<MotionClock> _resolveRound = {};
  static bool _resolving = false;

  double? _inputTime;
  double _lastInput = double.negativeInfinity;

  /// The time the ambient forms read, in seconds: the stamp of the input
  /// being dispatched inside [input], the frame's time ([frameTime])
  /// otherwise.
  double get now => _inputTime ?? frameTime;

  /// The time of the current frame, or of the coming one between frames,
  /// in seconds.
  double get frameTime;

  /// Runs [body] as input stamped [time]: inside it [now] is that stamp,
  /// so `withSpring`, a `target` written and anything else that reads the
  /// clock's time starts where the input happened, often a frame or two
  /// before the frame that draws it.
  ///
  /// Inputs commit in the order they arrive: a stamp earlier than the
  /// previous input's takes that input's time.
  void input(double time, VoidCallback body) {
    final at = time < _lastInput ? _lastInput : time;
    _lastInput = at;
    final saved = _inputTime;
    _inputTime = at;
    try {
      body();
    } finally {
      _inputTime = saved;
    }
  }

  /// The display's frame period in seconds, or null before steady frames.
  double? get framePeriod;

  /// The frame rate the clock's frames come at: for the binding's clock, the
  /// display's refresh rate, or [assumedFrameRate] before a display reports
  /// one.
  double get frameRate;

  /// The frame rate a clock assumes when no display gives it one.
  static const double assumedFrameRate = 120;

  /// The time of an input event whose time stamp is [timeStamp].
  ///
  /// It does not wake the clock: what the input changes does, so a finger
  /// moving where nothing answers it costs no frame.
  double stamp(Duration timeStamp);

  /// Makes sure the clock produces a frame for work that is now pending.
  void _wake();

  // Whether a timer already wakes the clock for all that is pending.
  bool get _dozesOn => false;

  /// Runs [action] at [time], in the scheduled-actions phase of the frame
  /// that reaches it, with that time; the returned callback cancels it.
  ///
  /// For an input host's timed reactions, such as a long press coming due
  /// or a scroll delay ending: the action runs at its own time however late
  /// the frame that reaches it, so a timed reaction replays exactly.
  VoidCallback schedule(double time, void Function(double time) action) {
    void run(double t) =>
        guardMotion(() => action(t), 'while running a scheduled action');
    _timeline.insert(time, run);
    _wake();
    return () {
      _timeline.remove(run);
      _idleCheck();
    };
  }

  /// Runs [callback] once in the coming publish phase, after the frame's
  /// motion values stepped and published and before build, where a widget
  /// may rebuild; the returned callback cancels it.
  ///
  /// A frame is asked for when none is coming; asking from within a
  /// publish phase runs [callback] in that phase. Every call schedules a
  /// run of its own.
  VoidCallback schedulePublish(VoidCallback callback) {
    final publish = _PublishCallback(callback);
    markDirty(publish);
    return () => _forget(publish);
  }

  void _forget(MotionDerived derived) {
    _dirty.remove(derived);
    _owedDerived.remove(derived);
    _idleCheck();
  }

  void _startStepping(MotionStepped value) {
    _stepped.add(value);
    if (_stepping) {
      if (_inPass.add(value)) _pass.add(value);
    } else if (_resolving) {
      _resolved.add(value);
      _resolveClocks.add(this);
    } else if (_inFrame) {
      _commanded.add(value);
    } else {
      _wake();
    }
  }

  void _stopStepping(MotionStepped value) {
    if (_stepped.remove(value)) _idleCheck();
  }

  void _markDirty(MotionDerived derived) {
    if (!_dirty.add(derived)) return;
    if (_resolving) {
      _resolveClocks.add(this);
    } else if (!_inFrame) {
      _wake();
    }
  }

  static void _resolve(Iterable<VoidCallback> steps, String context) {
    assert(!_resolving, 'The resolve phase does not nest.');
    _resolving = true;
    // What layout dirtied on the app's clock outside a step is recomputed
    // for its render followers here too.
    if (_instance case final ambient?) _resolveClocks.add(ambient);
    try {
      for (final step in steps) {
        guardMotion(step, context);
      }
      // Publishing one clock's values may command or dirty its own values
      // or another clock's.
      for (var round = 0; _resolveClocks.isNotEmpty; round++) {
        final clocks = _resolveClocks;
        _resolveClocks = _resolveRound;
        _resolveRound = clocks;
        if (round == _commandPasses) {
          _debugReportCommandCycle('while resolving a frame');
        }
        for (final clock in clocks) {
          if (round == _commandPasses) {
            clock._resolved.clear();
          } else {
            clock._publishResolved();
          }
          if (!clock.isIdle && !clock._dozesOn) clock._wake();
        }
        clocks.clear();
      }
    } finally {
      _resolving = false;
      _resolveClocks.clear();
      _resolveRound.clear();
    }
  }

  void _publishResolved() {
    assert(!_inFrame, 'A clock resolves outside its own frame.');
    _beginPass(_resolved);
    _resolved.clear();
    try {
      _runPass(frameTime, _resolved, widgets: false);
    } finally {
      _endPass();
    }
    _drain(widgets: false);
  }

  void _drain({required bool widgets}) {
    if (widgets) {
      _dirty.addAll(_owedDerived);
      _owedDerived.clear();
    }
    while (_dirty.isNotEmpty) {
      final derived = _dirty.first;
      _dirty.remove(derived);
      try {
        derived.recompute(widgets: widgets);
      } on Object catch (exception, stack) {
        reportMotionError(exception, stack, 'while recomputing a value');
      }
      if (!widgets && derived.hasWidgetFollowers) _owedDerived.add(derived);
    }
  }

  /// Runs the phases of one frame at [time].
  ///
  /// A value that starts stepping while the frame runs does not wake the
  /// clock: what the frame leaves pending shows in [isIdle] and [_wakeTime]
  /// after it.
  void _runFrame(double time) {
    assert(!_inFrame, 'A clock runs one frame at a time.');
    _inFrame = true;
    try {
      _timeline.runDue(time);
      _beginPass(_stepped);
      _runPass(time, _commanded, widgets: true);
      for (final value in _owed) {
        if (_inPass.contains(value)) continue;
        _commanded.remove(value);
        value.publish(widgets: true);
      }
      _owed.clear();
      // A listener that commands a value, such as a title that fades in
      // once a scroll passes it, has it drawn in this frame.
      for (var pass = 0; ; pass++) {
        _drain(widgets: true);
        if (_commanded.isEmpty) break;
        if (pass == _commandPasses) {
          _debugReportCommandCycle('while publishing a frame');
          break;
        }
        _endPass();
        _beginPass(_commanded);
        _commanded.clear();
        _runPass(time, _commanded, widgets: true);
      }
    } finally {
      _endPass();
      _commanded.clear();
      _inFrame = false;
    }
  }

  void _beginPass(Iterable<MotionStepped> values) {
    _pass.addAll(values);
    _inPass.addAll(values);
  }

  void _endPass() {
    _pass.clear();
    _inPass.clear();
  }

  // A value [commanded] before its turn in the pass is heard once, in its
  // turn.
  void _runPass(
    double time,
    Set<MotionStepped> commanded, {
    required bool widgets,
  }) {
    _stepping = true;
    try {
      for (var i = 0; i < _pass.length; i++) {
        final value = _pass[i];
        if (!_steps(value, time)) _stepped.remove(value);
      }
    } finally {
      _stepping = false;
    }
    for (final value in _pass) {
      commanded.remove(value);
      value.publish(widgets: widgets);
      if (!widgets && value.hasWidgetFollowers) _owed.add(value);
    }
  }

  // A value that throws as it steps steps again in the next frame, as an
  // AnimationController ticks on when a listener throws, so a presentation
  // whose leave threw once still leaves; the others step on.
  static bool _steps(MotionStepped value, double time) {
    try {
      return value.stepTo(time);
    } on Object catch (exception, stack) {
      reportMotionError(exception, stack, 'while stepping a motion value');
      return true;
    }
  }

  // Listeners that keep commanding each other finish in the next frame.
  static const _commandPasses = 8;

  static void _debugReportCommandCycle(String context) {
    if (!kDebugMode) return;
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: FlutterError(
          'Motion values were still commanded after $_commandPasses '
          'passes of one frame.\n'
          'Listeners that command each other without settling move the '
          'rest of their work to the next frame, every frame.',
        ),
        library: 'apple_liquid_glass',
        context: ErrorDescription(context),
      ),
    );
  }

  /// The time before which no frame would change anything, or null when
  /// the next frame would.
  double? get _wakeTime {
    if (_owesPublish) return null;
    var wake = _timeline.nextDue ?? double.infinity;
    for (final value in _stepped) {
      final at = value.wakeTime;
      if (at == null) return null;
      if (at < wake) wake = at;
    }
    return wake.isFinite ? wake : null;
  }

  void _idleCheck() {}
}

/// Internal clock registration hooks for motion parts and selections.
@internal
extension MotionClockInternal on MotionClock {
  /// Whether the clock rides the binding's frames: it sleeps between
  /// motions, while the frames it sleeps through still pass.
  bool get ridesBindingFrames => this is _BindingClock;

  /// Steps and publishes [value] every frame until it rests.
  void startStepping(MotionStepped value) => _startStepping(value);

  /// Stops stepping [value].
  void stopStepping(MotionStepped value) => _stopStepping(value);

  /// Recomputes [derived] in the coming publish phase, or in the current one.
  void markDirty(MotionDerived derived) => _markDirty(derived);

  /// Takes [derived] out of the coming publish phase: no one is left to
  /// hear it.
  void forget(MotionDerived derived) => _forget(derived);

  /// Runs [callback] now, or in the coming publish phase when the framework is
  /// building, laying out or painting.
  void runOutsideBuild(VoidCallback callback) {
    if (SchedulerBinding.instance.schedulerPhase !=
        SchedulerPhase.persistentCallbacks) {
      callback();
      return;
    }
    schedulePublish(callback);
  }
}

/// Runs [steps] in the frame's resolve phase, after layout and before
/// paint, each reporting what it throws on its own as the error of
/// [context], so one failing step does not stop the others.
@internal
void runResolvePhase(Iterable<VoidCallback> steps, String context) =>
    MotionClock._resolve(steps, context);

/// Calls [listeners] as they are when it starts, each under [guardMotion]
/// with [context], so a listener that adds or removes one changes only the
/// next call.
@internal
void notifyGuarded(List<VoidCallback> listeners, String context) {
  if (listeners.isEmpty) return;
  for (final listener in List<VoidCallback>.of(listeners)) {
    guardMotion(listener, context);
  }
}

/// [notifyGuarded] for listeners that take [value].
@internal
void notifyGuardedWith<T>(
  List<void Function(T)> listeners,
  T value,
  String context,
) {
  if (listeners.isEmpty) return;
  for (final listener in List<void Function(T)>.of(listeners)) {
    guardMotion(() => listener(value), context);
  }
}

/// The listeners of a value the clock steps and publishes, and the clock it
/// steps on: a value makes one at its first listener and keeps it.
///
/// A part reads its clock through its owner, which may change while it
/// steps, so [stepOn] leaves the clock it stepped on before.
@internal
abstract base class ClockPublisher(final String _context)
    implements MotionStepped {
  /// Creates a publisher that reports a failing listener as an error of
  /// [_context].
  this;

  final List<VoidCallback> _listeners = [];
  final List<VoidCallback> _renderListeners = [];
  MotionClock? _clock;

  /// Whether anything listens.
  bool get hasListeners => _listeners.isNotEmpty || _renderListeners.isNotEmpty;

  @override
  bool get hasWidgetFollowers => _listeners.isNotEmpty;

  /// Adds a listener that hears the publish phase.
  void addListener(VoidCallback listener) => _listeners.add(listener);

  /// Adds a listener that hears the resolve phase as well.
  void addRenderListener(VoidCallback listener) =>
      _renderListeners.add(listener);

  /// Removes [listener]; the value leaves its clock when nothing listens.
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
    if (!hasListeners) stopStepping();
  }

  /// Removes a listener added with [addRenderListener]; the value leaves
  /// its clock when nothing listens.
  void removeRenderListener(VoidCallback listener) {
    _renderListeners.remove(listener);
    if (!hasListeners) stopStepping();
  }

  /// Steps the value on [clock], and no longer on the clock it stepped on
  /// before.
  void stepOn(MotionClock clock) {
    final previous = _clock;
    if (previous != null && !identical(previous, clock)) {
      previous._stopStepping(this);
    }
    _clock = clock;
    clock._startStepping(this);
  }

  /// Stops stepping the value.
  void stopStepping() {
    _clock?._stopStepping(this);
    _clock = null;
  }

  @override
  void publish({required bool widgets}) {
    notifyGuarded(_renderListeners, _context);
    if (widgets) notifyGuarded(_listeners, _context);
  }
}

final class _PublishCallback(final VoidCallback callback)
    implements MotionDerived {
  @override
  bool get hasWidgetFollowers => true;

  @override
  void recompute({required bool widgets}) {
    if (widgets) guardMotion(callback, 'while running a publish callback');
  }
}

/// A clock that moves only when told to: for tests.
///
/// [advanceTo] runs a frame's phases at once.
///
/// Flutter: what `WidgetTester.pump` does for tickers.
///
/// See also:
///
///  * [MotionClock], the contract and the frame it runs.
///  * `MotionClockScope`, which puts a clock over a subtree.
base class ManualMotionClock({
  double start = 0,
  @override final double frameRate = MotionClock.assumedFrameRate,
}) extends MotionClock {
  /// Creates a clock at [start] seconds for a display at [frameRate].
  this : _now = start;

  // The kernel's own time: a manual clock holds the time a test steps it
  // to.
  double _now;

  @override
  double get frameTime => _now;

  @override
  double? get framePeriod => 1 / frameRate;

  @override
  double stamp(Duration timeStamp) => _now;

  @override
  void _wake() {}

  /// Moves the clock to [t] and runs a frame there; time never runs
  /// backwards.
  void advanceTo(double t) {
    assert(t >= _now, 'time runs forward: $t is before $_now');
    _now = t;
    _runFrame(t);
  }
}

/// The binding's frame clock.
///
/// Its time is its [FrameTime]'s, fed the scheduler's frame time stamps and
/// the input's. The clock asks for frames only while something is active.
/// With only a later change pending it dozes on a timer instead, and with
/// nothing pending it sleeps.
///
/// A frame's phases run in a microtask scheduled from the clock's frame
/// callback, so after every ticker of the frame and before build; a clock
/// woken by a ticker or by a microtask of a frame that has not built yet
/// runs them in that frame. The web engine flushes no microtasks between
/// beginning a frame and drawing it, so phases still queued when the frame
/// draws run first. The frame's time is computed once, by whichever
/// reads it first: a ticker that runs before the clock's callback reads the
/// time the frame steps at.
final class _BindingClock() extends MotionClock {
  late final FrameTime _frames = FrameTime(
    engineNow: _engineNow,
    pointerClockOffset: _pointerClockOffset,
    dilation: () => timeDilation,
    frameRate: () => frameRate,
  );
  bool _running = false;
  bool _phasesQueued = false;
  bool _phasesRan = false;
  int? _callbackId;
  Timer? _doze;
  double _dozesUntil = 0;

  @override
  double get frameTime {
    final scheduler = SchedulerBinding.instance;
    if (_callbackId != null &&
        scheduler.schedulerPhase == SchedulerPhase.transientCallbacks) {
      _frames.advance(
        scheduler.currentFrameTimeStamp,
        scheduler.currentSystemFrameTimeStamp,
      );
      return _frames.time;
    }
    return _frames.read(
      frameStamp: scheduler.schedulerPhase == SchedulerPhase.idle
          ? null
          : scheduler.currentFrameTimeStamp,
    );
  }

  @override
  double? get framePeriod => _frames.period;

  // The fastest display among the views: Flutter frames every view in one
  // pass.
  @override
  double get frameRate {
    var rate = 0.0;
    for (final view in SchedulerBinding.instance.platformDispatcher.views) {
      rate = math.max(rate, view.display.refreshRate);
    }
    return rate > 0 ? rate.roundToDouble() : MotionClock.assumedFrameRate;
  }

  // The engine stamps frames on the Dart timeline clock: on iOS that is
  // CLOCK_MONOTONIC_RAW (iPhone 16 Pro, iOS 27.0.1, Flutter 3.47.2), while
  // touches count CLOCK_UPTIME_RAW (pointerClockOffset).
  static Duration _engineNow() =>
      (kDebugMode ? MotionClock.debugEngineNow?.call() : null) ??
      Duration(microseconds: Timeline.now);

  static Duration _pointerClockOffset() {
    final hook = kDebugMode ? MotionClock.debugPointerClockOffset : null;
    return hook == null ? pointerClockOffset() : hook();
  }

  @override
  double stamp(Duration timeStamp) => _frames.stamp(timeStamp);

  @override
  void _wake() {
    _endDozeTimer();
    final scheduler = SchedulerBinding.instance;
    final phase = scheduler.schedulerPhase;
    // What wakes the clock before build shows in the frame being made, not
    // the next, even after that frame's phases ran.
    final building =
        phase == SchedulerPhase.transientCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks;
    if (_running) {
      if (building && _phasesRan) _queuePhases();
      return;
    }
    _running = true;
    // As a Ticker started inside a frame does, count from that frame, so
    // the next frame already moves by a frame.
    _frames.origin =
        phase.index > SchedulerPhase.idle.index &&
            phase.index < SchedulerPhase.postFrameCallbacks.index
        ? scheduler.currentFrameTimeStamp
        : null;
    if (building) {
      _frames.advance(
        scheduler.currentFrameTimeStamp,
        scheduler.currentSystemFrameTimeStamp,
      );
      _queuePhases();
      return;
    }
    _request();
  }

  void _queuePhases() {
    if (_phasesQueued) return;
    _phasesQueued = true;
    _drawAfterPhases(SchedulerBinding.instance.platformDispatcher);
    scheduleMicrotask(_runQueued);
  }

  void _runQueued() {
    if (_phasesQueued) _phases();
  }

  static PlatformDispatcher? _drawWrapped;
  static VoidCallback? _wrap;
  static VoidCallback? _unwrapped;

  // Wraps the dispatcher's draw so queued phases run before it. Code that
  // sets its own draw afterwards is wrapped again at the next queue.
  static void _drawAfterPhases(PlatformDispatcher dispatcher) {
    final draw = dispatcher.onDrawFrame;
    if (identical(draw, _wrap)) return;
    // Before the binding's first frame: wrapping now would keep it from
    // registering its own.
    if (draw == null) return;
    void wrap() {
      if (MotionClock._instance case final _BindingClock clock) {
        clock._runQueued();
      }
      draw();
    }

    _drawWrapped = dispatcher;
    _wrap = wrap;
    _unwrapped = draw;
    dispatcher.onDrawFrame = wrap;
  }

  // Gives the dispatcher its draw back, where it is still the wrap.
  static void _unwrapDraw() {
    final dispatcher = _drawWrapped;
    if (dispatcher != null && identical(dispatcher.onDrawFrame, _wrap)) {
      dispatcher.onDrawFrame = _unwrapped;
    }
    _drawWrapped = null;
    _wrap = null;
    _unwrapped = null;
  }

  void _request() {
    if (_callbackId != null) return;
    _callbackId = SchedulerBinding.instance.scheduleFrameCallback(_onFrame);
  }

  void _cancel() {
    _running = false;
    final id = _callbackId;
    if (id == null) return;
    SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    _callbackId = null;
  }

  // A frame resolves whether or not the clock moved anything in it. Woken by
  // every one of them, a clock that waits would keep the frames coming: a
  // turning activity indicator drew all of the display's frames for the 20 a
  // second it changes in.
  @override
  bool get _dozesOn {
    if (_doze == null) return false;
    final until = _wakeTime;
    return until != null && until >= _dozesUntil;
  }

  void _endDozeTimer() {
    _doze?.cancel();
    _doze = null;
  }

  void _sleep() {
    _frames.sleep();
    _cancel();
    _endDozeTimer();
  }

  void _stop() {
    _cancel();
    _endDozeTimer();
    _frames.stop();
  }

  void _onFrame(Duration timeStamp) {
    _callbackId = null;
    _phasesRan = false;
    if (!_running) return;
    _frames.advance(
      timeStamp,
      SchedulerBinding.instance.currentSystemFrameTimeStamp,
    );
    _queuePhases();
  }

  void _phases() {
    _phasesQueued = false;
    if (!_running) return;
    _phasesRan = false;
    try {
      _runFrame(_frames.time);
      _phasesRan = true;
      _next();
    } on Object catch (exception, stack) {
      // A clock that stopped here would stay awake with no frame asked
      // for, and nothing on it would move again.
      reportMotionError(exception, stack, 'while running a frame');
      _phasesRan = true;
      _request();
    }
  }

  // Sleeps, dozes until the next change or asks for the next frame.
  void _next() {
    if (isIdle) {
      _sleep();
      return;
    }
    // A wait is counted in the display's frames: the change shows in the
    // first one at or after it, and the timer ends half a frame before that
    // one. Ended half a frame before the change itself, it would also ask for
    // a frame just short of it, which shows nothing new. A wait of two frames
    // or less keeps the frames: a timer that ran late would show the change
    // late, and a finger is often what waits so short.
    final until = _wakeTime;
    final frames = until == null
        ? 1
        : ((until - _frames.time) * frameRate - _frameSlack).ceil();
    if (until != null && frames > 2) {
      _frames.dozed();
      final delay = (frames - 0.5) / frameRate * timeDilation;
      _cancel();
      _dozesUntil = until;
      _doze = Timer(
        Duration(microseconds: (delay * 1e6).floor()),
        _endDoze,
      );
      return;
    }
    _request();
  }

  // A change this part of a frame after one shows in it: the stamps of a
  // display's frames wander by microseconds.
  static const _frameSlack = 0.01;

  void _endDoze() {
    _doze = null;
    _wake();
  }

  @override
  void _idleCheck() {
    if (!_inFrame && isIdle) _sleep();
  }
}
