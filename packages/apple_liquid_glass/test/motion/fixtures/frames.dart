import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// The step of a frame in the motion libraries' tests: 16 ms of test time,
/// about a frame of a 60 Hz display.
const frame = Duration(milliseconds: 16);

/// Pumps [count] frames of [frame], whether or not anything still moves:
/// "n frames in", a finger held, a window in which something must not show.
Future<void> pumpFrames(WidgetTester tester, int count) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(frame);
  }
}

/// The frames drawn over [count] frames' time in which a frame is drawn only
/// when something asks for one.
Future<int> framesDrawn(WidgetTester tester, {int count = 60}) async {
  var drawn = 0;
  for (var i = 0; i < count; i++) {
    await tester.binding.delayed(frame);
    if (!tester.binding.hasScheduledFrame) continue;
    await tester.pump();
    drawn++;
  }
  return drawn;
}

// The kit's settleMotion waits as long: long enough for a delay or an
// input's short wait to run out.
const _quiet = Duration(milliseconds: 400);

/// Pumps frames of [frame] until nothing asks for one and the binding's
/// clock has settled ([MotionClock.isSettled]) for 400 ms, and returns how
/// many frames were asked for: the quiet stretch, which lets a delay or an
/// input's short wait run out, does not count.
///
/// It fails past [timeout], as motion that never rests is a bug. [pump]
/// pumps one frame of [frame] in place of [WidgetTester.pump].
Future<int> untilRest(
  WidgetTester tester, {
  Duration timeout = const Duration(seconds: 10),
  AsyncCallback? pump,
}) async {
  bool busy() =>
      tester.binding.hasScheduledFrame || !MotionClock.instance.isSettled;
  var elapsed = Duration.zero;
  var still = Duration.zero;
  var frames = 0;
  var asked = 0;
  while (still < _quiet) {
    if (elapsed > timeout) {
      throw FlutterError(
        'The motion did not rest within $timeout: something keeps asking '
        'for frames or the clock never settles.',
      );
    }
    final wasBusy = busy();
    await (pump ?? () => tester.pump(frame))();
    elapsed += frame;
    frames++;
    if (wasBusy) asked = frames;
    still = busy() ? Duration.zero : still + frame;
  }
  return asked;
}
