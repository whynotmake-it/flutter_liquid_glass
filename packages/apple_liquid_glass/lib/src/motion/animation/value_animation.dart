import 'package:apple_liquid_glass/src/motion/animation/value.dart';
import 'package:flutter/animation.dart';

/// A [MotionValue] of a double read as a Flutter [Animation], for what the
/// SDK animates from one: a `FadeTransition`'s opacity, a
/// `RotationTransition`'s turns, an `AnimatedBuilder`.
extension MotionValueAnimation on MotionValue<double> {
  /// This value as an [Animation]: its value is what is drawn now, its
  /// listeners hear each frame the value moves in, and its status is
  /// [AnimationStatus.completed] at rest and [AnimationStatus.forward] while
  /// it moves or waits out a delay, heard in the first frame it does.
  ///
  /// The same value gives the same animation, so a widget rebuilt with it
  /// keeps listening as it was.
  Animation<double> get asAnimation =>
      _views[this] ??= _MotionValueAnimation(this);
}

final Expando<Animation<double>> _views = Expando('MotionValue.asAnimation');

final class _MotionValueAnimation(final MotionValue<double> _motion)
    extends Animation<double>
    with AnimationLazyListenerMixin, AnimationLocalStatusListenersMixin {
  AnimationStatus? _heard;

  @override
  double get value => _motion.value;

  @override
  AnimationStatus get status => _motion.settledAt(_motion.clock.now)
      ? AnimationStatus.completed
      : AnimationStatus.forward;

  @override
  void addListener(VoidCallback listener) {
    didRegisterListener();
    _motion.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    _motion.removeListener(listener);
    didUnregisterListener();
  }

  @override
  void didStartListening() {
    _heard = status;
    _motion.addListener(_check);
  }

  @override
  void didStopListening() => _motion.removeListener(_check);

  void _check() {
    final now = status;
    if (now == _heard) return;
    _heard = now;
    notifyStatusListeners(now);
  }
}
