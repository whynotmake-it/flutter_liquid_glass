import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/refresh.dart';
import 'support/windows.dart';

Widget _app(
  GlassRefreshCallback onRefresh, {
  Widget? title,
  MotionHapticPlayer? player,
  double height = 874,
  TextScaler textScaler = TextScaler.noScaling,
  GlassColorScheme? colorScheme,
}) => MediaQuery(
  data: MediaQueryData(
    size: Size(402, height),
    padding: const EdgeInsets.only(top: 62, bottom: 34),
    textScaler: textScaler,
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: GlassTheme(
        data: GlassThemeData(colorScheme: colorScheme),
        child: MotionHapticScope(
          player: player,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              GlassSliverRefreshControl(onRefresh: onRefresh, title: title),
              SliverList.builder(
                itemCount: 40,
                itemBuilder: (context, i) => SizedBox(
                  key: ValueKey(i),
                  height: 44,
                  child: Text('Row $i'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets("a finger's pull readies the refresh's impact as it reveals "
      'the control, not in every frame of the pull, and the refresh plays '
      'it', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final player = MotionHapticRecorder();
    List<MotionHaptic?> prepared() => [
      for (final event in player.events)
        if (event.call == MotionHapticCall.prepare) event.haptic,
    ];
    await tester.pumpWidget(_app(() async {}, player: player));
    final gesture = await pullRefresh(tester, 60);
    expect(prepared(), [MotionHaptic.lightImpact]);
    expect(player.played, isEmpty);
    await gesture.up();
    await tester.pumpMotionFrames(90);
    final refresh = await pullRefresh(tester, 700);
    await tester.pump();
    expect(player.played, [MotionHaptic.lightImpact]);
    expect(prepared().length, inInclusiveRange(2, 3));
    expect(prepared().toSet(), {MotionHaptic.lightImpact});
    await refresh.up();
    await tester.pumpMotionFrames(90);
  });

  testWidgets('the content starts under the top inset', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(_app(() async {}));
    expect(firstRowTop(tester), 62);
  });

  for (final (height, trigger) in [(874.0, 173.1), (669.0, 132.5)]) {
    testWidgets('a pull of half the scroll view, at most 1.125 x (title + '
        '100) x its height over 568, starts the refresh: $trigger points '
        'in a $height point view', (tester) async {
      tester.view.physicalSize = Size(402, height) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      var refreshes = 0;
      await tester.pumpWidget(_app(() async => refreshes++, height: height));
      final gesture = await tester.startGesture(const Offset(201, 300));
      var pulled = 0.0;
      for (var step = 0; step < 600 && refreshes == 0; step++) {
        pulled = firstRowTop(tester) - 62;
        await gesture.moveBy(const Offset(0, 2));
        await tester.pump(glassPumpStep);
      }
      expect(refreshes, 1);
      expect(pulled, lessThan(trigger + 0.05));
      expect(firstRowTop(tester) - 62, greaterThanOrEqualTo(trigger - 0.05));
      await gesture.up();
      await tester.pumpMotionFrames(90);
    });
  }

  testWidgets('a short pull springs back without a refresh', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    var refreshes = 0;
    await tester.pumpWidget(_app(() async => refreshes++));
    expect(find.byType(GlassSliverRefreshControl), isNot(paints..rrect()));
    final gesture = await pullRefresh(tester, 160);
    expect(firstRowTop(tester), greaterThan(62));
    expect(
      find.byType(GlassSliverRefreshControl),
      paints..rrect(),
      reason: 'the ticks come in with the pull',
    );
    await gesture.up();
    await tester.pumpMotionFrames(90);
    expect(refreshes, 0);
    expect(firstRowTop(tester), 62);
  });

  testWidgets('a long pull refreshes with the finger still down, the '
      'content rests under the control, and goes back once done', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final done = Completer<void>();
    var refreshes = 0;
    await tester.pumpWidget(
      _app(() {
        refreshes++;
        return done.future;
      }),
    );
    final gesture = await pullRefresh(tester, 700);
    expect(refreshes, 1, reason: 'before the finger lifts');
    await gesture.up();
    await tester.pumpMotionFrames(90);
    expect(firstRowTop(tester), moreOrLessEquals(62 + 60, epsilon: 0.5));

    done.complete();
    await tester.idle();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 165));
    expect(firstRowTop(tester), inExclusiveRange(62, 122));
    await tester.pumpMotionFrames(30);
    expect(firstRowTop(tester), 62);
    expect(refreshes, 1);
  });

  testWidgets('done while the finger still holds the pull, the control '
      "gives its height back at once and the content doesn't jump", (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final done = Completer<void>();
    await tester.pumpWidget(_app(() => done.future));
    final gesture = await pullRefresh(tester, 700);
    final held = firstRowTop(tester);
    done.complete();
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(firstRowTop(tester), moreOrLessEquals(held, epsilon: 0.5));
    await gesture.up();
    await tester.pumpMotionFrames(90);
    expect(firstRowTop(tester), 62);
  });

  double titleOpacity(WidgetTester tester) => tester
      .widget<MotionTransition>(
        find
            .ancestor(
              of: find.text('Updating'),
              matching: find.byType(MotionTransition),
            )
            .first,
      )
      .opacity!
      .value;

  testWidgets("the pulled ticks draw the system's label under an app's "
      'label color', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      _app(
        () async {},
        colorScheme: const GlassColorScheme(label: Color(0xFFFF0000)),
      ),
    );
    final gesture = await pullRefresh(tester, 60);
    final ticks = find
        .descendant(
          of: find.byType(GlassSliverRefreshControl),
          matching: find.byType(CustomPaint),
        )
        .first;
    expect(
      ticks,
      paints..something((method, arguments) {
        if (method != #drawRRect) return false;
        final color = (arguments[1] as Paint).color;
        return color.r == 0 && color.g == 0 && color.b == 0;
      }),
    );
    await gesture.up();
    await tester.pumpMotionFrames(90);
  });

  testWidgets('the title keeps 12 points at every text size', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      _app(
        () async {},
        title: const Text('Updating'),
        textScaler: const TextScaler.linear(3),
      ),
    );
    final title = tester.renderObject<RenderParagraph>(find.text('Updating'));
    expect(title.textScaler.scale(12), 12);
    expect(title.text.style!.fontSize, 12);
  });

  testWidgets('once done the control hides as the content comes within 5 '
      'points of home', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final done = Completer<void>();
    await tester.pumpWidget(
      _app(() => done.future, title: const Text('Updating')),
    );
    final gesture = await pullRefresh(tester, 700);
    await gesture.up();
    await tester.pumpMotionFrames(90);
    expect(titleOpacity(tester), greaterThan(0));
    done.complete();
    await tester.pump();
    var shown = firstRowTop(tester) - 62;
    while (titleOpacity(tester) > 0) {
      expect(shown, greaterThan(5));
      await tester.pump(const Duration(milliseconds: 4));
      shown = firstRowTop(tester) - 62;
    }
    expect(shown, lessThanOrEqualTo(5));
    expect(shown, greaterThan(0));
  });

  testWidgets('done while the finger holds, the control stays until the '
      'released content comes within 4 points of home', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final done = Completer<void>();
    await tester.pumpWidget(
      _app(() => done.future, title: const Text('Updating')),
    );
    final gesture = await pullRefresh(tester, 700);
    done.complete();
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(titleOpacity(tester), greaterThan(0));
    await gesture.up();
    var shown = firstRowTop(tester) - 62;
    while (titleOpacity(tester) > 0) {
      expect(shown, greaterThan(5));
      await tester.pump(const Duration(milliseconds: 4));
      shown = firstRowTop(tester) - 62;
    }
    expect(shown, lessThanOrEqualTo(5));
  });

  testWidgets('a screen reader hears the control while it refreshes', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final semantics = tester.ensureSemantics();
    final done = Completer<void>();
    await tester.pumpWidget(
      _app(() => done.future, title: const Text('Updating')),
    );
    expect(find.semantics.byLabel('Loading...'), findsNothing);
    final gesture = await pullRefresh(tester, 700);
    await gesture.up();
    await tester.pumpMotionFrames(90);
    expect(find.semantics.byLabel('Loading...'), findsOneWidget);
    done.complete();
    await tester.pumpMotionFrames(90);
    expect(find.semantics.byLabel('Loading...'), findsNothing);
    semantics.dispose();
  });

  testWidgets('a fling that carries the content past the trigger after the '
      'finger lifted starts no refresh', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    var refreshes = 0;
    await tester.pumpWidget(_app(() async => refreshes++));
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 90),
      6000,
    );
    await tester.pumpMotionFrames(90);
    expect(refreshes, 0);
    expect(firstRowTop(tester), 62);
  });

  testWidgets('a pull that starts the refresh plays a light impact once, '
      'and the content springing back past the trigger starts no other', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final haptics = MotionHapticRecorder();
    final done = Completer<void>();
    var refreshes = 0;
    await tester.pumpWidget(
      _app(() {
        refreshes++;
        return done.future;
      }, player: haptics),
    );
    final gesture = await pullRefresh(tester, 120);
    expect(haptics.played, isEmpty);
    await gesture.moveBy(const Offset(0, 580));
    for (var i = 0; i < 4; i++) {
      await gesture.moveBy(const Offset(0, 20));
      await tester.pump(glassPumpStep);
    }
    expect(haptics.played, [MotionHaptic.lightImpact]);
    await gesture.up();
    done.complete();
    await tester.pumpMotionFrames(90);
    expect(haptics.played, [MotionHaptic.lightImpact]);
    expect(
      refreshes,
      1,
      reason: 'no other refresh as the content springs back',
    );
  });
}
