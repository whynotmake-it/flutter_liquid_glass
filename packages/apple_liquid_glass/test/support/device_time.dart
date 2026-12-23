import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pins the engine's clock and the pointer clock to the test's fake clock,
/// which the engine clock does not follow, so pointer time stamps space a
/// gesture as on a device; returns that time. The pins reset at the test's
/// end.
Duration Function() pinDeviceTime(WidgetTester tester) {
  Duration now() =>
      Duration(microseconds: tester.binding.clock.now().microsecondsSinceEpoch);
  MotionClock.debugEngineNow = now;
  MotionClock.debugPointerClockOffset = () => Duration.zero;
  addTearDown(() {
    MotionClock.debugEngineNow = null;
    MotionClock.debugPointerClockOffset = null;
  });
  return now;
}
