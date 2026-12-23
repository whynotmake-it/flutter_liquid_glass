import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => GlassTestApp(
  home: Center(child: SizedBox(width: 360, child: child)),
);

Future<String?> _failureOf(Future<void> wait) async {
  try {
    await wait;
  } on TestFailure catch (failure) {
    return failure.message;
  }
  return null;
}

void main() {
  testWidgets('pumpMotionFrames pumps the frames it is given and returns '
      'while the motion still moves', (tester) async {
    late StateSetter set;
    var on = false;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(
          child: Center(
            child: StatefulBuilder(
              builder: (context, setState) {
                set = setState;
                return GlassSwitch(value: on, onChanged: (_) {});
              },
            ),
          ),
        ),
      ),
    );
    set(() => on = true);
    final start = tester.binding.clock.now();
    await tester.pumpMotionFrames(3);
    expect(tester.binding.clock.now().difference(start), glassPumpStep * 3);
    expect(MotionClock.instance.isSettled, isFalse);
    expect(await tester.settleMotion(), greaterThan(1));
  });

  testWidgets('settleMotion pumps real frames until the springs rest', (
    tester,
  ) async {
    var on = false;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, set) => Center(
            child: GlassSwitch(
              value: on,
              onChanged: (value) => set(() => on = value),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(GlassSwitch));
    final frames = await tester.settleMotion();
    expect(frames, greaterThan(5));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(on, isTrue);
  });

  testWidgets('settleMotion counts the frames the motion asked for, not its '
      'quiet stretch', (tester) async {
    await tester.pumpWidget(_app(const SizedBox.expand()));
    await tester.pump();
    expect(await tester.settleMotion(), 0);
  });

  testWidgets('settleMotion waits for a motion that waits out a delay '
      'without asking for frames', (tester) async {
    final opacity = MotionValue<double>(0);
    await tester.pumpWidget(
      _app(
        MotionTransition(
          opacity: opacity,
          child: const SizedBox.square(dimension: 50),
        ),
      ),
    );
    opacity.animate(
      MotionClock.instance.now,
      1,
      animation: const Spring.response(0.3),
      delay: 0.6,
    );
    await tester.settleMotion();
    expect(opacity.value, 1);
    expect(MotionClock.instance.isIdle, isTrue);
  });

  testWidgets('a tree under a manual clock moves only as the test runs that '
      'clock, and the checks tell when it strays onto the binding clock', (
    tester,
  ) async {
    final clock = ManualMotionClock();
    final offset = MotionValue(Offset.zero, clock: clock);
    final stray = MotionValue<double>(1);
    Widget tree({required bool strays}) => MotionClockScope(
      clock: clock,
      child: _app(
        MotionTransition(
          offset: offset,
          opacity: strays ? stray : null,
          child: const SizedBox.square(dimension: 50),
        ),
      ),
    );
    await tester.pumpWidget(tree(strays: false));
    withAnimation(
      const TimingCurve.linear(duration: 1),
      () => offset.target = const Offset(100, 0),
    );
    await tester.runMotionClock(clock, const Duration(milliseconds: 500));
    expect(offset.value.dx, closeTo(50, 2));
    expect(tester.drawnClocks, contains(same(clock)));
    await tester.runMotionClock(clock, const Duration(milliseconds: 600));
    await tester.expectOnMotionClock(clock, 'at rest');

    await tester.pumpWidget(tree(strays: true));
    expect(
      await _failureOf(tester.expectOnMotionClock(clock, 'straying')),
      contains('another clock'),
    );
  });

  testWidgets('settleMotion fails at once, naming runMotionClock, when the '
      "binding's clock is a manual one with motion on its way", (
    tester,
  ) async {
    final clock = MotionClock.instance = ManualMotionClock();
    final opacity = MotionValue<double>(0);
    await tester.pumpWidget(
      _app(
        MotionTransition(
          opacity: opacity,
          child: const SizedBox.square(dimension: 50),
        ),
      ),
    );
    opacity.animate(clock.now, 1, animation: const Spring.response(0.3));
    expect(
      await _failureOf(tester.settleMotion(timeout: glassPumpStep * 4)),
      contains('runMotionClock'),
    );
  });

  testWidgets('settleMotion fails, naming runMotionClock, when the tree '
      'moves on the manual clock of a scope that nothing ran', (tester) async {
    final clock = ManualMotionClock();
    final offset = MotionValue(Offset.zero, clock: clock);
    await tester.pumpWidget(
      MotionClockScope(
        clock: clock,
        child: _app(
          MotionTransition(
            offset: offset,
            child: const SizedBox.square(dimension: 50),
          ),
        ),
      ),
    );
    withAnimation(
      const TimingCurve.linear(duration: 1),
      () => offset.target = const Offset(100, 0),
    );
    expect(
      await _failureOf(tester.settleMotion()),
      contains('runMotionClock'),
    );
  });

  testWidgets('runMotionClock steps the frames of the clock it runs, to the '
      'end of the frame its duration ends in', (tester) async {
    for (final (rate, duration, frames) in [
      (120.0, const Duration(milliseconds: 5), 1),
      (60.0, const Duration(milliseconds: 5), 1),
      (120.0, const Duration(milliseconds: 16), 2),
      (120.0, const Duration(microseconds: 16667), 2),
      (120.0, const Duration(milliseconds: 500), 60),
    ]) {
      final clock = ManualMotionClock(frameRate: rate);
      await tester.runMotionClock(clock, duration);
      expect(
        clock.now,
        closeTo(frames / rate, 1e-9),
        reason: '$duration at $rate Hz',
      );
    }
  });

  testWidgets('settleMotion waits out a tap that waits to tell itself from '
      'a double tap', (tester) async {
    final heard = <String>[];
    final interactions = [
      TapInteraction(
        count: 2,
        onTap: (t) => heard.add('two'),
      ).exclusively(TapInteraction(onTap: (t) => heard.add('one'))),
    ];
    await tester.pumpWidget(
      _app(
        InputRegion(
          interactions: interactions,
          child: const SizedBox.square(key: Key('taps'), dimension: 50),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('taps')));
    await tester.settleMotion();
    expect(heard, ['one']);
  });
}
