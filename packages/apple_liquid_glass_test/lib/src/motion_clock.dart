import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a test of a tree that moves on a [ManualMotionClock] takes from it:
/// frames on that clock, and checks that the tree moves on it alone.
///
/// A tree under a [MotionClockScope] whose clock only the test moves runs
/// every motion on that clock, so it can be stepped frame by frame and
/// replayed exactly. With test time frozen, a ticker would ask the binding
/// for frames forever, and a motion on the binding's own clock would keep
/// that clock busy: these checks fail on either.
///
/// The actions and the wait of `GlassTester` run on the binding's clock,
/// not on one the test moves: under such a clock, a test takes its frames
/// from [runMotionClock].
///
/// ```dart
/// final clock = ManualMotionClock();
/// await tester.pumpWidget(MotionClockScope(clock: clock, child: app));
/// await tester.tap(find.byType(GlassSwitch));
/// await tester.runMotionClock(clock, const Duration(milliseconds: 500));
/// await tester.expectOnMotionClock(clock, 'once the knob rests');
/// ```
extension MotionClockTester on WidgetTester {
  /// Moves [clock] on by [duration] in frames of its own
  /// ([ManualMotionClock.frameRate]), a frame of the tree after each, and
  /// fails as soon as a frame moves anything on the binding's clock.
  ///
  /// A [duration] that is not a whole number of frames runs to the end of
  /// the frame it ends in. A test that steps by the frames of a 60 Hz
  /// display builds its clock at that rate: `ManualMotionClock(frameRate:
  /// 60)`.
  Future<void> runMotionClock(
    ManualMotionClock clock,
    Duration duration,
  ) async {
    final seconds = duration.inMicroseconds / Duration.microsecondsPerSecond;
    final frames = (seconds * clock.frameRate - _frameSlack).ceil();
    for (var i = 0; i < frames; i++) {
      clock.advanceTo(clock.now + 1 / clock.frameRate);
      if (!MotionClock.instance.isIdle) {
        throw TestFailure("as its clock runs it moves on the binding's clock");
      }
      await pump();
    }
  }

  /// Pumps a frame of the tree, then fails when, at [moment], the tree asks
  /// the binding for a frame, moves anything on the binding's clock, or
  /// draws from a motion published on a clock other than [clock].
  Future<void> expectOnMotionClock(
    ManualMotionClock clock,
    String moment,
  ) async {
    await pump();
    if (binding.hasScheduledFrame) {
      throw TestFailure(
        '$moment it asks the binding for frames its clock does not run',
      );
    }
    if (!MotionClock.instance.isIdle) {
      throw TestFailure("$moment it moves on the binding's clock");
    }
    if (drawnClocks.any((drawn) => !identical(drawn, clock))) {
      throw TestFailure('$moment what it draws moves on another clock');
    }
  }

  /// The clocks of what the tree draws from motion now: the frames of its
  /// glass, and every box that draws its child where a motion puts it
  /// ([debugDrawnClocks]).
  List<MotionClock> get drawnClocks => [
    for (final element in find.byWidgetPredicate((_) => true).evaluate()) ...[
      if (element.widget case GlassSurface(
        frame: RenderListenable(:final clock),
      ))
        clock,
      if (element case RenderObjectElement(:final renderObject))
        ...debugDrawnClocks(renderObject),
    ],
  ];
}

// A Duration counts whole microseconds, so a frame given as one may fall
// short of the frame by up to a microsecond.
const double _frameSlack = 1e-3;
