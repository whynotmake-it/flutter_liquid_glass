import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_event.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_tuning.dart';
import 'package:flutter_test/flutter_test.dart';

SheetMotion _sheet({bool dismissible = true}) {
  final motion = SheetMotion(
    heights: const [400, 800],
    width: 402,
    initial: 0,
    dismissible: dismissible,
    clock: ManualMotionClock(frameRate: 120),
  );
  motion.present(0);
  motion.advance(2);
  return motion;
}

/// Drags the sheet from [from] to [to] (screen y) over 0.2 s from [t],
/// lets go at [velocity] points per second and advances past the release
/// delay, when the settle picks its detent.
void _drag(
  SheetMotion motion,
  double t,
  double from,
  double to,
  double velocity,
) {
  motion.dragStart(t, from);
  for (var i = 1; i <= 12; i++) {
    motion.dragUpdate(t + i / 60, from + (to - from) * i / 12);
  }
  motion.dragEnd(t + 0.2, velocity);
}

void main() {
  test('a drag to another detent raises one change, by the user', () {
    final motion = _sheet();
    _drag(motion, 2, 500, 100, -800);
    final events = motion.drainEvents();
    expect(events, hasLength(1));
    final event = events.single as SheetDetentChanged;
    expect(event.index, 1);
    expect(event.byUser, isTrue);
    expect(motion.drainEvents(), isEmpty);
  });

  test('a detent set from code raises a change not by the user', () {
    final motion = _sheet();
    motion.animateTo(2, 1);
    final event = motion.drainEvents().single as SheetDetentChanged;
    expect(event.byUser, isFalse);
    motion.animateTo(3, 1);
    expect(motion.drainEvents(), isEmpty);
  });

  test('a drag handle tap raises its change on the frame that applies it', () {
    final motion = _sheet();
    motion.tapDragHandle(2);
    expect(motion.drainEvents(), isEmpty);
    motion.advance(2 + SheetTuning.dragHandleTapDelay);
    final event = motion.drainEvents().single as SheetDetentChanged;
    expect(event.index, 1);
    expect(event.byUser, isTrue);
  });

  test('a flick down dismisses, or is refused when not dismissible', () {
    final dismissible = _sheet();
    _drag(dismissible, 2, 500, 700, 2000);
    expect(dismissible.drainEvents(), [isA<SheetDismissed>()]);
    final kept = _sheet(dismissible: false);
    _drag(kept, 2, 500, 900, 2000);
    expect(kept.drainEvents(), [isA<SheetDismissRefused>()]);
  });

  for (final liftedFirst in [true, false]) {
    test('a touch swell goes when the drag is cancelled, the pointer '
        '${liftedFirst ? 'lifted before' : 'lifting after'}', () {
      final motion = _sheet();
      final rest = (_sheet()..advance(5)).scale;
      motion.press(2);
      motion.advance(2.5);
      expect(motion.scale, isNot(moreOrLessEquals(rest, epsilon: 1e-3)));
      motion.dragStart(2.5, 0);
      motion.dragUpdate(2.55, -5);
      motion.dragCancel(2.6);
      if (!liftedFirst) motion.unpress(2.6);
      motion.advance(5);
      expect(motion.scale, moreOrLessEquals(rest, epsilon: 1e-3));
    });
  }
}
