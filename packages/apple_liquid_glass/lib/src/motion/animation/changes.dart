import 'package:apple_liquid_glass/src/motion/animation/animation.dart';
import 'package:apple_liquid_glass/src/motion/animation/converter.dart';
import 'package:apple_liquid_glass/src/motion/animation/motion.dart';
import 'package:apple_liquid_glass/src/motion/animation/pose.dart';
import 'package:apple_liquid_glass/src/motion/animation/traits.dart';
import 'package:apple_liquid_glass/src/motion/animation/value.dart';
import 'package:meta/meta.dart';

/// Where content [progress] of the way in, when [incoming], or of the way
/// out stands in a change: how far `away` from rest, 0 at rest and 1 at the
/// far end of the change, past either while a spring overshoots; and how
/// far it is `shown`, from 0 to 1 and never past.
@internal
({double away, double shown}) standInChange(
  double progress, {
  required bool incoming,
}) {
  final away = incoming ? 1 - progress : progress;
  return (away: away, shown: (1 - away).clamp(0.0, 1.0));
}

/// The look of content that a change brings in with [arriving] and another
/// takes away with [leaving], null for a change it is not part of: content
/// still arriving when the next change replaces it wears both, under
/// [traits] ([MotionPose.wornUnder]).
@internal
MotionPose wornDuringChange({
  required MotionPose? arriving,
  required MotionPose? leaving,
  required MotionTraits traits,
}) {
  var pose = arriving ?? MotionPose.identity;
  if (leaving != null) pose = pose.compose(leaving);
  return pose.wornUnder(traits);
}

/// The changes of a text or a content that run at once, each a progress of
/// its own from 0 to 1.
///
/// A change during a change carries on: at most [maxChanges] run, a further
/// one ends the oldest at once, and a change retires once its progress
/// rests within `MotionRest.opacity`. `NumericTextMotion` owns one;
/// `MotionContentTransition` holds one in a `MotionScope`.
@internal
final class MotionChanges({
  super.clock,

  /// Called with each change as it retires.
  final void Function(MotionValue<double> change)? onRetire,
}) extends Motion {
  /// Creates the changes, none running; [onRetire] hears each change as it
  /// retires.
  this;

  /// How many changes run at once.
  static const int maxChanges = 3;

  final List<MotionValue<double>> _running = [];
  int _retired = 0;

  /// How many changes have retired so far.
  int get retired => _retired;

  /// Whether no change runs.
  bool get isEmpty => _running.isEmpty;

  /// The progress of each running change at [now], the oldest first.
  List<double> get progress => [
    for (final change in _running) change.valueAt(now),
  ];

  /// Whether [change] still runs.
  bool runs(MotionValue<double> change) => _running.contains(change);

  /// Starts a change at [t] on [animation], which the change resolves for
  /// [traits], moving [delay] seconds later; with [maxChanges] running, the
  /// oldest ends at once.
  ///
  /// An animation that resolves to an immediate change is a cut: every
  /// running change retires where it is and none starts (null).
  MotionValue<double>? start(
    double t,
    MotionAnimation animation, {
    double delay = 0,
  }) {
    advance(t);
    if (animation.resolve(reduceMotion: traits.reduceMotion).isImmediate) {
      while (_running.isNotEmpty) {
        _retire(_running.first);
      }
      return null;
    }
    if (_running.length >= maxChanges) _retire(_running.first..snap(t, 1));
    final change = own(
      MotionValue<double>(0, converter: MotionConverter.opacity),
    );
    _running.add(change);
    change.animate(t, 1, animation: animation, delay: delay);
    return change;
  }

  @override
  void didAdvance(double t) {
    for (var i = _running.length - 1; i >= 0; i--) {
      final change = _running[i];
      if (change.settledAt(t)) _retire(change);
    }
  }

  void _retire(MotionValue<double> change) {
    _running.remove(change);
    disown(change);
    _retired++;
    onRetire?.call(change);
    changed();
  }
}
