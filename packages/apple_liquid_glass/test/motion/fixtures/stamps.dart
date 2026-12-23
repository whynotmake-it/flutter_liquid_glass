import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';

/// Stamps its inputs [by] seconds after their event's time stamp.
final class ShiftedClock(final double by) extends ManualMotionClock {
  @override
  double stamp(Duration timeStamp) =>
      timeStamp.inMicroseconds / Duration.microsecondsPerSecond + by;
}

/// Writes the times of the downs and the lifts it hears.
final class Stamps() extends Interaction {
  /// The times heard, in order.
  final List<double> times = [];

  @override
  InteractionUpdate handle(InteractionInput input) {
    if (input
        case PointerDownInput(:final time) || PointerUpInput(:final time)) {
      times.add(time);
    }
    return InteractionUpdate.none;
  }
}
