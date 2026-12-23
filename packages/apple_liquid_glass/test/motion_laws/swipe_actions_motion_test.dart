import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('past the strip of a row without a full swipe the content saturates '
      'as iOS 27 pulls it (swipe actions passport, elastic stretch)', () {
    final motion = SwipeActionsMotion(clock: ManualMotionClock())
      ..rowWidth = 370
      ..trailingButtons = const [63.33, 63.33]
      ..trailingCount = 2
      ..trailingFullSwipe = false;
    final strip = motion.stripWidth(side: GlassSwipeSide.trailing);
    expect(strip, closeTo(156.67, 0.01));
    motion.grab(0);
    const measured = [
      (31.3, 11.7),
      (70.3, 20.0),
      (105.3, 26.3),
      (133.3, 31.0),
      (138.3, 31.5),
    ];
    var t = 0.0;
    for (final (excess, pull) in measured) {
      t += 0.1;
      motion.drag(t, -(strip + excess));
      expect(
        -motion.offset.valueAt(t) - strip,
        closeTo(pull, 0.65),
        reason: 'excess $excess',
      );
    }
  });

  test('a full swipe commits where UIKit sets it: a destructive first '
      'action short of the row by its insets and 64, 29 leading; another '
      'at 0.525 of the row, at least 20 past its open strip', () {
    final motion = SwipeActionsMotion(clock: ManualMotionClock(frameRate: 60))
      ..rowWidth = 370
      ..trailingButtons = const [60]
      ..trailingCount = 1
      ..leadingButtons = const [72.98, 72.98]
      ..leadingCount = 2
      ..trailingDestructive = true;
    // The two commits measured on a 370 point row.
    expect(
      motion.commitDistance(side: GlassSwipeSide.trailing),
      closeTo(284.33, 1e-9),
    );
    expect(
      motion.commitDistance(side: GlassSwipeSide.leading),
      closeTo(195.96, 1e-9),
    );
    motion
      ..trailingDestructive = false
      ..leadingDestructive = true;
    expect(
      motion.commitDistance(side: GlassSwipeSide.trailing),
      closeTo(0.525 * 370, 1e-9),
    );
    expect(
      motion.commitDistance(side: GlassSwipeSide.leading),
      closeTo(370 - 21.67 - 29, 1e-9),
    );
  });

  test('a row released to open starts at the release speed toward its '
      'strip, at most 200 widths of the distance left a second, and none '
      'from a finger moving back', () {
    final clock = ManualMotionClock(frameRate: 60);
    SwipeActionsMotion row() => SwipeActionsMotion(clock: clock)
      ..rowWidth = 402
      ..trailingButtons = const [50]
      ..trailingCount = 1
      ..trailingFullSwipe = false;
    final back = row()
      ..grab(0)
      ..drag(0.05, -40);
    expect(
      back.release(0.05, 30, canPerform: true).release,
      SwipeRelease.opens,
    );
    expect(back.offset.velocityAt(0.05), 0);
    final fast = row()
      ..grab(0)
      ..drag(0.05, -40);
    fast.release(0.05, -100000, canPerform: true);
    // 30 points left to the 70 point strip.
    expect(fast.offset.velocityAt(0.05), closeTo(-200 * 30, 1e-6));
  });

  group('a release goes as UIKit 27.2 swipe handler decides it '
      '(swipe actions passport, release velocity and the far-edge commit)', () {
    final clock = ManualMotionClock(frameRate: 60);
    // The probe's row: 370 wide, a destructive Delete and Archive at 69.67,
    // open at 169.33, committing at 284.33.
    SwipeActionsMotion row() => SwipeActionsMotion(clock: clock)
      ..rowWidth = 370
      ..trailingButtons = const [69.665, 69.665]
      ..trailingCount = 2
      ..trailingDestructive = true;

    SwipeRelease released(
      List<double> moves,
      double velocity, {
      SwipeActionsMotion? motion,
    }) {
      final m = motion ?? row();
      m.grab(clock.now);
      for (final move in moves) {
        m.drag(clock.now, move);
      }
      return m.release(clock.now, velocity, canPerform: true).release;
    }

    test('faster than 50 points a second the direction decides, whatever '
        'the offset: the probe opens 35 points out, held, at -285.5', () {
      expect(
        row().stripWidth(side: GlassSwipeSide.trailing),
        closeTo(169.33, 0.01),
      );
      expect(released([-35], -285.5), SwipeRelease.opens);
      expect(released([-95], -200), SwipeRelease.opens);
      expect(released([-150], 300), SwipeRelease.closes);
      expect(released([-30], -51), SwipeRelease.opens);
      expect(released([-150], 51), SwipeRelease.closes);
    });

    test('at 50 points a second or slower the offset decides: open past '
        'half the strip, closed short of it, whatever the last move', () {
      expect(released([-120, -90], 0), SwipeRelease.opens);
      expect(released([-120, -90], 50), SwipeRelease.opens);
      expect(released([-80], -50), SwipeRelease.closes);
      expect(released([-60, -80], 0), SwipeRelease.closes);
      SwipeActionsMotion leading() => row()
        ..leadingButtons = const [54.67, 54.67]
        ..leadingCount = 2;
      expect(released([90], 0, motion: leading()), SwipeRelease.opens);
      expect(released([60], 0, motion: leading()), SwipeRelease.closes);
      expect(released([60], 400, motion: leading()), SwipeRelease.opens);
    });

    test('a full swipe commits only on a move that reaches 284.33: a 3000 '
        'point a second release whose last move stood at 261.67 opens, one '
        'whose move reached 295.67 performs', () {
      expect(released([-200, -261.67], -2536), SwipeRelease.opens);
      expect(released([-200, -295.67], -3572), SwipeRelease.performs);
      expect(released([-200, -284.33], 0), SwipeRelease.performs);
    });

    test('a full swipe brought back under its commit goes by the same '
        'rule, its 50.33 point step kept: moving back it closes, held where '
        'the row would open it opens', () {
      expect(released([-320, -160], 400), SwipeRelease.closes);
      expect(released([-320, -160], 0), SwipeRelease.opens);
      expect(released([-320, -40], 0), SwipeRelease.opens);
      expect(released([-320, -30], 0), SwipeRelease.closes);
    });
  });
}
