import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/frames.dart';

final class _Filling({required final double seconds}) extends Motion {
  this;

  late final fill = own(
    MotionValue<double>(0, converter: MotionConverter.length),
  );
  late final other = own(MotionValue<double>(0));

  void start(double t) {
    advance(t);
    fill.animate(t, 100, animation: TimingCurve.linear(duration: seconds));
  }

  void react(double t) => at(t, (_) {});
}

MotionValue<double> _length() =>
    MotionValue<double>(0, converter: MotionConverter.length);

void main() {
  group('a value on a linear curve wakes', () {
    test('when it has moved as far as it rests within', () {
      final value = _length()
        ..animate(0, 10, animation: const TimingCurve.linear(duration: 100));
      expect(value.wakeAt(0), moreOrLessEquals(1));
      expect(value.wakeAt(7.5), moreOrLessEquals(8.5));
      expect(value.wakeAt(99.5), 100, reason: 'the end of the curve');
      expect(value.wakeAt(100), isNull);
    });

    test('for the fastest of its components', () {
      final value = MotionValue<Offset>(Offset.zero)
        ..animate(
          0,
          const Offset(1, -20),
          animation: const TimingCurve.linear(duration: 100),
        );
      expect(value.wakeAt(0), moreOrLessEquals(0.5));
    });

    test('for the sum of its additive curves, each to its start or end', () {
      const slow = TimingCurve.linear(duration: 100, additive: true);
      final value = _length()
        ..animate(0, 10, animation: slow)
        ..animate(0, 20, animation: slow, delay: 2.25);
      expect(value.wakeAt(1), moreOrLessEquals(2));
      expect(value.wakeAt(2), moreOrLessEquals(2.25));
      expect(value.wakeAt(3), moreOrLessEquals(3.5));
    });

    test('at the change it waits for, where that comes first', () {
      final value = _length()
        ..animate(0, 10, animation: const TimingCurve.linear(duration: 100))
        ..retarget(0, 0, delay: 0.25);
      expect(value.wakeAt(0), 0.25);
    });

    test('in the next frame while its unit is not known, or a curve bends, or '
        'a spring still moves it', () {
      const linear = TimingCurve.linear(duration: 10, additive: true);
      final unknown = MotionValue<double>(0)..animate(0, 1, animation: linear);
      expect(unknown.wakeAt(0), lessThan(0.002));
      final bent = _length()
        ..animate(
          0,
          1,
          animation: const TimingCurve(duration: 100, curve: Curves.easeIn),
        );
      expect(bent.wakeAt(1), isNull);
      final sprung = _length()
        ..retarget(0, 50)
        ..animate(0.01, 60, animation: linear);
      expect(sprung.wakeAt(0.02), isNull);
    });
  });

  test('a motion wakes for its slowest step, its next reaction or in the next '
      'frame, whichever is first', () {
    final motion = _Filling(seconds: 100)..start(0);
    expect(motion.wakeTime, moreOrLessEquals(0.1));
    motion.react(3);
    motion.advance(2.95);
    expect(motion.wakeTime, 3);
    motion.other.retarget(2.95, 1);
    expect(motion.wakeTime, isNull);
  });

  testWidgets('a slow curve asks for the frames it moves in and ends on time', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    final value = MotionValue<double>(0, converter: MotionConverter.length);
    final heard = <double>[];
    value
      ..addListener(() => heard.add(value.value))
      ..animate(
        value.clock.now,
        2,
        animation: const TimingCurve.linear(duration: 4),
      );
    final frames = await framesDrawn(tester, count: 187);
    expect(frames, inInclusiveRange(14, 17));
    for (var i = 1; i < heard.length; i++) {
      expect(heard[i] - heard[i - 1], inInclusiveRange(0.09, 0.12));
    }
    await framesDrawn(tester, count: 70);
    expect(heard.last, 2);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
