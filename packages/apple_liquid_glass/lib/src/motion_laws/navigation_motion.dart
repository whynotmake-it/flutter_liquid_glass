import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/foundation.dart';

export 'package:apple_liquid_glass/motion/animation.dart' show PredictiveBack;

/// The tuning of a page sliding onto and off a navigation stack.
///
/// As `UINavigationController`'s transition and its interactive pop run on
/// iOS 27.
///
/// Fidelity: a value from another source says so on itself.
///
/// Measured on an iPhone 16 Pro: the springs and the push speed
/// (navigation-pages passport, "Spec - push/pop and edge swipe").
@internal
abstract final class NavigationTuning() {
  /// The spring a page slides in and out on without a finger: critically
  /// damped, response 0.3.
  static const pushSpring = Spring.response(0.3);

  /// The spring a page settles on after a finger lets it go, popping or
  /// returning: damping 0.85, response 0.3.
  static const interactiveSpring = Spring.response(0.3, dampingRatio: 0.85);

  /// The speed a push or pop without a finger starts at, in page widths per
  /// second over a whole width: the page leaves its start at full speed. iOS
  /// gives the spring an impulse of 0.02 s, which makes 0.02 (2 pi / 0.3)^2 =
  /// 8.77.
  ///
  /// A pop that turns a push around drops the push's speed and starts back at
  /// this times the share of the width the page has left to go.
  static const double pushVelocity = 8.77;

  /// The drag progress, rubber banded past either end of its travel as UIKit
  /// does: at most half the page's width past an end.
  ///
  /// NEAR: the coefficient 0.55 is a scroll view's, assumed for touch.
  static const RubberBand band = RubberBand(0, 1, dimension: 0.5);

  /// The cross-fade a push or pop without a finger runs instead of sliding
  /// under Prefer Cross-Fade Transitions (`MotionTraits.prefersCrossFade`),
  /// and the bars above the page fade on alike: half a second on UIView's
  /// default curve, ease-in-out. An edge swipe still slides.
  ///
  /// Measured (states passport, "Prefer Cross-Fade Transitions: what replaces
  /// glass matching").
  static const TimingCurve crossFade = TimingCurve.easeInOut(duration: 0.5);
}

