import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion_laws/navigation_motion.dart';
import 'package:flutter_test/flutter_test.dart';

// A push's start speed over a whole width, in widths a second.
const _pushSpeed = 8.77;

PageSlideMotion _pushed({bool crossFades = false}) {
  final motion = PageSlideMotion(clock: ManualMotionClock(frameRate: 60))
    ..traits = MotionTraits(reduceMotion: crossFades);
  motion.open(0);
  motion.start(0);
  return motion;
}

double _speed(PageSlideMotion motion, double t) {
  const h = 1e-4;
  motion.advance(t);
  final at = motion.progress;
  motion.advance(t + h);
  return (motion.progress - at) / h;
}

void main() {
  test('a pop asked mid-push turns the page around where it is, from 8.77 '
      'times the share of the width it has left', () {
    final motion = _pushed();
    motion.advance(0.1);
    final at = motion.progress;
    expect(at, inInclusiveRange(0.6, 0.9));
    motion.leave(0.1);
    expect(
      _speed(motion, 0.1),
      moreOrLessEquals(-_pushSpeed * at, epsilon: 0.1),
    );
  });

  test('a pop asked before the push starts waits for it: the push runs in '
      'full, then the pop from rest, as iOS queues them', () {
    final motion = PageSlideMotion(clock: ManualMotionClock(frameRate: 60));
    double? deferred;
    motion
      ..onDeferredLeave = ((t) => deferred = t)
      ..open(0);
    expect(motion.awaitsStart, isTrue);
    expect(motion.leave(0), isTrue);
    expect(motion.presence, PresenceStatus.leaving);
    motion.advance(0.01);
    expect(motion.presence, PresenceStatus.leaving);
    expect(motion.awaitsStart, isTrue);
    motion.start(0.02);
    expect(motion.awaitsStart, isFalse);
    expect(_speed(motion, 0.02), moreOrLessEquals(_pushSpeed, epsilon: 0.1));
    var t = 0.02;
    var atPop = 0.0;
    while (deferred == null && t < 3) {
      t += 1e-3;
      motion.advance(t);
      atPop = motion.progress;
      expect(motion.presence, PresenceStatus.leaving);
    }
    final end = deferred!;
    expect(end, greaterThan(0.3));
    expect(atPop, moreOrLessEquals(1, epsilon: 1e-2));
    expect(_speed(motion, t), moreOrLessEquals(-_pushSpeed, epsilon: 0.5));
    motion.advance(end + 3);
    expect(motion.progress, moreOrLessEquals(0, epsilon: 1e-3));
    expect(motion.presence, PresenceStatus.hidden);
  });

  test('a page shown in place serves a leave that waited for it at once', () {
    final motion = PageSlideMotion(clock: ManualMotionClock(frameRate: 60));
    double? deferred;
    motion
      ..onDeferredLeave = ((t) => deferred = t)
      ..open(0)
      ..leave(0)
      ..showInPlace(0.02);
    expect(deferred, 0.02);
    expect(motion.presence, PresenceStatus.leaving);
    motion.advance(3);
    expect(motion.presence, PresenceStatus.hidden);
  });

  test('a finger catches a page returning from a let-go pop where it is', () {
    final motion = _pushed();
    motion.advance(1);
    expect(motion.hold(1), moreOrLessEquals(0, epsilon: 1e-3));
    motion.drag(1, 0.3);
    motion.release(1, pops: false, velocity: 0);
    motion.advance(1.05);
    final at = motion.progress;
    expect(at, inExclusiveRange(0.7, 1));
    expect(motion.takesSwipe, isTrue);
    final out = motion.hold(1.05);
    expect(out, moreOrLessEquals(1 - at));
    motion.drag(1.05, out);
    motion.advance(1.05);
    expect(motion.progress, moreOrLessEquals(at));
    motion.drag(1.06, out + 0.1);
    motion.advance(1.06);
    expect(motion.progress, moreOrLessEquals(at - 0.1));
  });

  test('a pop during a cross-fade waits for its end, and no finger takes '
      'the page meanwhile', () {
    final motion = _pushed(crossFades: true);
    motion.advance(0.2);
    final at = motion.progress;
    expect(motion.takesSwipe, isFalse);
    motion.leave(0.2);
    motion.advance(0.3);
    expect(motion.progress, greaterThan(at));
    expect(motion.presence, PresenceStatus.leaving);
    motion.advance(0.51);
    expect(motion.progress, 1);
    motion.advance(0.7);
    expect(motion.progress, lessThan(1));
    motion.advance(1.2);
    expect(motion.progress, 0);
    expect(motion.presence, PresenceStatus.hidden);
  });

  test('the page coming in fades in on top: on a pop that is the page '
      'below', () {
    final motion = _pushed(crossFades: true);
    motion.advance(0.25);
    final push = motion.crossFade!;
    expect(push.page, motion.progress);
    expect(push.below, 1 - motion.progress);

    motion.advance(1);
    motion.leave(1);
    motion.advance(1.25);
    final p = motion.progress;
    final pop = motion.crossFade!;
    expect(pop.page, moreOrLessEquals(p * p));
    expect(pop.below, moreOrLessEquals(1 / (1 + p)));
    // As if the page below were drawn over the page at 1 - p: 1 - p of it
    // shows, and p of the page's p.
    expect((1 - pop.page) * pop.below, moreOrLessEquals(1 - p));
  });
}
