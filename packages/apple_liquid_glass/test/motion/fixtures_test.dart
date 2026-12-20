import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/frames.dart';
import 'fixtures/work_meter.dart';

Widget _app(Widget child) =>
    Directionality(textDirection: TextDirection.ltr, child: child);

void main() {
  testWidgets('untilRest waits for a motion that waits out a delay longer '
      'than its quiet stretch without asking for frames', (tester) async {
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
    expect(await untilRest(tester), greaterThan(0));
    expect(opacity.value, 1);
    expect(MotionClock.instance.isSettled, isTrue);
  });

  testWidgets('untilRest fails on what never stops asking for frames', (
    tester,
  ) async {
    final spin = AnimationController(
      vsync: tester,
      duration: const Duration(seconds: 1),
    )..repeat();
    addTearDown(spin.dispose);
    await tester.pumpWidget(_app(RotationTransition(turns: spin)));
    await expectLater(
      () => untilRest(tester, timeout: const Duration(milliseconds: 200)),
      throwsA(
        isA<FlutterError>().having(
          (error) => error.message,
          'message',
          startsWith('The motion did not rest'),
        ),
      ),
    );
    spin.stop();
  });

  testWidgets('the work meter tells rebuilds from first builds, names what '
      'laid out, and restores its hooks', (tester) async {
    final width = ValueNotifier<double>(10);
    final shown = ValueNotifier<bool>(false);
    addTearDown(width.dispose);
    addTearDown(shown.dispose);
    await tester.pumpWidget(
      _app(
        Align(
          child: ValueListenableBuilder<double>(
            valueListenable: width,
            builder: (context, value, _) => ValueListenableBuilder<bool>(
              valueListenable: shown,
              builder: (context, shows, _) => SizedBox(
                width: value,
                height: 5,
                child: shows ? const Text('x') : null,
              ),
            ),
          ),
        ),
      ),
    );
    final meter = await WorkMeter.watch(() async {
      width.value = 20;
      shown.value = true;
      await pumpFrames(tester, 2);
    });
    String type(Element element) => '${element.widget.runtimeType}';
    expect(meter.rebuilt.map(type), [
      'ValueListenableBuilder<double>',
      'ValueListenableBuilder<bool>',
    ]);
    expect(meter.built.map(type), contains('Text'));
    expect(meter.laidOut, contains('RenderConstrainedBox'));
    expect(meter.laidOut, isNot(contains(startsWith('LAYOUT'))));
    expect(debugOnRebuildDirtyWidget, isNull);
  });
}