/// Predicts whether an interactive back swipe completes.
///
/// Pan speed mixes the last two movement speeds with weights 0.2 / 0.8. The last three normalized speeds
/// and accelerations predict progress after 0.35 s. The page pops past the
/// smaller of
/// 187.5 points and half its width. Holding a finger keeps its last pan
/// speed; a lift updates the statistics without adding a stationary move.
/// An uninterrupted fast flick also boosts the spring's starting speed
/// by [flickBoost] until its mean speed falls below [flickThreshold].
///
/// Supply positions before recognition with [addPosition], call [begin]
/// when the drag wins, then [update] after each page movement and at lift.
/// Times are monotonic seconds; positions increase toward the popping side.
///
/// Measured on iPhone 16 Pro touches (navigation-pages passport, "Spec -
/// push/pop and edge swipe"). NEAR: platform event timing and gesture admission
/// can differ.
///
/// See also:
///
///  * [PageSlideMotion], whose released drag it decides.
class NavigationPopMotion(
  /// The page width captured when the pointer starts.
  final double width,
) {
  /// Creates a predictor for a page [width] points wide.
  this : assert(width > 0, 'a page has a width');

  /// The native prediction interval, in seconds.
  static const double predictionTime = 0.35;

  /// The maximum projected distance needed to pop, in points.
  static const double predictionDistance = 187.5;

  /// The projected fraction needed on narrower pages.
  static const double predictionFraction = 0.5;

  /// The mean speed below which the initial flick phase ends, in widths/s.
  static const double flickThreshold = 1.5;

  /// The settle-speed boost while the initial flick phase persists.
  static const double flickBoost = 4.25;

  /// The share of a phone's portrait width at the page's leading edge an
  /// interactive pop starts from: 10 percent, 9 on phones of the 16e and SE
  /// class, 390 points wide or less; fixed, whatever the page's width.
  ///
  /// Measured (navigation-pages passport, "Spec - push/pop and edge swipe").
  static double edgeShareFor(double portraitWidth) =>
      portraitWidth <= 390 ? 0.09 : 0.10;

  /// The width of the leading edge an interactive pop starts from off a phone,
  /// in points.
  ///
  /// Measured (navigation-pages passport, "Spec - push/pop and edge swipe").
  static const double edgeDefault = 13;

  /// The width of the leading edge an interactive pop starts from on a
  /// phone [portraitWidth] wide in portrait: [edgeShareFor] of it on a
  /// [phone], [edgeDefault] elsewhere.
  static double edgeWidth(double portraitWidth, {required bool phone}) =>
      phone ? portraitWidth * edgeShareFor(portraitWidth) : edgeDefault;

  /// How far a finger on the edge moves before the pop begins, in points:
  /// UIKit's edge hysteresis.
  ///
  /// Neither a time limit nor a travel that falls with time holds it.
  ///
  /// Measured on an iPhone 16 Pro (navigation-pages passport, "Edge swipe
  /// recognition: the angle window and its decay").
  static const double edgeHysteresis = 15;

  /// The window of directions about the inward one, in radians, that sets how
  /// far an edge swipe may drift along the edge ([edgeDrift]): 155 degrees.
  ///
  /// Measured (navigation-pages passport, "Edge swipe recognition: the angle
  /// window and its decay").
  static const double edgeAngleWindow = 2.705260340591211;

  /// The seconds over which [edgeDrift] narrows.
  ///
  /// Measured (navigation-pages passport, "Edge swipe recognition: the angle
  /// window and its decay").
  static const double edgeAngleDecay = 0.5;

  /// How far a finger on the edge may drift along it, [elapsed] seconds after
  /// it touched, before it has moved [edgeHysteresis] inward: as far as a swipe
  /// on the side of [edgeAngleWindow] drifts while it moves 10 points inward
  /// (45.2 points), narrowing over [edgeAngleDecay] to 20 points; a finger that
  /// drifts farther first gives the pop up.
  ///
  /// Measured (navigation-pages passport, "Edge swipe recognition: the angle
  /// window and its decay").
  static double edgeDrift(double elapsed) => math.max(
    10 /
        math.tan(math.pi / 2 - edgeAngleWindow / 2) *
        (1 - elapsed / edgeAngleDecay),
    20,
  );

  /// How far a finger away from the edge moves along the page before the pop
  /// begins, or the wrong way before it fails, in points (the content swipe of
  /// `UINavigationController`).
  ///
  /// Measured (navigation-pages passport, "Which recognizer drives the
  /// interactive pop").
  static const double contentHysteresis = 30;

  /// The most a finger away from the edge may move across the page, in points,
  /// before the pop begins, for a move [along] the page: min(25, 0.8 |tx| +
  /// 10), which a straight drag passes up to about 40 degrees.
  ///
  /// On a vertical list the list's own drag takes steeper ones first, near 29
  /// to 30 degrees on the device.
  ///
  /// Measured (navigation-pages passport, "Which recognizer drives the
  /// interactive pop").
  static double contentFunnel(double along) =>
      math.min(25, 0.8 * along.abs() + 10);

  final _velocities = List<double>.filled(3, 0);
  final _accelerations = List<double>.filled(3, 0);
  double? _positionTime;
  double _position = 0;
  double? _rawVelocity;
  double _panVelocity = 0;
  double _previousVelocity = 0;
  double _previousAcceleration = 0;
  double _previousDisplacement = 0;
  double _previousTime = 0;
  double _attemptTime = 0;
  bool _changed = false;
  bool _flick = true;
  int _sampleCount = 0;
  double _averageVelocity = 0;
  double _averageAcceleration = 0;

  /// The number of accepted statistics samples, including recognition.
  int get sampleCount => _sampleCount;

  double get _currentVelocity => _panVelocity / width;

  /// The last accepted pan speed in page widths per second.
  double get velocity => _previousVelocity;

  /// The initial settle speed, including an uninterrupted fast flick.
  double get settleVelocity => velocity * (_flick ? flickBoost : 1);

  /// The mean of the last three accepted speeds, in widths per second.
  double get averageVelocity => _averageVelocity;

  /// The mean of the last three limited accelerations, in widths/s^2.
  double get averageAcceleration => _averageAcceleration;

  /// Records a pointer position, including movement before recognition.
  ///
  /// A lift does not add a position: UIKit preserves the last move speed.
  void addPosition(double t, double x) {
    final previous = _positionTime;
    if (previous != null) {
      final dt = t - previous;
      if (dt > 0) {
        final raw = dt >= 0.001 ? (x - _position) / dt : 0.0;
        final old = _rawVelocity;
        _panVelocity = old == null ? raw : 0.2 * raw + 0.8 * old;
        _rawVelocity = raw;
      }
    }
    _positionTime = t;
    _position = x;
  }

  /// Starts statistics at recognition, with the current drag [progress].
  void begin(double t, {double progress = 0}) {
    _previousTime = t;
    _attemptTime = t;
    _previousDisplacement = progress;
    _previousVelocity = _currentVelocity;
    _previousAcceleration = 0;
    _averageVelocity = _currentVelocity;
    _averageAcceleration = 0;
    _velocities.fillRange(0, 3, 0);
    _accelerations.fillRange(0, 3, 0);
    _velocities[0] = _currentVelocity;
    _sampleCount = 1;
    _changed = false;
    _flick = true;
  }

  /// Samples movement or a lift at [t], with the actual page [progress].
  ///
  /// Set [ending] for a lift so a never-updated drag cannot complete.
  void update(double t, double progress, {bool ending = false}) {
    if (_sampleCount == 0) return;
    if (!ending && t > _attemptTime) _changed = true;
    final attempt = t - _attemptTime;
    _attemptTime = t;
    final displacement = progress < 0 ? 0.0 : progress;
    if (attempt < 0.01 &&
        (attempt <= 0.001 || displacement == _previousDisplacement)) {
      return;
    }
    final dt = t - _previousTime;
    if (dt <= 0) return;
    final v = _currentVelocity;
    final acceleration = (v - _previousVelocity) / dt;
    final limited =
        _previousAcceleration +
        (acceleration - _previousAcceleration).clamp(-5.0, 5.0);
    final slot = _sampleCount % 3;
    final count = math.min(3, _sampleCount);
    final divisor = math.min(3, _sampleCount + 1);
    _averageVelocity =
        (v +
            _averageVelocity * count -
            (_sampleCount >= 3 ? _velocities[slot] : 0)) /
        divisor;
    _averageAcceleration =
        (limited +
            _averageAcceleration * count -
            (_sampleCount >= 3 ? _accelerations[slot] : 0)) /
        divisor;
    if (_averageVelocity.abs() < flickThreshold) _flick = false;
    _velocities[slot] = v;
    _accelerations[slot] = limited;
    _previousVelocity = v;
    _previousAcceleration = limited;
    _previousDisplacement = displacement;
    _previousTime = t;
    _sampleCount++;
  }

  /// Whether the page released at [progress] completes its pop.
  bool shouldPop(double progress) {
    if (!_changed) return false;
    if (_sampleCount < 3) return _averageVelocity > 0;
    final projected =
        progress +
        predictionTime * _averageVelocity +
        0.5 * predictionTime * predictionTime * _averageAcceleration;
    return projected > math.min(predictionDistance / width, predictionFraction);
  }
}

