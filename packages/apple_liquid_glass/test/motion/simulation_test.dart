import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';

final class const _Glide({final double duration = 1}) extends MotionSimulation {
  @override
  Simulation simulate(double from, double to, double velocity) =>
      _GlideSimulation(from, to, velocity, duration);
}

final class _GlideSimulation(
  final double from,
  final double to,
  final double velocity,
  final double duration,
) extends Simulation {
  @override
  double x(double time) {
    final s = (time / duration).clamp(0.0, 1.0);
    final s2 = s * s;
    final s3 = s2 * s;
    return (2 * s3 - 3 * s2 + 1) * from +
        (s3 - 2 * s2 + s) * duration * velocity +
        (-2 * s3 + 3 * s2) * to;
  }

  @override
  double dx(double time) {
    if (time >= duration) return 0;
    final s = (time / duration).clamp(0.0, 1.0);
    final s2 = s * s;
    return ((6 * s2 - 6 * s) * from +
            (3 * s2 - 4 * s + 1) * duration * velocity +
            (-6 * s2 + 6 * s) * to) /
        duration;
  }

  @override
  bool isDone(double time) => time >= duration;
}

final class const _Steady() extends MotionSimulation {
  @override
  Simulation simulate(double from, double to, double velocity) =>
      _SteadySimulation(from, to, 10);
}

final class _SteadySimulation(
  final double from,
  final double to,
  final double speed,
) extends Simulation {
  double get _direction => to < from ? -1 : 1;

  @override
  double x(double time) => from + _direction * speed * time;

  @override
  double dx(double time) => _direction * speed;

  @override
  bool isDone(double time) => speed * time >= (to - from).abs();
}

final class const _Square() extends Curve {
  @override
  double transformInternal(double t) => t * t;
}

final class _Fade() extends Motion {
  late final value = own(MotionValue<double>(0));
}

