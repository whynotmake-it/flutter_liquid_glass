import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('replays the measured discrete stepped opacity timeline', () {
    final caret = CaretBlinkMotion(visible: true);
    expect(caret.opacityAt(0), 1);
    expect(caret.opacityAt(0.49), 1);
    expect(caret.opacityAt(0.5), 1);
    expect(caret.opacityAt(0.54), 0.75);
    expect(caret.opacityAt(0.58), 0.5);
    expect(caret.opacityAt(0.62), 0.25);
    expect(caret.opacityAt(0.66), 0);
    expect(caret.opacityAt(0.84), 0);
    expect(caret.opacityAt(0.89), 0.25);
    expect(caret.opacityAt(0.93), 0.5);
    expect(caret.opacityAt(0.97), 0.75);
    expect(caret.opacityAt(1), 1);
    expect(caret.opacityAt(1.54), 0.75);
  });

  test('reset restarts solid hold on keystroke and hide sleeps the clock', () {
    final clock = ManualMotionClock();
    final caret = CaretBlinkMotion(clock: clock);
    expect(caret.isVisible, isFalse);
    expect(caret.opacity, 0);
    expect(caret.isSettled, isTrue);

    caret.show(0);
    expect(caret.isVisible, isTrue);
    expect(caret.isSettled, isFalse);

    // Keystrokes every 0.3 s keep caret solid at 1.
    caret.advance(0.3);
    expect(caret.opacity, 1);
    caret.reset(0.3);
    caret.advance(0.6);
    expect(caret.opacity, 1);
    caret.advance(0.84);
    expect(caret.opacity, 0.75);

    caret.hide(0.9);
    expect(caret.isVisible, isFalse);
    expect(caret.opacity, 0);
    expect(caret.isSettled, isTrue);
  });

  test('a visible caret dozes between the steps of its blink', () {
    final caret = CaretBlinkMotion(clock: ManualMotionClock())..show(0);
    caret.advance(0.1);
    expect(caret.wakeTime, closeTo(0.5, 1e-9));
    caret.advance(0.55);
    expect(caret.wakeTime, closeTo(0.575, 1e-9));
    caret.advance(0.7);
    expect(caret.wakeTime, closeTo(0.85, 1e-9));
    expect(caret.isSettled, isFalse);
  });
}
