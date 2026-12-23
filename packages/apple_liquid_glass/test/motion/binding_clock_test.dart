import 'dart:async';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion/animation/clock.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Stepped({var int frames = 1 << 30}) implements MotionStepped {
  double? wake;
  final List<double> steps = [];

  @override
  bool stepTo(double time) {
    steps.add(time);
    frames--;
    return frames > 0;
  }

  @override
  double? get wakeTime {
    final at = wake;
    if (at == null || steps.isEmpty || steps.last >= at) return null;
    return at;
  }

  @override
  void publish({required bool widgets}) {}

  @override
  bool get hasWidgetFollowers => false;
}

class _Failing({final bool whenWaking = false}) implements MotionStepped {
  int steps = 0;

  @override
  bool stepTo(double time) {
    steps++;
    if (!whenWaking && steps == 1) throw StateError('a broken law');
    return true;
  }

  @override
  double? get wakeTime =>
      whenWaking && steps == 1 ? throw StateError('a broken wake') : null;

  @override
  void publish({required bool widgets}) {}

  @override
  bool get hasWidgetFollowers => false;
}

Future<void> _dilated(double dilation, Future<void> Function() body) async {
  final original = timeDilation;
  timeDilation = dilation;
  try {
    await body();
  } finally {
    timeDilation = original;
  }
}