void main() {
  test('a value runs an app simulation from where it stands to its target '
      'and rests once it is done', () {
    final m = _Fade();
    final glide = _GlideSimulation(0, 10, 0, 1);
    m.value.animate(0, 10, animation: const _Glide());
    for (final t in [0.1, 0.4, 0.75]) {
      expect(m.value.valueAt(t), moreOrLessEquals(glide.x(t), epsilon: 1e-9));
      expect(
        m.value.velocityAt(t),
        moreOrLessEquals(glide.dx(t), epsilon: 1e-9),
      );
    }
    expect(m.value.restTime(), moreOrLessEquals(1, epsilon: 1e-6));
    expect(m.value.restsAt(0.9), isFalse);
    expect(m.value.reach(0.5), double.infinity);
    m.advance(1.01);
    expect(m.isSettled, isTrue);
    expect(m.value.valueAt(1.2), 10);
    expect(m.value.reach(1.2), 0);

    final short = _Fade();
    short.value.animate(0, 10, animation: const _Glide(duration: 0.3));
    expect(short.value.restTime(), moreOrLessEquals(0.3, epsilon: 1e-6));
    final curved = _Fade();
    curved.value.animate(0, 10, animation: const TimingCurve(duration: 0.3));
    expect(short.value.restDistance, curved.value.restDistance);
    short.value.animate(1, 1000, animation: const TimingCurve(duration: 0.1));
    short.value.animate(2, 1010, animation: const _Glide(duration: 0.3));
    expect(short.value.restDistance, curved.value.restDistance);
  });

  test('a start keeps the swing of a value in flight and measures afresh '
      'from one at rest, whatever its kind', () {
    final m = _Fade();
    m.value.animate(0, 10, animation: const Spring.response(0.5));
    final moving = m.value.restDistance;
    m.value.animate(0.2, m.value.valueAt(0.2) + 1, animation: const _Glide());
    expect(m.value.restDistance, moving);

    final rested = _Fade();
    rested.value.animate(0, 1000, animation: const TimingCurve(duration: 0.1));
    rested.value.animate(2, 1001, animation: const Spring.response(0.5));
    final one = _Fade();
    one.value.animate(0, 1, animation: const Spring.response(0.5));
    expect(rested.value.restDistance, one.value.restDistance);
  });

  test('a simulation takes over a spring at its place and velocity, and a '
      'spring takes it over the same way', () {
    final m = _Fade();
    const spring = Spring.response(0.4, dampingRatio: 0.8);
    m.value.animate(0, 10, animation: spring);
    final y = m.value.valueAt(0.2);
    final v = m.value.velocityAt(0.2);
    m.value.animate(0.2, 4, animation: const _Glide());
    final glide = _GlideSimulation(y, 4, v, 1);
    expect(m.value.valueAt(0.2), moreOrLessEquals(y, epsilon: 1e-9));
    expect(m.value.velocityAt(0.2), moreOrLessEquals(v, epsilon: 1e-9));
    expect(m.value.valueAt(0.7), moreOrLessEquals(glide.x(0.5), epsilon: 1e-9));
    expect(m.value.restTime(), moreOrLessEquals(1.2, epsilon: 1e-6));

    final y2 = m.value.valueAt(0.5);
    final v2 = m.value.velocityAt(0.5);
    m.value.animate(0.5, 0, animation: spring);
    expect(m.value.valueAt(0.5), moreOrLessEquals(y2, epsilon: 1e-9));
    expect(m.value.velocityAt(0.5), moreOrLessEquals(v2, epsilon: 1e-9));
  });

  test('an additive curve sums with a simulation still running; a plain one '
      'takes the value over from where it is', () {
    final glide = _GlideSimulation(0, 10, 0, 1);
    final m = _Fade();
    m.value.animate(0, 10, animation: const _Glide());
    m.value.animate(
      0.5,
      20,
      animation: const TimingCurve.linear(duration: 1, additive: true),
    );
    expect(
      m.value.valueAt(0.75),
      moreOrLessEquals(glide.x(0.75) + 10 * 0.25, epsilon: 1e-9),
    );
    expect(m.value.restTime(), 1.5);

    final plain = _Fade();
    plain.value.animate(0, 10, animation: const _Glide());
    final y = plain.value.valueAt(0.5);
    plain.value.animate(
      0.5,
      0,
      animation: const TimingCurve.linear(duration: 0.5),
    );
    expect(plain.value.valueAt(0.75), moreOrLessEquals(y / 2, epsilon: 1e-9));
    expect(plain.value.restTime(), 1);
  });

  test('a delayed simulation starts from the place and velocity the value '
      'has when it is due', () {
    final m = _Fade();
    const spring = Spring.response(0.4, dampingRatio: 0.8);
    m.value.animate(0, 10, animation: spring);
    m.value.animate(0, 0, animation: const _Glide(), delay: 0.3);
    expect(m.value.restTime(), isNull);
    final probe = _Fade();
    probe.value.animate(0, 10, animation: spring);
    final y = probe.value.valueAt(0.3);
    final v = probe.value.velocityAt(0.3);
    final glide = _GlideSimulation(y, 0, v, 1);
    expect(m.value.valueAt(0.2), probe.value.valueAt(0.2));
    expect(m.value.valueAt(0.8), moreOrLessEquals(glide.x(0.5), epsilon: 1e-9));
    expect(m.value.restTime(), moreOrLessEquals(1.3, epsilon: 1e-6));
  });

  test('each component stands at its target once its own simulation is '
      'done', () {
    final clock = ManualMotionClock();
    final p = MotionValue<Offset>(Offset.zero, clock: clock);
    p.animate(0, const Offset(10, 40), animation: const _Steady());
    expect(p.valueAt(0.5), const Offset(5, 5));
    expect(p.valueAt(2), const Offset(10, 20));
    expect(p.velocityAt(2), const Offset(0, 10));
    expect(p.restTime(), moreOrLessEquals(4, epsilon: 1e-6));
    expect(p.restsAt(3), isFalse);
    expect(p.valueAt(4.5), const Offset(10, 40));
  });

  test('a simulation takes over a running curve or simulation from its '
      'place and velocity', () {
    final m = _Fade();
    m.value.animate(0, 10, animation: const TimingCurve.linear(duration: 1));
    m.value.animate(0.5, 0, animation: const _Glide());
    var glide = _GlideSimulation(5, 0, 10, 1);
    expect(m.value.valueAt(0.5), moreOrLessEquals(5, epsilon: 1e-9));
    expect(m.value.velocityAt(0.5), moreOrLessEquals(10, epsilon: 1e-9));
    expect(m.value.valueAt(1), moreOrLessEquals(glide.x(0.5), epsilon: 1e-9));
    expect(m.value.restTime(), moreOrLessEquals(1.5, epsilon: 1e-6));

    final y = m.value.valueAt(1);
    final v = m.value.velocityAt(1);
    m.value.animate(1, 8, animation: const _Glide());
    glide = _GlideSimulation(y, 8, v, 1);
    expect(m.value.velocityAt(1), moreOrLessEquals(v, epsilon: 1e-9));
    expect(m.value.valueAt(1.5), moreOrLessEquals(glide.x(0.5), epsilon: 1e-9));
    expect(m.value.restTime(), moreOrLessEquals(2, epsilon: 1e-6));
  });

  test('settling a value keeps a simulation that still runs', () {
    final m = _Fade();
    m.value.animate(0, 10, animation: const _Glide());
    m.value.settle(0.5);
    expect(m.value.valueAt(0.5), moreOrLessEquals(5, epsilon: 1e-9));
    expect(m.value.restsAt(0.5), isFalse);
  });

  test('an animator runs a simulation from 0 to 1, scaled to its time', () {
    final clock = ManualMotionClock();
    final x = MotionValue<double>(0, clock: clock);
    final animator = MotionAnimator(
      animation: const _Glide(duration: 0.5),
      clock: clock,
    )..addAnimation<double>(x, 100);
    addTearDown(animator.dispose);
    expect(animator.duration, moreOrLessEquals(0.5, epsilon: 1e-6));
    animator.start();
    clock.advanceTo(0.125);
    final glide = _GlideSimulation(0, 1, 0, 0.5);
    expect(x.value, moreOrLessEquals(100 * glide.x(0.125), epsilon: 1e-3));
    clock.advanceTo(0.6);
    expect(x.value, 100);
  });

  test('a transaction completion waits for a simulation to be done', () {
    final clock = ManualMotionClock();
    final x = MotionValue<double>(0, clock: clock);
    final ends = <bool>[];
    withAnimation(
      const _Glide(duration: 0.5),
      () => x.target = 1,
      completion: ends.add,
    );
    clock.advanceTo(0.4);
    expect(ends, isEmpty);
    clock.advanceTo(0.6);
    expect(ends, [true]);
  });

  test("an app's curve gives its velocity by differences, rests at its "
      'duration and runs an animator', () {
    const curve = TimingCurve(duration: 1, curve: _Square());
    expect(curve.progressVelocityAt(0.5), moreOrLessEquals(1, epsilon: 1e-6));

    final m = _Fade();
    m.value.animate(0, 10, animation: curve);
    expect(m.value.velocityAt(0.5), moreOrLessEquals(10, epsilon: 1e-4));
    expect(m.value.restTime(), 1);

    final clock = ManualMotionClock();
    final x = MotionValue<double>(0, clock: clock);
    final animator = MotionAnimator(animation: curve, clock: clock)
      ..addAnimation<double>(x, 100);
    addTearDown(animator.dispose);
    animator.start();
    clock.advanceTo(0.5);
    expect(x.value, moreOrLessEquals(25, epsilon: 1e-9));
  });
}
