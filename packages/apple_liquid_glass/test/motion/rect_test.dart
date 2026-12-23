import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

const _spring = Spring.response(0.35, dampingRatio: 0.8);
const _tall = Spring.response(0.6);

final class _Frame(final RectAnimation _springs) extends Motion {
  late final rect = own(MotionRect(Rect.zero, animation: _springs));
}

void main() {
  test('one spring for all moves as a MotionValue<Rect>', () {
    final m = _Frame(const RectAnimation.all(_spring));
    final twin = MotionValue<Rect>(Rect.zero, spring: _spring);
    const to = Rect.fromLTWH(20, 40, 100, 60);
    m.rect.retarget(0, to);
    twin.retarget(0, to);
    for (final t in [0.05, 0.2, 0.5]) {
      final a = m.rect.valueAt(t);
      final b = twin.valueAt(t);
      expect(a.left, moreOrLessEquals(b.left, epsilon: 1e-9));
      expect(a.top, moreOrLessEquals(b.top, epsilon: 1e-9));
      expect(a.right, moreOrLessEquals(b.right, epsilon: 1e-9));
      expect(a.bottom, moreOrLessEquals(b.bottom, epsilon: 1e-9));
    }
    expect(m.rect.target, to);
  });

  test("a tracking retarget moves every axis on its spring's tracking "
      'spring, as a tracking MotionValue<Rect> does', () {
    const follow = Spring.response(
      0.2,
      tracking: Spring.response(0.08, dampingRatio: 0.85),
    );
    final m = _Frame(const RectAnimation.all(follow));
    final twin = MotionValue<Rect>(Rect.zero, spring: follow);
    const to = Rect.fromLTWH(20, 40, 100, 60);
    m.rect.retarget(0, to, tracking: true);
    twin.retarget(0, to, tracking: true);
    final a = m.rect.valueAt(0.05);
    final b = twin.valueAt(0.05);
    expect(a.left, moreOrLessEquals(b.left, epsilon: 1e-9));
    expect(a.top, moreOrLessEquals(b.top, epsilon: 1e-9));
    expect(a.width, moreOrLessEquals(b.width, epsilon: 1e-9));
    expect(a.height, moreOrLessEquals(b.height, epsilon: 1e-9));
    final plain = _Frame(const RectAnimation.all(follow));
    plain.rect.retarget(0, to);
    expect(plain.rect.valueAt(0.05).width, lessThan(a.width - 1));
  });

  test("under its motion's Reduce Motion every axis moves on its "
      "spring's reduced form", () {
    const reduced = Spring.response(0.15);
    final m = _Frame(
      const RectAnimation.all(
        Spring.response(0.35, dampingRatio: 0.8, reduced: reduced),
      ),
    )..traits = const MotionTraits(reduceMotion: true);
    final twin = MotionValue<Rect>(Rect.zero, spring: reduced);
    const to = Rect.fromLTWH(20, 40, 100, 60);
    m.rect.retarget(0, to);
    twin.retarget(0, to);
    final a = m.rect.valueAt(0.05);
    final b = twin.valueAt(0.05);
    expect(a.left, moreOrLessEquals(b.left, epsilon: 1e-9));
    expect(a.width, moreOrLessEquals(b.width, epsilon: 1e-9));
    expect(a.height, moreOrLessEquals(b.height, epsilon: 1e-9));
  });

  test('setVelocity gives the center and the size a velocity where they '
      "stand, keeping the target, and velocityAt reads it, as each axis's "
      'MotionValue does', () {
    final m = _Frame(const RectAnimation.all(_spring));
    final center = MotionValue<Offset>(const Offset(10, 20), spring: _spring);
    final width = MotionValue<double>(20, spring: _spring);
    const from = Rect.fromLTWH(0, 10, 20, 20);
    const to = Rect.fromLTWH(100, 40, 60, 40);
    m.rect
      ..snap(0, from)
      ..retarget(0, to)
      ..setVelocity(
        0,
        const RectVelocity(center: Offset(300, -50), size: Size(80, 0)),
      );
    center
      ..retarget(0, to.center)
      ..setVelocity(0, const Offset(300, -50));
    width
      ..retarget(0, to.width)
      ..setVelocity(0, 80);
    for (final t in [0.0, 0.05, 0.2]) {
      final rect = m.rect.valueAt(t);
      expect(rect.center.dx, moreOrLessEquals(center.valueAt(t).dx));
      expect(rect.center.dy, moreOrLessEquals(center.valueAt(t).dy));
      expect(rect.width, moreOrLessEquals(width.valueAt(t)));
      final velocity = m.rect.velocityAt(t);
      expect(
        velocity.center.dx,
        moreOrLessEquals(center.velocityAt(t).dx, epsilon: 1e-9),
      );
      expect(
        velocity.center.dy,
        moreOrLessEquals(center.velocityAt(t).dy, epsilon: 1e-9),
      );
      expect(
        velocity.size.width,
        moreOrLessEquals(width.velocityAt(t), epsilon: 1e-9),
      );
    }
    expect(m.rect.velocityAt(0), isNot(RectVelocity.zero));
    expect(m.rect.target, to);
  });

  test('each axis moves on its own spring', () {
    final m = _Frame(const RectAnimation(center: _spring, height: _tall));
    final height = MotionValue<double>(0, spring: _tall);
    final center = MotionValue<Offset>(Offset.zero, spring: _spring);
    m.rect.retarget(0, const Rect.fromLTWH(0, 0, 80, 80));
    height.retarget(0, 80);
    center.retarget(0, const Offset(40, 40));
    final r = m.rect.valueAt(0.15);
    expect(r.height, moreOrLessEquals(height.valueAt(0.15), epsilon: 1e-9));
    expect(
      r.center.dx,
      moreOrLessEquals(center.valueAt(0.15).dx, epsilon: 1e-9),
    );
    expect(m.rect.restTime(), height.restTime(MotionRest.length));
  });

  test('a rect without an animation of its own moves on the one each '
      'retarget names and asserts on a retarget that names none', () {
    const to = Rect.fromLTWH(20, 40, 100, 60);
    final rect = MotionRect(Rect.zero);
    expect(() => rect.retarget(0, to), throwsAssertionError);
    rect.retarget(0, to, animation: const RectAnimation.all(_spring));
    final twin = MotionValue<Rect>(Rect.zero, spring: _spring)..retarget(0, to);
    expect(rect.valueAt(0.2).left, moreOrLessEquals(twin.valueAt(0.2).left));
  });

  test('a shift moves the whole course at once, a running curve included, '
      'keeping its timing and its speed', () {
    final rect = MotionRect(const Rect.fromLTWH(0, 0, 10, 10));
    rect.retarget(
      0,
      const Rect.fromLTWH(100, 0, 10, 10),
      animation: const RectAnimation.all(TimingCurve.easeInOut(duration: 0.5)),
    );
    final speed = rect.velocityAt(0.25).center;
    rect.shift(Rect.zero, const Rect.fromLTWH(0, 50, 0, 0));
    expect(
      rect.valueAt(0.25).topLeft,
      offsetMoreOrLessEquals(const Offset(50, 50), epsilon: 1e-6),
    );
    expect(
      rect.velocityAt(0.25).center,
      offsetMoreOrLessEquals(speed, epsilon: 1e-6),
    );
    expect(rect.target, const Rect.fromLTWH(100, 50, 10, 10));
    expect(
      rect.valueAt(0.5).topLeft,
      offsetMoreOrLessEquals(const Offset(100, 50), epsilon: 1e-6),
    );
    expect(rect.restsAt(0.5), isTrue);
  });

  test('a curve stacks on the curve a rect runs, whatever its additive '
      'flag, as UIKit stacks geometry', () {
    const curve = TimingCurve.easeInOut(duration: 0.5);
    double e(double t) => Curves.easeInOut.transform((t / 0.5).clamp(0.0, 1.0));
    final m = _Frame(const RectAnimation.all(curve));
    const b = Rect.fromLTWH(100, 0, 10, 10);
    const c = Rect.fromLTWH(100, 200, 10, 10);
    m.rect.retarget(0, b);
    expect(m.rect.valueAt(0.1).left, moreOrLessEquals(100 * e(0.1)));
    m.rect.retarget(0.2, c);
    for (final t in [0.2, 0.3, 0.5, 0.65]) {
      final at = m.rect.valueAt(t);
      expect(at.left, moreOrLessEquals(100 * e(t), epsilon: 1e-9));
      expect(at.top, moreOrLessEquals(200 * e(t - 0.2), epsilon: 1e-9));
    }
    expect(m.rect.valueAt(0.7), c);
  });

  test('a spring that takes a rect over from a curve starts at the speed '
      'the curve had there', () {
    final m = _Frame(const RectAnimation.all(TimingCurve(duration: 0.5)));
    m.rect.retarget(0, const Rect.fromLTWH(100, 0, 40, 10));
    final before = m.rect.velocityAt(0.2);
    expect(before.center.dx, greaterThan(100));
    m.rect.retarget(
      0.2,
      const Rect.fromLTWH(-50, 0, 40, 10),
      animation: const RectAnimation.all(_spring),
    );
    final after = m.rect.velocityAt(0.2);
    expect(after.center.dx, moreOrLessEquals(before.center.dx, epsilon: 1e-3));
    expect(
      after.size.width,
      moreOrLessEquals(before.size.width, epsilon: 1e-3),
    );
  });

  test("each axis waits its own delay on top of the retarget's", () {
    final m = _Frame(const RectAnimation.all(_spring));
    const from = Rect.fromLTWH(0, 0, 40, 40);
    const to = Rect.fromLTWH(100, 200, 140, 90);
    m.rect.snap(0, from);
    m.rect.retarget(
      0,
      to,
      animation: const RectAnimation(
        center: _spring,
        centerDelay: 0.05,
        heightDelay: 0.02,
      ),
      delay: 0.01,
    );
    final width = MotionValue<double>(40, spring: _spring);
    width.retarget(0.01, 140);
    final height = MotionValue<double>(40, spring: _spring);
    height.retarget(0.03, 90);
    final center = MotionValue<Offset>(from.center, spring: _spring);
    center.retarget(0.06, to.center);
    for (final t in [0.02, 0.04, 0.08, 0.3]) {
      final rect = m.rect.valueAt(t);
      expect(rect.width, moreOrLessEquals(width.valueAt(t), epsilon: 1e-9));
      expect(rect.height, moreOrLessEquals(height.valueAt(t), epsilon: 1e-9));
      expect(rect.center.dx, moreOrLessEquals(center.valueAt(t).dx));
    }
    expect(m.rect.valueAt(0.05).center.dx, moreOrLessEquals(20));
    expect(m.rect.valueAt(0.05).center.dy, moreOrLessEquals(20));
    expect(
      const RectAnimation(center: _spring, widthDelay: 0.1),
      isNot(const RectAnimation(center: _spring)),
    );
  });

  test('a delayed retarget is due, and the rect rests after it', () {
    final m = _Frame(const RectAnimation.all(_spring));
    m.rect.retarget(0, const Rect.fromLTWH(0, 0, 10, 10), delay: 0.3);
    expect(m.rect.dueAfter(0), 0.3);
    expect(m.rect.restTime(), isNull);
    m.advance(3);
    expect(m.isSettled, isTrue);
    m.settle();
    expect(m.rect.valueAt(3), const Rect.fromLTWH(0, 0, 10, 10));
  });

  test('a source geometry shifts its rect and keeps its corners and '
      'velocity', () {
    const geometry = SourceGeometry(
      rect: Rect.fromLTWH(10, 20, 30, 40),
      borderRadius: BorderRadius.all(Radius.circular(8)),
      velocity: RectVelocity(center: Offset(100, 0)),
    );
    expect(
      geometry.shift(const Offset(5, -5)),
      const SourceGeometry(
        rect: Rect.fromLTWH(15, 15, 30, 40),
        borderRadius: BorderRadius.all(Radius.circular(8)),
        velocity: RectVelocity(center: Offset(100, 0)),
      ),
    );
    expect(geometry.shift(Offset.zero), same(geometry));
  });

  test('a rect put somewhere moves on with the velocity given, none when '
      'none is, as a value does', () {
    final m = _Frame(const RectAnimation.all(_spring));
    m.rect.retarget(0, const Rect.fromLTWH(100, 0, 10, 10));
    const moving = RectVelocity(center: Offset(300, 0), size: Size(20, 0));
    m.rect.setPresentation(
      0.1,
      const Rect.fromLTWH(50, 0, 10, 10),
      velocity: moving,
    );
    expect(m.rect.valueAt(0.1), const Rect.fromLTWH(50, 0, 10, 10));
    expect(m.rect.velocityAt(0.1), moving);
    m.rect.setPresentation(0.2, const Rect.fromLTWH(60, 0, 10, 10));
    expect(m.rect.velocityAt(0.2), RectVelocity.zero);
    expect(m.rect.target, const Rect.fromLTWH(100, 0, 10, 10));
  });
}
