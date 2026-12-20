import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/onset.dart';

void main() {
  tearDown(() => MotionTraits.debugPlatformOverride = null);

  test('under Reduce Motion the bar turns into the field on the reduced '
      'morph, critically damped at 0.15 s', () {
    MotionTraits.debugPlatformOverride = const MotionTraits(
      reduceMotion: true,
    );
    final motion = SearchTabMotion(
      open: false,
      clock: ManualMotionClock(frameRate: 60),
    );
    motion.turn(1, open: true);
    motion.advance(1.05);
    expect(
      motion.morph,
      moreOrLessEquals(criticalStep(0.15, 0.05), epsilon: 1e-3),
    );
  });
}
