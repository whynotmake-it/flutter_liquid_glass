import 'dart:math';
import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const spring = Spring.response(0.4, dampingRatio: 0.375);
  const knob = Spring.response(0.3, dampingRatio: 0.99);

  group('MotionValue', () {
    test('moves exactly as the SDK spring simulation', () {
      final value = MotionValue<double>(0);
      value.retarget(0, 10, spring: spring);
      final reference = SpringSimulation(spring.description, 0, 10, 0);
      for (final t in [0.0, 0.01, 0.1, 0.25, 0.6, 2.0]) {
        expect(value.valueAt(t), reference.x(t));
        expect(value.velocityAt(t), reference.dx(t));
      }
    });

    test('a retarget continues from the current value and velocity', () {
      final value = MotionValue<double>(0);
      value.retarget(0, 10, spring: spring);
      final first = SpringSimulation(spring.description, 0, 10, 0);
      value.retarget(0.05, -4);
      final second = SpringSimulation(
        spring.description,
        first.x(0.05),
        -4,
        first.dx(0.05),
      );
      expect(value.valueAt(0.05), first.x(0.05));
      expect(value.velocityAt(0.05), first.dx(0.05));
      for (final t in [0.06, 0.1, 0.4]) {
        expect(value.valueAt(t), second.x(t - 0.05));
        expect(value.velocityAt(t), second.dx(t - 0.05));
      }
    });

    test('a change never reaches back before the previous one', () {
      final value = MotionValue<double>(0);
      value.retarget(0.1, 10, spring: spring);
      value.retarget(0.05, 20);
      final reference = MotionValue<double>(0);
      reference.retarget(0.1, 10, spring: spring);
      reference.retarget(0.1, 20);
      expect(value.valueAt(0.3), reference.valueAt(0.3));
    });

    test('snap puts the value at rest', () {
      final value = MotionValue<double>(0);
      value.retarget(0, 10, spring: spring);
      value.snap(0.1, 3);
      expect(value.valueAt(0.5), 3);
      expect(value.velocityAt(0.5), 0);
      expect(value.target, 3);
    });

    test('setVelocity keeps the position and the target', () {
      final value = MotionValue<double>(0);
      value.retarget(0, 10, spring: knob);
      final at = value.valueAt(0.05);
      value.setVelocity(0.05, 300);
      expect(value.valueAt(0.05), at);
      expect(value.velocityAt(0.05), 300);
      expect(value.target, 10);
    });

    test('setPresentation places the value and keeps the target', () {
      final value = MotionValue<double>(0);
      value.retarget(0, 10, spring: knob);
      value.setPresentation(0.1, 4, velocity: -2);
      expect(value.valueAt(0.1), 4);
      expect(value.velocityAt(0.1), -2);
      expect(value.target, 10);
    });

    test('a changed target pushes by stiffness x impulse x change', () {
      const settle = Spring.response(
        0.6,
        dampingRatio: 0.5,
        impulse: 0.016,
        tracking: Spring.response(0.15, dampingRatio: 0.5),
      );
      final value = MotionValue<double>(0, spring: settle);
      value.retarget(0, 2, spring: settle, tracking: true);
      expect(
        value.velocityAt(0),
        settle.trackingSpring.stiffness * 0.016 * 2,
      );
      final before = value.velocityAt(0.01);
      value.retarget(0.01, 1, spring: settle);
      expect(
        value.velocityAt(0.01) - before,
        moreOrLessEquals(-settle.stiffness * 0.016),
      );
    });

    test('a retarget that names no spring leaves the tracking spring', () {
      const tracking = Spring.response(0.15, dampingRatio: 0.86);
      const settle = Spring.response(0.4, tracking: tracking);
      final value = MotionValue<double>(0, spring: settle);
      value.retarget(0, 10, tracking: true);
      expect(value.spring, settle);
      value.retarget(0.05, 0);
      final reference = MotionValue<double>(0, spring: tracking);
      reference.retarget(0, 10);
      reference.retarget(0.05, 0, spring: settle);
      expect(value.valueAt(0.2), reference.valueAt(0.2));
    });

    test('vector components move exactly as scalars on one spring', () {
      final offset = MotionValue(Offset.zero);
      final x = MotionValue<double>(0);
      final y = MotionValue<double>(0);
      offset.retarget(0, const Offset(10, -30), spring: spring);
      x.retarget(0, 10, spring: spring);
      y.retarget(0, -30, spring: spring);
      offset.retarget(0.07, const Offset(-5, 4));
      x.retarget(0.07, -5);
      y.retarget(0.07, 4);
      for (final t in [0.03, 0.1, 0.33]) {
        expect(offset.valueAt(t), Offset(x.valueAt(t), y.valueAt(t)));
        expect(offset.velocityAt(t), Offset(x.velocityAt(t), y.velocityAt(t)));
      }
    });

    test('a delayed change keeps the course until it is due', () {
      final value = MotionValue<double>(0);
      value.retarget(0, 10, spring: spring);
      value.retarget(0.1, 0, delay: 0.04);
      expect(value.target, 0);
      final undelayed = MotionValue<double>(0);
      undelayed.retarget(0, 10, spring: spring);
      expect(value.valueAt(0.12), undelayed.valueAt(0.12));
      undelayed.retarget(0.14, 0);
      expect(value.valueAt(0.3), undelayed.valueAt(0.3));
      expect(value.restsAt(0.13), isFalse);
    });

    test('a delayed change comes due at its own time, even before any '
        'other change', () {
      final value = MotionValue<double>(0);
      value.retarget(-1, 10, spring: spring, delay: 0.5);
      final undelayed = MotionValue<double>(0);
      undelayed.retarget(-0.5, 10, spring: spring);
      expect(value.valueAt(0.1), undelayed.valueAt(0.1));
    });

    test('a change applies a delayed change that came due before it', () {
      final value = MotionValue<double>(0);
      value.retarget(0, 10, spring: spring, delay: 0.1);
      value.retarget(0.3, 0, spring: spring);
      final undelayed = MotionValue<double>(0);
      undelayed.retarget(0.1, 10, spring: spring);
      undelayed.retarget(0.3, 0, spring: spring);
      expect(value.valueAt(0.4), undelayed.valueAt(0.4));
    });

    test('reach bounds the remaining swing and restsAt ends it', () {
      final value = MotionValue<double>(0);
      value.retarget(0, 100, spring: spring);
      final bound = value.reach(0.2);
      for (var t = 0.2; t < 3; t += 0.01) {
        expect((value.valueAt(t) - 100).abs(), lessThanOrEqualTo(bound + 1e-9));
      }
      expect(value.restsAt(0.2), isFalse);
      expect(value.restsAt(10), isTrue);
      value.settle(10);
      expect(value.valueAt(10), 100);
    });

    test('listeners hear every frame of the motion and its rest', () {
      final clock = ManualMotionClock();
      final value = MotionValue<double>(0, clock: clock);
      final heard = <double>[];
      void listener() => heard.add(value.value);
      value.addListener(listener);
      value.retarget(0, 1, spring: knob);
      expect(heard, isEmpty);
      clock.advanceTo(0.1);
      expect(heard, [value.valueAt(0.1)]);
      clock.advanceTo(2);
      expect(heard.last, 1);
      final frames = heard.length;
      clock.advanceTo(3);
      expect(heard, hasLength(frames));
      value.removeListener(listener);
      value.snap(3, 2);
      clock.advanceTo(4);
      expect(heard, hasLength(frames));
    });

    test('a failing listener is reported and the others still hear', () {
      final clock = ManualMotionClock();
      final value = MotionValue<double>(0, clock: clock);
      final reported = <FlutterErrorDetails>[];
      final original = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = original);
      var heard = 0;
      value.addListener(() => throw StateError('listener'));
      value.addListener(() => heard++);
      value.snap(0, 1);
      clock.advanceTo(0.01);
      expect(heard, 1);
      expect(reported.single.exception, isStateError);
      expect(reported.single.library, 'apple_liquid_glass');
    });

    test('a jump is heard once, in the next frame', () {
      final clock = ManualMotionClock();
      final value = MotionValue<double>(0, clock: clock);
      var calls = 0;
      value.addListener(() => calls++);
      value.snap(0, 5);
      clock.advanceTo(0.01);
      clock.advanceTo(0.02);
      expect(calls, 1);
      expect(value.value, 5);
    });

    test('a snap onto the value where it rests is not heard', () {
      final clock = ManualMotionClock();
      final value = MotionValue<double>(5, clock: clock);
      var calls = 0;
      value.addListener(() => calls++);
      value.snap(0, 5);
      clock.advanceTo(0.01);
      expect(calls, 0);
      withSpring(spring, () => value.target = 8);
      for (var t = 0.02; t < 3; t += 0.01) {
        clock.advanceTo(t);
      }
      expect(value.value, 8);
      final heard = calls;
      value.snap(clock.now, 8);
      clock.advanceTo(3.01);
      expect(calls, heard);
      value.snap(clock.now, 9);
      clock.advanceTo(3.02);
      expect(calls, heard + 1);
    });

    test('a follower may send a resting value somewhere new', () {
      final clock = ManualMotionClock();
      final value = MotionValue<double>(0, clock: clock);
      var sent = false;
      value.addListener(() {
        if (sent) return;
        sent = true;
        value.retarget(clock.now, 10, spring: knob);
      });
      value.snap(0, 1);
      clock.advanceTo(0.01);
      clock.advanceTo(0.1);
      expect(value.value, greaterThan(1));
    });

    test('colors move per channel and clamp to the gamut', () {
      final color = MotionValue(const Color(0xFF000000));
      color.retarget(0, const Color(0xFFFFFFFF), spring: spring);
      final mid = color.valueAt(0.2);
      expect(mid.r, greaterThan(0));
      expect(mid.r, lessThanOrEqualTo(1));
      expect(color.restDistance, MotionRest.opacity);
    });

    test('a type without a converter is refused', () {
      expect(() => MotionValue<String>('a'), throwsArgumentError);
    });
  });

  group('rest', () {
    const springs = [
      Spring.response(0.4, dampingRatio: 0.375),
      Spring.response(0.27, dampingRatio: 0.625),
      Spring.response(0.48, dampingRatio: 0.7),
      Spring.response(0.2749),
      Spring.response(0.6),
      Spring.response(0.3, dampingRatio: 1.4),
    ];
    const tolerances = [MotionRest.length, MotionRest.opacity, 0.0003];

    test('restTime is the first time the remaining swing falls below the '
        'tolerance, and nothing swings further after it', () {
      final random = Random(7);
      for (var n = 0; n < 400; n++) {
        final spring = springs[n % springs.length];
        final tolerance = tolerances[n % tolerances.length];
        final value = MotionValue<double>(0, spring: spring);
        value.setPresentation(
          0,
          (random.nextDouble() - 0.5) * 400,
          velocity: (random.nextDouble() - 0.5) * 4000,
        );
        value.retarget(0, (random.nextDouble() - 0.5) * 50);
        final probe = MotionValue<double>(0, spring: spring);
        probe.setPresentation(
          0,
          value.valueAt(0),
          velocity: value.velocityAt(0),
        );
        probe.retarget(0, value.target);
        final rest = value.restTime(tolerance)!;
        expect(probe.reach(rest), lessThan(tolerance * (1 + 1e-6)));
        for (final rate in [60.0, 120.0]) {
          final phase = random.nextDouble() / rate;
          var frame = phase;
          while (probe.reach(frame) >= tolerance) {
            frame += 1 / rate;
          }
          expect(rest, lessThanOrEqualTo(frame + 1e-9), reason: '$spring');
        }
        for (var s = rest; s < rest + 3; s += 0.01) {
          expect(
            (probe.valueAt(s) - value.target).abs(),
            lessThan(tolerance * (1 + 1e-6)),
          );
        }
      }
    });

    test('the clock declares rest at the rest time, whatever the frames', () {
      for (final rate in [60.0, 120.0, 97.0]) {
        final clock = ManualMotionClock(frameRate: rate);
        final value = MotionValue<double>(0, clock: clock);
        value.addListener(() {});
        value.retarget(0, 10, spring: spring);
        final rest = value.restTime()!;
        while (clock.now < rest + 0.1) {
          clock.advanceTo(clock.frameTime + 1 / rate);
        }
        expect(value.value, 10);
        expect(value.restTime(), rest);
      }
    });

    List<double> landing(
      ManualMotionClock clock,
      MotionValue<double> value,
      double target,
      Spring spring,
    ) {
      final heard = <double>[];
      value.addListener(() => heard.add(value.value));
      value.retarget(clock.now, target, spring: spring);
      for (var i = 0; i < 120; i++) {
        clock.advanceTo(clock.frameTime + 1 / 60);
      }
      return heard;
    }

    test('a plain double lands a 0..1 move without a last step', () {
      for (final spring in [Spring.snappy, Spring.smooth, Spring.bouncy]) {
        final clock = ManualMotionClock();
        final heard = landing(
          clock,
          MotionValue<double>(0, clock: clock),
          1,
          spring,
        );
        expect(heard.last, 1);
        expect(
          (heard.last - heard[heard.length - 2]).abs(),
          lessThan(0.005),
          reason: '$spring',
        );
      }
    });

    test('so does one owned by a motion that names no rest', () {
      final clock = ManualMotionClock();
      final value = MotionValue<double>(0);
      _Adopter(clock).adopt(value);
      final heard = landing(clock, value, 1, Spring.snappy);
      expect(heard.last, 1);
      expect((heard.last - heard[heard.length - 2]).abs(), lessThan(0.005));
    });

    test('a plain double aimed again every frame rests when its first move '
        'would', () {
      for (final spring in [Spring.snappy, Spring.smooth]) {
        final value = MotionValue<double>(0, spring: spring);
        value.retarget(0, 1);
        final first = value.restTime()!;
        for (var t = 1 / 60; t < first; t += 1 / 60) {
          value.retarget(t, 1);
          expect(
            value.restTime(),
            lessThanOrEqualTo(first + 1e-6),
            reason: '$spring at $t',
          );
        }
      }
    });

    test('a plain double moved 50 or more rests as a length does', () {
      final value = MotionValue<double>(0, spring: Spring.snappy)
        ..retarget(0, 120);
      final length = MotionValue<double>(
        0,
        spring: Spring.snappy,
        converter: MotionConverter.length,
      )..retarget(0, 120);
      expect(value.restDistance, MotionRest.length);
      expect(value.restTime(), length.restTime());
    });

    test('a plain double nudged by a hair rests at once', () {
      final value = MotionValue<double>(0, spring: Spring.snappy)
        ..retarget(0, 0.00004);
      expect(value.restTime(), 0);
    });

    test('a plain double forgets its swing once it rests, and a given rest '
        'stays', () {
      final value = MotionValue<double>(0, spring: Spring.snappy)
        ..retarget(0, 120);
      value.settle(value.restTime()!);
      value.retarget(value.restTime()!, 121);
      expect(value.restDistance, lessThan(MotionRest.length / 10));
      final given = MotionValue<double>(0, restDistance: () => 0.5)
        ..retarget(0, 1);
      expect(given.restDistance, 0.5);
    });

    test('a command stamped before a declared rest starts from the course at '
        'its own time', () {
      final clock = ManualMotionClock();
      final value = MotionValue<double>(0, clock: clock);
      final twin = MotionValue<double>(0);
      value.addListener(() {});
      value.retarget(0, 10, spring: spring);
      twin.retarget(0, 10, spring: spring);
      final rest = value.restTime()!;
      while (clock.now < rest + 0.05) {
        clock.advanceTo(clock.frameTime + 1 / 120);
      }
      final stamp = rest - 0.02;
      value.retarget(stamp, -5, spring: knob);
      twin.retarget(stamp, -5, spring: knob);
      for (final t in [stamp, stamp + 0.03, stamp + 0.3]) {
        expect(value.valueAt(t), twin.valueAt(t));
        expect(value.velocityAt(t), twin.velocityAt(t));
      }
    });

    test('a declaration only rounds what is read from its time on', () {
      final value = MotionValue<double>(0);
      value.retarget(0, 10, spring: spring);
      final rest = value.restTime()!;
      final before = value.valueAt(rest - 0.01);
      value.restFrom(rest);
      expect(value.valueAt(rest - 0.01), before);
      expect(value.valueAt(rest), 10);
      expect(value.velocityAt(rest + 1), 0);
      expect(value.restsAt(rest), isTrue);
    });

    test('a curve is due until it starts, owned or not', () {
      final value = MotionValue<double>(0)
        ..animate(0, 1, animation: const TimingCurve.linear(duration: 1))
        ..animate(
          0,
          2,
          animation: const TimingCurve.linear(duration: 1),
          delay: 0.5,
        );
      expect(value.dueAfter(0.2), 0.5);
      expect(value.dueAfter(0.6), isNull);
      expect(value.settledAt(1.6), isTrue);
    });

    test('a pending delayed change has no rest time yet', () {
      final value = MotionValue<double>(0);
      value.retarget(0, 10, spring: spring, delay: 0.2);
      expect(value.restTime(), isNull);
      expect(value.dueAfter(0), 0.2);
      expect(value.restsAt(0.1), isTrue);
    });

    test('an owned value inherits its owner clock', () {
      final clock = ManualMotionClock();
      final owner = _ClockedOwner(clock: clock);
      expect(owner.x.clock, same(clock));
    });
  });

  test('a value leaves the clock it followed when its owner changes', () {
    final first = ManualMotionClock();
    final second = ManualMotionClock();
    final from = _Adopter(first);
    final to = _Adopter(second);
    final value = MotionValue<double>(0);
    void listener() {}
    from.adopt(value);
    value
      ..animate(0, 1, animation: const TimingCurve.linear(duration: 1))
      ..addListener(listener);
    expect(first.isIdle, isFalse);

    from.release(value);
    to.adopt(value);
    value.removeListener(listener);
    expect(first.isIdle, isTrue);
    expect(second.isIdle, isTrue);
  });

  test('commands write their components into the same two lists, a drag '
      'aiming a value every frame allocates none', () {
    final converter = _Recording();
    final value = MotionValue<double>(0, converter: converter);
    converter.outs.clear();
    for (var i = 1; i <= 5; i++) {
      value.retarget(i * 0.1, i * 10.0, tracking: true);
    }
    value
      ..setPresentation(0.6, 3, velocity: 1)
      ..shift(0, 1)
      ..snap(0.7, 2);
    expect(converter.outs, hasLength(10));
    expect((Set<List<double>>.identity()..addAll(converter.outs)).length, 2);
  });

  test('a delayed change keeps its target while later commands write their '
      'components', () {
    final value = MotionValue<double>(0);
    value.retarget(0, 10, delay: 0.5);
    value
      ..setVelocity(0.1, 5)
      ..shift(0, 1);
    expect(value.target, 11);
    expect(value.valueAt(5), moreOrLessEquals(11, epsilon: 1e-3));
  });
}

final class _Recording() extends MotionConverter<double> {
  final outs = <List<double>>[];

  @override
  int get dimensions => 1;

  @override
  double restFor(double swing) => 1e-3;

  @override
  void write(double value, List<double> out) {
    outs.add(out);
    out[0] = value;
  }

  @override
  double read(List<double> values) => values[0];
}

final class _ClockedOwner({super.clock}) extends Motion {
  late final x = own(MotionValue<double>(0));
}

final class _Adopter(MotionClock clock) extends Motion {
  this : super(clock: clock);

  void adopt(MotionPart part) => own(part);

  void release(MotionPart part) => disown(part);
}
