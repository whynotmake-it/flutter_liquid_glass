import 'dart:async';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter_test/flutter_test.dart';

/// The motion engine's tests run as they ran in their own package: without
/// the glass composer and the precache this package's other tests install.
/// Each test starts on a fresh binding clock, whatever the test before it
/// left scheduled.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(MotionClock.debugReset);
  await testMain();
}
