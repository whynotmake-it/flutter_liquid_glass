import 'package:apple_liquid_glass/src/motion/animation/animation.dart';
import 'package:apple_liquid_glass/src/motion/animation/motion.dart';
import 'package:apple_liquid_glass/src/motion/animation/presence.dart';
import 'package:flutter/foundation.dart';

/// What a presentation shell needs from the motion it presents: where it
/// stands, and the two commands, at stamped times.
///
/// The shell opens the motion at the commit's time, starts its leave at
/// the dismissal's, completes the push once [presence] is
/// [PresenceStatus.shown] and ends once it is [PresenceStatus.hidden]
/// after a leave. The motion keeps no lifecycle flag of its own.
///
/// See also:
///
///  * [PresentedProgress], a ready implementation.
///  * [PredictiveBack], for a motion Android's back gesture drives.
///  * `Presentation`, which holds the motion.
base mixin Presented on Motion {
  /// Where the presentation stands at [now].
  PresenceStatus get presence;

  /// Opens the presentation at [t].
  void open(double t);

  /// Starts leaving at [t]; false when nothing is shown, which ends the
  /// presentation at once.
  bool leave(double t);

  /// Whether the presentation's source hides while it shows, read as the
  /// presentation commits, once its traits are set: a motion that does not
  /// grow out of its source leaves it in place.
  bool get hidesSource => true;
}

/// A presented motion that Android's predictive back gesture drives, as a
/// drag of the content that dismisses it does: the shell hands it the
/// gesture's progress while the finger moves, then commits or cancels.
///
/// The shell decides when the gesture starts (a route's
/// `PresentationRouteMixin.popGestureEnabled`); when it does not, and for a
/// motion without this mixin, the gesture's end is a plain Back. A portal
/// does not start it; Back closes a portal.
///
/// While the gesture moves it, the motion's [presence] stays toward shown:
/// a presence that turns to [PresenceStatus.leaving] is the motion leaving
/// on its own, which dismisses the presentation at once.
///
/// See also:
///
///  * [Presented], the contract it adds to.
///  * `PresentationRouteMixin.popGestureEnabled`, which decides when the
///    gesture starts.
base mixin PredictiveBack on Presented {
  /// A back gesture starts at [t]: until [backEnded] the presentation
  /// follows [backMoved] instead of its own course.
  void backStarted(double t);

  /// The gesture stands at [progress] at [t]: 0 where it started, 1 at the
  /// far end, as Android reports it.
  void backMoved(double t, double progress);

  /// The gesture ends at [t] with [velocity], its progress per second.
  ///
  /// When [commits], the Back dismissal's [leave] follows at the same
  /// time and continues from where the gesture left the presentation, with
  /// that velocity. Otherwise the presentation returns to rest open; the
  /// shell shows what is below until it settles.
  void backEnded(double t, {required bool commits, required double velocity});
}

/// A presentation that rides one progress from 0, hidden, to 1, shown.
///
/// [open] moves the progress to 1 on the open animation and [leave] to 0 on
/// the leave animation, each from where it stands, a spring with its
/// velocity. Android's predictive back holds the progress at 1 minus the
/// gesture's progress; a commit leaves from there with the gesture's
/// velocity, a cancel returns on the open animation.
///
/// See also:
///
///  * [Presented], the contract it implements.
///  * [Presence], a progress of the same kind for any part.
abstract base class PresentedProgress({
  required MotionAnimation openAnimation,
  MotionAnimation? leaveAnimation,
  ValueGetter<double>? restDistance,
  super.clock,
}) extends Motion with Presented, PredictiveBack {
  /// Creates a hidden presentation that opens on [openAnimation] and leaves
  /// on [leaveAnimation] ([openAnimation] when null).
  ///
  /// [restDistance] is its [Presence]'s.
  this {
    _presence = own(
      Presence(
        openAnimation: openAnimation,
        leaveAnimation: leaveAnimation,
        restDistance: restDistance,
      ),
    );
  }

  late final Presence _presence;

  @override
  PresenceStatus get presence => switch (_presence.status) {
    PresenceStatus.shown => PresenceStatus.of(shown: true, settled: isSettled),
    final status => status,
  };

  @override
  @mustCallSuper
  void open(double t) {
    advance(t);
    _presence.open(t);
  }

  @override
  @mustCallSuper
  bool leave(double t) {
    advance(t);
    _presence.leave(t);
    return true;
  }

  /// The progress at [now]: 0 hidden, 1 shown, past either on a bouncy
  /// spring.
  double get progress => _presence.progress;

  /// The opacity of the presentation: [progress] within 0 and 1.
  double get opacity => _presence.opacity;

  @override
  void backStarted(double t) => advance(t);

  @override
  void backMoved(double t, double progress) {
    advance(t);
    _presence.hold(t, 1 - progress.clamp(0.0, 1.0));
  }

  @override
  void backEnded(double t, {required bool commits, required double velocity}) {
    advance(t);
    _presence.setVelocity(t, -velocity);
    if (!commits) _presence.open(t);
  }
}
