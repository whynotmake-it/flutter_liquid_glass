import 'package:flutter_test/flutter_test.dart';

/// Holds for [seconds] in 10 ms frames, fine enough for a stepper's repeat
/// timer to fire on its own beat.
Future<void> holdStepper(WidgetTester tester, double seconds) async {
  for (var t = 0.0; t < seconds - 1e-9; t += 0.01) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}
