import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:meta/meta.dart';

/// The progress of a change of the root's theme: 0 at the theme it leaves,
/// 1 at the theme it shows, on the app's spring.
///
/// Under Reduce Motion (the motion's [Motion.traits]) the change lands at
/// once, unless the app's spring names a reduced form of its own.
@internal
final class ThemeChangeMotion({super.clock}) extends Motion {
  /// Creates the motion at rest on the theme shown.
  this;

  late final _progress = own(
    MotionValue<double>(1, converter: MotionConverter.opacity),
  );

  /// Starts a change at time [t] on [spring]: the progress goes back to 0,
  /// the theme it now leaves, and springs to 1.
  void change(double t, Spring spring) {
    advance(t);
    _progress
      ..snap(t, 0)
      ..animate(
        t,
        1,
        animation: spring.reduced == null
            ? spring.copyWith(reduced: Spring.immediate)
            : spring,
      );
  }

  /// How far the change has come, from 0 to 1.
  double get progress => _progress.valueAt(now).clamp(0, 1);
}