/// The opacities of a cross-fade.
///
/// See also:
///
///  * [PageMotion.crossFade], which answers it.
@immutable
final class const PageFadeOpacity({
  /// The opacity of the page that fades, 0 to 1.
  required final double page,

  /// The opacity of the page under it, 0 to 1.
  required final double below,
}) {
  /// Creates the opacities.
  this;

  @override
  bool operator ==(Object other) =>
      other is PageFadeOpacity && other.page == page && other.below == below;

  @override
  int get hashCode => Object.hash(page, below);

  @override
  String toString() => 'PageFadeOpacity($page, $below)';
}

/// The motion of a pushed page, which the navigator's shared bar and the
/// page below follow through [progress].
///
/// See also:
///
///  * [PageSlideMotion], the sliding transition.
///  * `ZoomPageMotion`, the zoom out of a source.
abstract base class PageMotion({super.clock}) extends Motion with Presented {
  /// Creates a page's motion on [clock].
  this;

  @override
  bool get needsFullFrameRate => true;

  /// How far the page has come in, 0 hidden to 1 shown: a slide's
  /// progress, a zoom's reach.
  double get progress;

  /// The page's opacity and the opacity of the page below it while the page
  /// cross-fades instead of sliding; null while it slides.
  PageFadeOpacity? get crossFade => null;

  /// How far the page below has receded under this page, 0 not at all to 1
  /// all the way: a zooming page pushes it back as it comes in.
  double get recede => 0;

  /// Whether the page is shown or opening, not leaving.
  bool get isShown;

  /// Whether the push waits for [start].
  ///
  /// A leave asked meanwhile, as a pop in the same frame as the push, waits
  /// too, as iOS queues it: the push runs in full, then the leave from rest,
  /// from the time the push ends, when the motion calls [leaveAfterPush]. A
  /// page motion that starts at once never waits.
  bool get awaitsStart => false;

  void Function(double t)? _onDeferredLeave;

  /// Starts at [t] a leave that waited for the push: the motion's [leave]
  /// from rest, and what the route that shows the page leaves with it, as
  /// the bar's change. A page motion whose push [awaitsStart] calls it once
  /// the push has run in full and a leave was asked meanwhile.
  @protected
  void leaveAfterPush(double t) {
    leave(t);
    _onDeferredLeave?.call(t);
  }

  /// The time a navigation transition counts from, shared by the page's slide
  /// and the bar: the push or pop [call], unless the first frame after it came
  /// more than a display period later, in which case the motion starts one
  /// period before that frame, so a slow first frame delays the motion and
  /// skips none of it.
  ///
  /// Without a frame period yet, the call.
  ///
  /// Measured on an iPhone 16 Pro (navigation-pages passport, "Spec - a
  /// push whose first frame is slow").
  static double transitionOrigin({
    required double call,
    required double firstFrame,
    required double? framePeriod,
  }) => framePeriod == null ? call : math.max(call, firstFrame - framePeriod);

  /// Starts at [t] the open that [open] committed: the first frame after
  /// the push picks [t] ([transitionOrigin]).
  void start(double t);

  /// Shows the page in place at [t], without a transition, as a
  /// navigator's first page stands.
  void showInPlace(double t);
}

