import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion_laws/date_picker_motion.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/seen_at.dart';

void main() {
  test('an overlay opened without Reduce Motion still reads open once the '
      'setting turns on, and the close fades it from where it stands', () {
    final m = DatePickerMotion(clock: ManualMotionClock())..open(0);
    m.advance(1.5);
    expect(m.progress, closeTo(1, 1e-3));

    m.traits = const MotionTraits(reduceMotion: true);
    expect(m.progress, closeTo(1, 1e-3));
    expect(m.isOpen, isTrue);

    m.close(1.5);
    const start = 1.5 + DatePickerTuning.closeDelay;
    m.advance(start + 0.05);
    expect(m.progress, inExclusiveRange(0.5, 1));
    expect(m.scale, 1);
    m.advance(start + DatePickerTuning.reducedMotionDuration + 0.05);
    expect(m.progress, closeTo(0, 1e-3));
    expect(m.isClosed, isTrue);
  });

  test('reduced motion drops the label dim and fades the overlay', () {
    const start = DatePickerTuning.openDelay;
    const fade = DatePickerTuning.reducedMotionDuration;
    final regular = DatePickerMotion();
    regular.open(0);
    final pressed = DatePickerLabelMotion();
    pressed.press(0);
    expect(pressed.seenAt(0.2).highlight, lessThan(1));
    expect(regular.seenAt(start + fade / 2).scale, lessThan(1));
    MotionTraits.debugPlatformOverride = const MotionTraits(
      reduceMotion: true,
    );
    addTearDown(() => MotionTraits.debugPlatformOverride = null);
    final reduced = DatePickerMotion();
    reduced.open(0);
    final calm = DatePickerLabelMotion();
    calm.press(0);
    expect(calm.seenAt(0.2).highlight, 1);
    reduced.advance(start + fade / 2);
    expect(reduced.seenAt(start + fade / 2).opacity, closeTo(0.5, 1e-9));
    expect(reduced.seenAt(start + fade / 2).scale, 1);
    expect(reduced.seenAt(start + fade / 2).height(300), 300);
    reduced.advance(start + fade);
    expect(reduced.seenAt(start + fade).opacity, 1);
    reduced.close(1);
    reduced.advance(1 + DatePickerTuning.closeDelay + fade);
    expect(reduced.isClosed, isTrue);
  });

  test('under reduced motion a picker switch takes the 0.3 s curve', () {
    MotionTraits.debugPlatformOverride = const MotionTraits(
      reduceMotion: true,
    );
    addTearDown(() => MotionTraits.debugPlatformOverride = null);
    const start = 1 + DatePickerTuning.switchDelay;
    const fade = DatePickerTuning.reducedMotionDuration;
    final motion = DatePickerMotion();
    motion.open(0);
    motion.advance(1);
    motion.switchPicker(1, back: false);
    motion.advance(start + fade / 2);
    expect(motion.swap, closeTo(0.5, 1e-9));
    expect(motion.switching, isTrue);
    motion.advance(start + fade);
    expect(motion.swap, 1);
    expect(motion.switching, isFalse);
  });
}
