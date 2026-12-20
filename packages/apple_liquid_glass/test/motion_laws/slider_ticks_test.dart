import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion_laws/slider_motion.dart';
import 'package:flutter_test/flutter_test.dart';

// A slider 300 wide whose thumb a finger takes at its center and moves to
// [to], a share of the width away from where it started.
double _dragged(SliderMotion motion, double from, double to) {
  final x = motion.thumbCenter;
  motion.pointerDown(0, x);
  motion.pointerMove(0.016, x + 20);
  motion.pointerMove(0.032, x + 10 + (to - from) * motion.width);
  return motion.value;
}

void main() {
  SliderMotion slider({double value = 0.3}) => SliderMotion(
    width: 300,
    value: value,
    ticks: 5,
    clock: ManualMotionClock(frameRate: 60),
  );

  test('with snapsToTicks off the value tracks the finger and a tick '
      'takes it only within 0.05 of the track', () {
    final free = slider()..snapsToTicks = false;
    expect(_dragged(free, 0.25, 0.38), moreOrLessEquals(0.38, epsilon: 1e-9));
    final caught = slider()..snapsToTicks = false;
    expect(_dragged(caught, 0.25, 0.46), 0.5);
    final snapping = slider();
    expect(_dragged(snapping, 0.25, 0.38), 0.5);
  });

  test('enabled bounds stop a drag short of the track ends', () {
    final bounded = slider()
      ..snapsToTicks = false
      ..enabledMin = 0.2
      ..enabledMax = 0.6;
    expect(_dragged(bounded, 0.25, 0.9), moreOrLessEquals(0.6));
    final low = slider()
      ..snapsToTicks = false
      ..enabledMin = 0.15
      ..enabledMax = 0.6;
    expect(_dragged(low, 0.25, 0.05), moreOrLessEquals(0.15));
  });

  test('a slider made stepped shows its dragged value at the nearest stop, '
      'without a flex of the lens', () {
    final motion = SliderMotion(
      width: 300,
      value: 0.2,
      clock: ManualMotionClock(frameRate: 120),
    );
    motion.advance(0);
    final x = motion.thumbCenter;
    motion.pointerDown(0.1, x);
    motion.pointerMove(0.2, x + SliderMotion.panSlop);
    // Two still moves: the pan's speed is its newest two moves.
    for (final t in const [0.3, 0.35, 0.4]) {
      motion.pointerMove(t, x + SliderMotion.panSlop + 0.5 * 300);
    }
    motion.pointerUp(0.4, x + SliderMotion.panSlop + 0.5 * 300);
    for (var i = 1; i <= 120; i++) {
      motion.advance(0.4 + i / 120);
    }
    expect(motion.value, closeTo(0.7, 1e-9));
    motion.ticks = 5;
    motion.advance(1.5);
    expect(motion.position, closeTo(0.75, 1e-9));
    expect(motion.thumbCenter, closeTo(18.5 + 0.75 * motion.travel, 1e-9));
    for (var i = 1; i <= 40; i++) {
      motion.advance(1.5 + i / 120);
      expect(motion.lens.scaleX(motion.now), closeTo(1, 1e-10));
    }
  });
}
