import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:meta/meta.dart';

/// A loop that changes what it shows a few times a second and nothing in
/// between.
///
/// It rests until its next frame, so the clock sleeps through the display's
/// frames in between. A stopped loop still runs that frame, which ends it.
@internal
base mixin StepsApart on MotionLoop {
  @override
  bool restsAt(double t, [double? tolerance]) =>
      !isMoving ||
      MotionLoop.wholeFrames(t, frameRate) <=
          MotionLoop.wholeFrames(lastFrame, frameRate);

  @override
  double? dueAfter(double t) => isMoving ? lastFrame + framePeriod : null;
}
