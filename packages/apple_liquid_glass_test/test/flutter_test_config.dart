import 'dart:async';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Each test starts on a fresh motion clock, as the kit tells apps to do:
/// the clock is the process's, and what the test before left moving or
/// scheduled would carry over.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(MotionClock.debugReset);
  await testMain();
}
