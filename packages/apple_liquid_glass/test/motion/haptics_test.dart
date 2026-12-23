import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a haptic scope describes itself for the inspector', () {
    expect(
      const MotionHapticScope(enabled: false, child: SizedBox()).toStringDeep(),
      contains('haptics off'),
    );
  });

  testWidgets('selection haptics throttle at their minimum interval while '
      'impacts play freely', (tester) async {
    const interval = MotionHaptic.selectionMinimumInterval;
    final clock = ManualMotionClock();
    final haptics = MotionHapticRecorder(clock: clock);
    late BuildContext leafContext;

    await tester.pumpWidget(
      MotionClockScope(
        clock: clock,
        child: MotionHapticScope(
          player: haptics,
          child: Builder(
            builder: (context) {
              leafContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    MotionHaptic.selection.play(leafContext);
    clock.advanceTo(interval / 2);
    MotionHaptic.selection.play(leafContext);
    clock.advanceTo(interval - 0.001);
    MotionHaptic.selection.play(leafContext);
    expect(haptics.played, [MotionHaptic.selection]);

    clock.advanceTo(interval + 0.001);
    MotionHaptic.selection.play(leafContext);
    expect(haptics.events.map((event) => event.time), [0, interval + 0.001]);

    // Impacts and notifications are not throttled.
    MotionHaptic.softImpact.play(leafContext);
    MotionHaptic.rigidImpact.play(leafContext);
    MotionHaptic.success.play(leafContext);
    MotionHaptic.warning.play(leafContext);
    MotionHaptic.error.play(leafContext);
    expect(haptics.played.sublist(2), [
      MotionHaptic.softImpact,
      MotionHaptic.rigidImpact,
      MotionHaptic.success,
      MotionHaptic.warning,
      MotionHaptic.error,
    ]);
  });

  testWidgets('without a player, each haptic plays its own platform '
      'feedback, success, warning and error the notification ones', (
    tester,
  ) async {
    final calls = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final clock = ManualMotionClock();
    late BuildContext leafContext;
    await tester.pumpWidget(
      MotionClockScope(
        clock: clock,
        child: Builder(
          builder: (context) {
            leafContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    for (final haptic in MotionHaptic.values) {
      haptic.play(leafContext);
      clock.advanceTo(clock.now + 1);
    }
    await tester.pump();
    expect(calls, [
      for (final haptic in MotionHaptic.values)
        switch (haptic) {
          MotionHaptic.selection => 'HapticFeedbackType.selectionClick',
          MotionHaptic.lightImpact ||
          MotionHaptic.softImpact => 'HapticFeedbackType.lightImpact',
          MotionHaptic.mediumImpact => 'HapticFeedbackType.mediumImpact',
          MotionHaptic.heavyImpact ||
          MotionHaptic.rigidImpact => 'HapticFeedbackType.heavyImpact',
          MotionHaptic.success => 'HapticFeedbackType.successNotification',
          MotionHaptic.warning => 'HapticFeedbackType.warningNotification',
          MotionHaptic.error => 'HapticFeedbackType.errorNotification',
        },
    ]);
  });

  testWidgets('a disabled ancestor scope blocks a player below it', (
    tester,
  ) async {
    final clock = ManualMotionClock();
    final haptics = MotionHapticRecorder();
    late BuildContext leafContext;

    await tester.pumpWidget(
      MotionClockScope(
        clock: clock,
        child: MotionHapticScope(
          enabled: false,
          child: MotionHapticScope(
            player: haptics,
            child: Builder(
              builder: (context) {
                leafContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );

    MotionHaptic.lightImpact.play(leafContext);
    MotionHaptic.selection.play(leafContext);
    expect(haptics.events, isEmpty);
  });

  testWidgets(
    'selection haptics advance with frames while the binding clock sleeps, '
    'given by a scope or not',
    (
      tester,
    ) async {
      for (final scoped in [false, true]) {
        MotionClock.debugReset();
        final haptics = MotionHapticRecorder();
        late BuildContext leafContext;

        final scope = MotionHapticScope(
          player: haptics,
          child: Builder(
            builder: (context) {
              leafContext = context;
              return const SizedBox.shrink();
            },
          ),
        );
        await tester.pumpWidget(
          scoped
              ? MotionClockScope(clock: MotionClock.instance, child: scope)
              : scope,
        );

        MotionHaptic.selection.play(leafContext);
        SchedulerBinding.instance.scheduleFrame();
        await tester.pump(const Duration(milliseconds: 20));
        MotionHaptic.selection.play(leafContext);
        expect(haptics.played, [MotionHaptic.selection]);

        SchedulerBinding.instance.scheduleFrame();
        await tester.pump(const Duration(milliseconds: 30));
        MotionHaptic.selection.play(leafContext);
        expect(
          haptics.played,
          [MotionHaptic.selection, MotionHaptic.selection],
          reason: 'scoped: $scoped',
        );
        await tester.pumpWidget(const SizedBox());
      }
    },
  );

  testWidgets('a player hears the intensity of an impact and the haptics a '
      'control readies, and a finger landing on a region readies it', (
    tester,
  ) async {
    final haptics = MotionHapticRecorder();
    late BuildContext leaf;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MotionHapticScope(
          player: haptics,
          child: Center(
            child: InputRegion(
              interactions: [TapInteraction(onTap: (_) {})],
              child: Builder(
                builder: (context) {
                  leaf = context;
                  return const SizedBox.square(dimension: 40);
                },
              ),
            ),
          ),
        ),
      ),
    );
    MotionHaptic.lightImpact.play(leaf, intensity: 0.85);
    MotionHaptic.selection.prepare(leaf);
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(InputRegion)),
    );
    expect(haptics.events, const [
      MotionHapticEvent(
        call: MotionHapticCall.play,
        haptic: MotionHaptic.lightImpact,
        intensity: 0.85,
      ),
      MotionHapticEvent(
        call: MotionHapticCall.prepare,
        haptic: MotionHaptic.selection,
      ),
      MotionHapticEvent(call: MotionHapticCall.touchBegan),
    ]);
    await finger.up();
    haptics.clear();
    expect(haptics.events, isEmpty);
  });

  group('players', () {
    late BuildContext leaf;
    final probe = Builder(
      builder: (context) {
        leaf = context;
        return const SizedBox.shrink();
      },
    );

    testWidgets('an explicit player plays over the default one, whether it '
        'stands above it or below', (tester) async {
      for (final above in [true, false]) {
        final app = MotionHapticRecorder();
        final platform = MotionHapticRecorder();
        await tester.pumpWidget(
          above
              ? MotionHapticScope(
                  player: app,
                  child: MotionHapticScope(
                    defaultPlayer: platform,
                    child: probe,
                  ),
                )
              : MotionHapticScope(
                  defaultPlayer: platform,
                  child: MotionHapticScope(player: app, child: probe),
                ),
        );
        MotionHaptic.rigidImpact.play(leaf);
        MotionHaptic.success.prepare(leaf);
        expect(app.events, hasLength(2), reason: 'above: $above');
        expect(platform.events, isEmpty, reason: 'above: $above');
      }
    });

    testWidgets('the nearest default player plays where no scope names a '
        'player', (tester) async {
      final outer = MotionHapticRecorder();
      final inner = MotionHapticRecorder();
      await tester.pumpWidget(
        MotionHapticScope(
          defaultPlayer: outer,
          child: MotionHapticScope(defaultPlayer: inner, child: probe),
        ),
      );
      MotionHaptic.softImpact.play(leaf);
      expect(inner.played, [MotionHaptic.softImpact]);
      expect(outer.events, isEmpty);
    });

    testWidgets('a scope that turns haptics off silences a default player '
        'below it', (tester) async {
      final platform = MotionHapticRecorder();
      await tester.pumpWidget(
        MotionHapticScope(
          enabled: false,
          child: MotionHapticScope(defaultPlayer: platform, child: probe),
        ),
      );
      MotionHaptic.heavyImpact.play(leaf);
      expect(platform.events, isEmpty);
    });

    testWidgets('a capture of the themes, as a presentation takes, keeps '
        'both players', (tester) async {
      final app = MotionHapticRecorder();
      final platform = MotionHapticRecorder();
      for (final named in [true, false]) {
        await tester.pumpWidget(
          MotionHapticScope(
            player: named ? app : null,
            child: MotionHapticScope(defaultPlayer: platform, child: probe),
          ),
        );
        final themes = InheritedTheme.capture(from: leaf, to: null);
        await tester.pumpWidget(themes.wrap(probe));
        MotionHaptic.lightImpact.play(leaf);
      }
      expect(app.played, [MotionHaptic.lightImpact]);
      expect(platform.played, [MotionHaptic.lightImpact]);
    });
  });
}
