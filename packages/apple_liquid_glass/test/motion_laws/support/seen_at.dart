import 'package:apple_liquid_glass/motion/animation.dart';

/// A motion read at a time, as a replay compares it with a recorded row.
extension SeenAt<M extends Motion> on M {
  /// Advances this motion to [t] and returns it, to read what it shows then.
  M seenAt(double t) {
    advance(t);
    return this;
  }
}