/// Package-internal members of [PageMotion].
@internal
extension PageMotionInternal on PageMotion {
  /// Called with the time a leave that waited for the push begins
  /// ([PageMotion.leaveAfterPush]); the route that shows the page sets it.
  set onDeferredLeave(void Function(double t)? value) =>
      _onDeferredLeave = value;
}

/// A page's slide on and off the stack, its cross-fade for Prefer
/// Cross-Fade Transitions and the finger of its interactive pop.
///
/// [open] waits for [start]. A finger takes the page with [hold], moves it
/// with [drag] and lets it go with [release]; a leave asked for while the
/// finger holds waits for the release, which then takes the page out.
/// Android's predictive back moves the page as the finger does, its
/// progress the travel: a commit lets the page go toward the pop at the
/// gesture's speed, a cancel sends it back as a refused pop does.
///
/// See also:
///
///  * [PageMotion], what a navigator reads of it.
///  * [NavigationPopMotion], whether a released drag pops.
final class PageSlideMotion({super.clock})
    extends PageMotion
    with PredictiveBack {
  /// Creates the slide of a page that is not shown yet, on [clock].
  this;

  /// The page's width, which sets how close to its end the slide rests.
  double width = 400;

  /// Whether a push or pop without a finger cross-fades: under Prefer
  /// Cross-Fade Transitions ([MotionTraits.prefersCrossFade] of its traits).
  bool get crossFades => traits.prefersCrossFade;

  /// Called when a page a finger let go of has come back, or leaves
  /// before it did: the interaction the finger began ends.
  VoidCallback? onReturned;

  late final _slide = own(
    MotionValue<double>(
      0,
      spring: NavigationTuning.pushSpring,
      restDistance: () => MotionRest.scale(width),
    ),
  );
  late final _fade = own(MotionValue<double>(0));
  bool _fades = false;
  double? _fadeNext;
  bool _shown = false;
  bool _started = false;
  bool _held = false;
  bool _returning = false;
  bool _leavesAfterPush = false;

  @override
  double get progress => _fades ? _fade.valueAt(now) : _slide.valueAt(now);

  // The page coming in fades in on top, as iOS adds it over the leaving
  // one. On a pop that is the page below, so the page, drawn over it,
  // shows as if under it: p squared of the page over 1 / (1 + p) of the
  // page below composites as 1 - p of the page below over p of the page.
  @override
  PageFadeOpacity? get crossFade {
    if (!_fades) return null;
    final p = _fade.valueAt(now).clamp(0.0, 1.0);
    return _fade.target >= 1
        ? PageFadeOpacity(page: p, below: 1 - p)
        : PageFadeOpacity(page: p * p, below: 1 / (1 + p));
  }

  @override
  bool get isShown => _shown;

  /// Whether a finger may take the page for an interactive pop now.
  bool get takesSwipe =>
      _shown && (_returning || presence == PresenceStatus.shown);

  @override
  bool get holds => _held || (_shown && !_started) || _leavesAfterPush;

  @override
  bool get awaitsStart => !_started && (_shown || _leavesAfterPush);

  @override
  PresenceStatus get presence =>
      PresenceStatus.of(shown: _shown, settled: _arrived);

  // A slide ends where it first reaches its end, as the interactive
  // spring's overshoot does, or where it rests.
  bool get _arrived {
    if (holds) return false;
    final end = _shown ? 1.0 : 0.0;
    if (_fades) {
      return _fadeNext == null && _fade.target == end && _fade.restsAt(now);
    }
    final p = _slide.valueAt(now);
    return (_shown ? p >= 1 : p <= 0) ||
        (_slide.target == end && _slide.settledAt(now));
  }

  @override
  void open(double t) {
    advance(t);
    _shown = true;
    _started = false;
    changed();
  }

  @override
  void start(double t) {
    advance(t);
    if (!awaitsStart) return;
    _started = true;
    _move(t, 1);
    if (!_leavesAfterPush) return;
    at((_fades ? _fade : _slide).restTime() ?? t, _leaveIfQueued);
  }

  @override
  void showInPlace(double t) {
    advance(t);
    _started = true;
    _fades = false;
    _slide.snap(t, 1);
    _leaveIfQueued(t);
  }

  // A leave that waited for the push begins at [t].
  void _leaveIfQueued(double t) {
    if (!_leavesAfterPush) return;
    _leavesAfterPush = false;
    leaveAfterPush(t);
  }

  @override
  bool leave(double t) {
    advance(t);
    if (awaitsStart || _leavesAfterPush) {
      _shown = false;
      _leavesAfterPush = true;
      changed();
      return true;
    }
    _shown = false;
    _started = true;
    _endReturn();
    final heading = _fades ? _fade.target : _slide.target;
    if (!_held && heading != 0) {
      _move(t, 0);
    } else {
      changed();
    }
    return true;
  }

  void _move(double t, double to) {
    final from = _fades ? _fade.valueAt(t) : _slide.valueAt(t);
    if (crossFades) {
      // A cross-fade is not turned around: what comes during it waits for
      // its end.
      if (_fades && _fade.target != to && !_fade.restsAt(t)) {
        _fadeNext = to;
        changed();
        return;
      }
      _fadeNext = null;
      _fades = true;
      _fade.snap(t, from);
      _fade.animate(
        t,
        to,
        animation: NavigationTuning.crossFade,
      );
      return;
    }
    if (_fades) {
      _fades = false;
      _slide.snap(t, from);
    }
    _slide.setVelocity(t, NavigationTuning.pushVelocity * (to - from));
    _slide.retarget(t, to, spring: NavigationTuning.pushSpring);
  }

  /// A finger takes the page at [t] where it is, and the share of its
  /// width the page is already out is returned: a page returning from a
  /// pop the finger let go of stops under the finger, which goes on from
  /// there.
  double hold(double t) {
    advance(t);
    final at = _fades ? _fade.valueAt(t) : _slide.valueAt(t);
    _fades = false;
    _fadeNext = null;
    _slide.snap(t, at);
    _held = true;
    _returning = false;
    changed();
    return 1 - at;
  }

  /// The page is [travel] widths out toward the pop by [t], the finger's
  /// travel and the share [hold] returned; past either end the page rubber
  /// bands.
  void drag(double t, double travel) {
    advance(t);
    _slide.snap(t, 1 - NavigationTuning.band.apply(travel));
  }

  /// The finger lets go at [t], the page moving toward the pop at
  /// [velocity] widths a second: it heads out when [pops] or when a leave
  /// came while the finger held, back to full screen otherwise.
  void release(double t, {required bool pops, required double velocity}) {
    advance(t);
    _held = false;
    _slide.setVelocity(t, -velocity);
    if (pops || !_shown) {
      _slide.retarget(t, 0, spring: NavigationTuning.interactiveSpring);
      changed();
    } else {
      stay(t);
    }
  }

  /// Sends the page back to full screen at [t]: a pop the finger asked for
  /// was refused.
  void stay(double t) {
    advance(t);
    _slide.retarget(t, 1, spring: NavigationTuning.interactiveSpring);
    _returning = true;
  }

  double _backFrom = 0;

  @override
  void backStarted(double t) => _backFrom = hold(t);

  @override
  void backMoved(double t, double progress) => drag(t, _backFrom + progress);

  @override
  void backEnded(double t, {required bool commits, required double velocity}) {
    if (commits) {
      release(t, pops: true, velocity: velocity);
      return;
    }
    // The route ends the gesture once the page rests, as it does for any
    // presentation; the page returns without ending it a second time.
    advance(t);
    _held = false;
    _slide.setVelocity(t, -velocity);
    _slide.retarget(t, 1, spring: NavigationTuning.interactiveSpring);
    changed();
  }

  @override
  void didAdvance(double t) {
    if (_fadeNext case final to? when _fade.restsAt(t)) _move(t, to);
    if (_returning && (_slide.valueAt(t) >= 1 || _slide.restsAt(t))) {
      _endReturn();
    }
  }

  void _endReturn() {
    if (!_returning) return;
    _returning = false;
    onReturned?.call();
  }
}
