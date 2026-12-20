import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion_laws/small_lens_motion.dart';

import 'onset.dart';

/// A switch thumb's lens at the iOS metrics, on a clock of [frameRate].
SmallLensMotion thumbLens({double frameRate = 60}) => SmallLensMotion(
  restSize: GlassSwitchMetrics.ios.thumbSize,
  liftedSize: GlassSwitchMetrics.ios.liftedThumbSize,
  clock: ManualMotionClock(frameRate: frameRate),
);

/// Seconds a switch thumb's lens lift needs to reach [progress].
double timeToLift(double progress) {
  final lens = thumbLens();
  lens.lift(0);
  return timeToReach(lens.progress, progress);
}
