import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Bar({super.clock}) extends Motion {
  late final pixels = own(MotionSignal<double>(0));
}

void main() {
  test('answers the latest write at or before a time', () {
    final bar = _Bar();
    bar.pixels.write(0.1, 10);
    bar.pixels.write(0.2, 30);
    expect(bar.pixels.valueAt(0.05), 0);
    expect(bar.pixels.valueAt(0.15), 10);
    expect(bar.pixels.valueAt(0.2), 30);
    expect(bar.pixels.value, 30);
  });

  test('a write stamped before the latest replaces what came after', () {
    final bar = _Bar();
    bar.pixels.write(0.2, 30);
    bar.pixels.write(0.1, 10);
    expect(bar.pixels.valueAt(0.3), 10);
  });

  test('a write recomputes the selections and never keeps the motion '
      'awake', () {
    final clock = ManualMotionClock();
    final bar = _Bar(clock: clock);
    final minimized = bar.select((m) => m.pixels.valueAt(m.now) > 50);
    final heard = <bool>[];
    minimized.addListener(() => heard.add(minimized.value));
    clock.advanceTo(clock.frameTime + 1 / 60);
    clock.input(clock.now, () => bar.pixels.write(clock.now, 80));
    clock.advanceTo(clock.frameTime + 1 / 60);
    expect(heard, [true]);
    expect(bar.isSettled, isTrue);
  });

  test('a signal with no owner drops the writes it has passed', () {
    final signal = MotionSignal<double>(0);
    signal.write(1, 10);
    signal.write(2, 20);
    signal.write(3, 30);
    expect(signal.valueAt(1.5), 20);
    expect(signal.value, 30);
  });

  test('as a ValueListenable it notifies listeners and feeds selections', () {
    final clock = ManualMotionClock();
    final signal = MotionSignal<double>(0, clock: clock);
    final heard = <double>[];
    signal.addListener(() => heard.add(signal.value));
    final doubled = MotionSelection<double>(
      () => signal.value * 2,
      clock: clock,
    );
    final derived = <double>[];
    doubled.addListener(() => derived.add(doubled.value));

    clock.advanceTo(clock.frameTime + 1 / 60);
    clock.input(clock.now, () => signal.write(clock.now, 12));
    clock.advanceTo(clock.frameTime + 1 / 60);
    expect(heard, [12]);
    expect(derived, [24]);
  });

  test('given the next clock it notifies on that one alone', () {
    final left = ManualMotionClock();
    final next = ManualMotionClock();
    final signal = MotionSignal<double>(0, clock: left);
    final heard = <double>[];
    signal.addListener(() => heard.add(signal.value));

    signal.write(left.now, 1);
    left.advanceTo(left.frameTime + 1 / 60);
    expect(heard, [1]);

    signal
      ..clock = next
      ..write(next.now, 2);
    left.advanceTo(left.frameTime + 1 / 60);
    expect(heard, [1]);
    next.advanceTo(next.frameTime + 1 / 60);
    expect(heard, [1, 2]);
  });
}