void main() {
  testWidgets('a value at rest asks for no frames', (tester) async {
    await tester.pumpWidget(const SizedBox());
    final value = MotionValue<double>(0);
    var heard = 0;
    value.addListener(() => heard++);
    withSpring(const Spring.response(0.2), () => value.target = 100);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(heard, greaterThan(1));
    expect(value.value, 100);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.binding.transientCallbackCount, 0);
  });

  for (final rate in [60, 120]) {
    for (final dilation in [1.0, 5.0]) {
      for (final tickerFirst in [true, false]) {
        testWidgets('a ticker reads the time its frame steps at, $rate Hz, '
            '${dilation}x, ${tickerFirst ? 'ticker' : 'clock'} first', (
          tester,
        ) async {
          await tester.pumpWidget(const SizedBox());
          await _dilated(dilation, () async {
            final clock = MotionClock.instance;
            final driver = _Stepped();
            final read = <double>[];
            final ticker = const TestVSync().createTicker((_) {
              read.add(clock.now);
            });
            addTearDown(ticker.dispose);
            if (tickerFirst) {
              unawaited(ticker.start());
              clock.startStepping(driver);
            } else {
              clock.startStepping(driver);
              unawaited(ticker.start());
            }
            final frame = Duration(
              microseconds: (1e6 / rate * dilation).round(),
            );
            for (var i = 0; i < 12; i++) {
              await tester.pump(frame);
            }
            ticker.stop();
            clock.stopStepping(driver);
            final steps = driver.steps;
            for (var i = 2; i < steps.length; i++) {
              expect(read[i], steps[i]);
              expect(steps[i] - steps[i - 1], closeTo(1 / rate, 1e-6));
            }
            await tester.pump(frame);
            expect(tester.binding.hasScheduledFrame, isFalse);
          });
        });
      }
    }
  }

  testWidgets('a value commanded in the frame where the last moving value '
      'loses its listener keeps the frames coming', (tester) async {
    await tester.pumpWidget(const SizedBox());
    final first = MotionValue<double>(0);
    final second = MotionValue<double>(0);
    final heard = <double>[];
    void listener() => heard.add(second.value);
    second.addListener(listener);
    addTearDown(() => second.removeListener(listener));
    void once() {
      first.removeListener(once);
      second.animate(
        second.clock.now,
        100,
        animation: const TimingCurve.linear(duration: 1),
      );
    }

    first.addListener(once);
    first.animate(0, 1, animation: const TimingCurve.linear(duration: 1));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(heard.length, greaterThan(2));
    expect(heard.last, greaterThan(heard.first));
    await tester.pumpAndSettle();
    expect(second.value, 100);
  });

  for (final whenWaking in [false, true]) {
    testWidgets(
      'a value that throws ${whenWaking ? 'for its wake' : 'as it steps'} '
      'stops no other motion, and steps again in the next frame',
      (tester) async {
        await tester.pumpWidget(const SizedBox());
        const frame = Duration(microseconds: 16667);
        final clock = MotionClock.instance;
        final failing = _Failing(whenWaking: whenWaking);
        final driver = _Stepped();
        clock.startStepping(failing);
        clock.startStepping(driver);
        await tester.pump(frame);
        expect(tester.takeException(), isStateError);
        for (var i = 0; i < 3; i++) {
          await tester.pump(frame);
        }
        expect(driver.steps, hasLength(4));
        expect(failing.steps, 4);
        clock.stopStepping(driver);
        clock.stopStepping(failing);
        await tester.pump(frame);
      },
    );
  }

  testWidgets('a value that waits dozes on a timer, and the doze counts', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    const frame = Duration(microseconds: 16667);
    final clock = MotionClock.instance;
    final driver = _Stepped();
    clock.startStepping(driver);
    await tester.pump(frame);
    final start = driver.steps.single;
    driver.wake = start + 0.5;
    await tester.pump(frame);
    expect(driver.steps, hasLength(2));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(milliseconds: 200));
    expect(driver.steps, hasLength(2));
    for (var i = 0; i < 40; i++) {
      await tester.pump(frame);
    }
    expect(driver.steps.length, greaterThan(3));
    final woken = driver.steps[2];
    expect(woken, greaterThan(start + 0.5 - 1 / 60));
    expect(woken, lessThan(start + 0.5 + 2 / 60));
    clock.stopStepping(driver);
    await tester.pump(frame);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a wait that ends between two frames asks for the second '
      'alone', (tester) async {
    await tester.pumpWidget(const SizedBox());
    const frame = Duration(microseconds: 16667);
    final clock = MotionClock.instance;
    final driver = _Stepped();
    clock.startStepping(driver);
    await tester.pump(frame);
    driver.wake = driver.steps.single + 4.4 / 60;
    await tester.pump(frame);
    final asked = <int>[];
    for (var i = 1; i <= 4; i++) {
      await tester.binding.delayed(frame);
      if (!tester.binding.hasScheduledFrame) continue;
      asked.add(i);
      await tester.pump();
    }
    expect(asked, [4]);
    expect(driver.steps, hasLength(3));
    clock.stopStepping(driver);
    await tester.pump(frame);
  });

  testWidgets('phases still queued when the frame draws, as on the web, '
      'run before it', (tester) async {
    await tester.pumpWidget(const SizedBox());
    const frame = Duration(microseconds: 16667);
    final clock = MotionClock.instance;
    final driver = _Stepped();
    clock.startStepping(driver);
    await tester.pump(frame);
    driver.wake = driver.steps.single + 0.5;
    // The test binding pumps its frames itself; the engine's callbacks are
    // set only for this one frame, delivered as the web engine does.
    final binding = tester.binding;
    final dispatcher = binding.platformDispatcher;
    dispatcher.onBeginFrame = binding.handleBeginFrame;
    dispatcher.onDrawFrame = binding.handleDrawFrame;
    dispatcher.onBeginFrame!(binding.currentSystemFrameTimeStamp + frame);
    expect(driver.steps, hasLength(1));
    dispatcher.onDrawFrame!();
    dispatcher.onBeginFrame = null;
    dispatcher.onDrawFrame = null;
    expect(driver.steps, hasLength(2));
    await tester.idle();
    expect(driver.steps, hasLength(2));
    expect(binding.hasScheduledFrame, isFalse);
    for (var i = 0; i < 40; i++) {
      await tester.pump(frame);
    }
    expect(driver.steps.length, greaterThan(2));
    clock.stopStepping(driver);
    await tester.pump(frame);
  });

  testWidgets('the frame clock wraps the draw so its phases run first, '
      'gives it back when reset or replaced, and wraps a draw set after it '
      'again', (tester) async {
    await tester.pumpWidget(const SizedBox());
    const frame = Duration(microseconds: 16667);
    final binding = tester.binding;
    final dispatcher = binding.platformDispatcher;
    // One frame delivered through the dispatcher as the engine delivers
    // it, [draw] its draw; whether the clock wrapped it. The callbacks are
    // set back to null by hand after it, as code of an app's own may.
    Future<bool> frameThrough(VoidCallback draw, {VoidCallback? then}) async {
      final clock = MotionClock.instance;
      final driver = _Stepped();
      clock.startStepping(driver);
      await tester.pump(frame);
      driver.wake = driver.steps.single + 0.5;
      dispatcher.onBeginFrame = binding.handleBeginFrame;
      dispatcher.onDrawFrame = draw;
      dispatcher.onBeginFrame!(binding.currentSystemFrameTimeStamp + frame);
      final wrapped = !identical(dispatcher.onDrawFrame, draw);
      dispatcher.onDrawFrame!();
      then?.call();
      dispatcher.onBeginFrame = null;
      dispatcher.onDrawFrame = null;
      clock.stopStepping(driver);
      await tester.pump(frame);
      return wrapped;
    }

    var drawn = 0;
    void draw() {
      drawn++;
      binding.handleDrawFrame();
    }

    void other() => binding.handleDrawFrame();
    expect(await frameThrough(draw), isTrue);
    expect(drawn, 1);
    expect(
      await frameThrough(
        other,
        then: () {
          MotionClock.debugReset();
          expect(identical(dispatcher.onDrawFrame, other), isTrue);
        },
      ),
      isTrue,
    );
    expect(
      await frameThrough(
        draw,
        then: () {
          MotionClock.instance = ManualMotionClock();
          expect(identical(dispatcher.onDrawFrame, draw), isTrue);
        },
      ),
      isTrue,
    );
  });

  testWidgets("the frame rate is the display's, rounded", (tester) async {
    addTearDown(tester.view.display.resetRefreshRate);
    tester.view.display.refreshRate = 119.88;
    expect(MotionClock.instance.frameRate, 120);
  });

  testWidgets('a change ends a doze', (tester) async {
    await tester.pumpWidget(const SizedBox());
    const frame = Duration(microseconds: 16667);
    final clock = MotionClock.instance;
    final driver = _Stepped();
    clock.startStepping(driver);
    await tester.pump(frame);
    driver.wake = driver.steps.single + 1;
    await tester.pump(frame);
    expect(tester.binding.hasScheduledFrame, isFalse);
    final value = MotionValue<double>(0);
    value.addListener(() {});
    withSpring(const Spring.response(0.2), () => value.target = 1);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump(frame);
    await tester.pump(frame);
    expect(value.value, greaterThan(0));
    clock.stopStepping(driver);
    await tester.pumpAndSettle();
  });

  testWidgets('a wake in a frame of the last frame time starts counting '
      'from it', (tester) async {
    await tester.pumpWidget(const SizedBox());
    const frame = Duration(milliseconds: 100);
    final clock = MotionClock.instance;
    final first = _Stepped(frames: 2);
    clock.startStepping(first);
    await tester.pump(frame);
    await tester.pump(frame);
    final slept = clock.now;
    final second = _Stepped(frames: 3);
    clock.startStepping(second);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(second.steps, [slept, closeTo(slept + 0.06, 1e-9)]);
    clock.stopStepping(first);
    clock.stopStepping(second);
  });

  testWidgets('under a fake frame clock, time asleep does not count', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    const frame = Duration(microseconds: 16667);
    final clock = MotionClock.instance;
    final first = _Stepped(frames: 3);
    clock.startStepping(first);
    for (var i = 0; i < 5; i++) {
      await tester.pump(frame);
    }
    final slept = clock.now;
    await tester.pump(const Duration(seconds: 3));
    expect(clock.now, slept);
    final second = _Stepped(frames: 2);
    clock.startStepping(second);
    await tester.pump(frame);
    expect(second.steps.single, closeTo(slept, 0.02));
    clock.stopStepping(first);
    clock.stopStepping(second);
  });

  testWidgets('where frame stamps follow the engine clock, time asleep '
      'counts, a touch held still included', (tester) async {
    Duration engine() => Duration(
      microseconds: tester.binding.clock.now().microsecondsSinceEpoch,
    );
    MotionClock.debugEngineNow = engine;
    MotionClock.debugPointerClockOffset = () => Duration.zero;
    addTearDown(() {
      MotionClock.debugEngineNow = null;
      MotionClock.debugPointerClockOffset = null;
    });
    await tester.pumpWidget(const SizedBox());
    const frame = Duration(microseconds: 16667);
    final clock = MotionClock.instance;
    final first = _Stepped(frames: 3);
    clock.startStepping(first);
    for (var i = 0; i < 5; i++) {
      await tester.pump(frame);
    }
    expect(tester.binding.hasScheduledFrame, isFalse);
    final slept = clock.now;
    await tester.pump(const Duration(seconds: 3));
    expect(clock.now, closeTo(slept + 3, 0.001));
    expect(clock.stamp(engine()), closeTo(slept + 3, 0.02));
    final second = _Stepped(frames: 2);
    clock.startStepping(second);
    await tester.pump(frame);
    expect(second.steps.first, closeTo(slept + 3 + 1 / 60, 0.02));
    clock.stopStepping(first);
    clock.stopStepping(second);
  });

  testWidgets('touches while asleep keep their spacing, slowed by '
      'timeDilation', (tester) async {
    await tester.pumpWidget(const SizedBox());
    await _dilated(2, () async {
      final clock = MotionClock.instance;
      final down = clock.stamp(const Duration(seconds: 100));
      final up = clock.stamp(const Duration(seconds: 100, milliseconds: 80));
      expect(up - down, closeTo(0.04, 1e-9));
      await tester.pump(const Duration(milliseconds: 16));
      expect(clock.now, greaterThanOrEqualTo(up));
      await tester.pumpAndSettle();
    });
  });

  testWidgets('timeDilation slows a spring', (tester) async {
    await tester.pumpWidget(const SizedBox());
    await _dilated(5, () async {
      final value = MotionValue<double>(0);
      value.addListener(() {});
      withSpring(const Spring.response(0.2), () => value.target = 1);
      final start = value.clock.now;
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 500));
      expect(value.clock.now - start, closeTo(0.1, 0.01));
      await tester.pumpAndSettle();
    });
  });

  testWidgets('scheduled actions run at their own time', (tester) async {
    await tester.pumpWidget(const SizedBox());
    final clock = MotionClock.instance;
    final ran = <double>[];
    final due = clock.now + 0.05;
    clock.schedule(due, ran.add);
    await tester.pump(const Duration(milliseconds: 16));
    expect(ran, isEmpty);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(ran, [due]);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
