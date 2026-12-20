---
name: apple-liquid-glass-test-widget-tests
description: >-
  Use when writing or fixing widget tests or goldens for an app built on
  apple_liquid_glass with the apple_liquid_glass_test package (GlassTestApp,
  GlassTester actions such as toggleGlassSwitch or pickGlassMenuItem,
  settleMotion, expectFramesRest, expectGlassGolden, GlassTestWindows,
  GlassAccessibilitySettings, MotionClockTester), or when an app draws frames
  or builds widgets it has no need to.
---

# Widget tests for apps on apple_liquid_glass

`apple_liquid_glass_test` goes in `dev_dependencies` beside `flutter_test`.

## Rules

- Reset the motion clock before each test with
  `setUp(MotionClock.debugReset)`. The clock belongs to the process, so
  without the reset a moving value or a toast's stay carries over from the
  test before.
- Pump a screen in `GlassTestApp(home: ...)`, which draws glass flat under a
  `GlassTestScope`. Its `builder` wraps every page, presentations included.
  Pump the app itself only to test its own routes, localizations or
  `GlassScope`.
- Act through `GlassTester`, an extension on `WidgetTester`, not with raw taps
  and drags. It has an action for nearly every gesture, such as
  `toggleGlassSwitch`, `enterGlassText`, `selectGlassTab`,
  `pickGlassMenuItem`, `pickGlassAlertAction` and `dragGlassSheet`. Read the
  extension before you write a raw gesture. Each action ends settled.
- After a raw action, wait with `await tester.settleMotion()`, not
  `pumpAndSettle`. `pumpAndSettle` steps by 100 ms, which a spring crosses in
  large jumps. `pumpMotionFrames(n)` steps exactly n frames.
- `settleMotion` waits only for a `MotionValue` that something listens to.
  Test a value through the widget that shows it, or listen to it before you
  settle.
- Test that a screen stops drawing once nothing moves on it with
  `await tester.expectFramesRest()`. A screen that keeps drawing looks right and
  passes every other test. The failure names what built and painted. A screen
  that moves on purpose passes its rate: `framesPerSecond: 20` for a
  `GlassActivityIndicator`.
- Hold what a drag builds with `tester.watchFrameWork(...)` and its
  `mostRebuilt`. A control builds some tens of widgets a frame, and a page that
  builds itself again builds hundreds.
- Find what the glass widgets draw with `find.glassBarItem(key)`,
  `find.glassTab(tab)`, `find.glassListRow(row)` and
  `find.semantics.glassMenuItem(title)`. These finders tell the widget's text
  apart from the same text drawn elsewhere.
- Lay the view out as a device with a `GlassTestWindows` entry, such as
  `GlassTestWindows.iPhone.apply(tester)`. Entries cover iPads and the iPhone
  Duo's cover and inner screens. The size resets at the end of the test.
- Run a screen under every Dynamic Type size and accessibility trait with
  `GlassAccessibilitySettings.all`.
- Take goldens with `await tester.expectGlassGolden(finder, 'goldens/x.png')`.
  It waits for the glass to load and the motion to rest. `matchesGoldenFile`
  captures a widget without what lies under it, so it shows glass over
  nothing. Under `GlassTestApp` the glass is flat, so a golden draws the same
  on every machine. A file that pumps liquid glass
  awaits `precacheGlass()` in `setUpAll`.
- Run a test of liquid glass (a `GlassScope` of its own, not `GlassTestApp`)
  with `flutter test --enable-impeller --enable-flutter-gpu`. Without the
  flags it draws fake glass, and nothing fails until a golden differs. Render
  and compare its goldens on one OS version and GPU, such as one CI image.
- Run a tree on its own `ManualMotionClock` under a `MotionClockScope` with
  `runMotionClock(clock, duration)`. `expectOnMotionClock` fails when part of
  the tree moves on another clock.
- `probeGlassContainer()` reads the glass bodies a `GlassContainer` draws.
- Pass a `GlassTestKeyboard` as the app's `keyboardReader` to test a keyboard.
  Move it with `raiseGlassKeyboard` and `lowerGlassKeyboard`.

## Examples

A flow through a screen. Every sample here imports these three:

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(MotionClock.debugReset);

  testWidgets('an alarm turns on, then goes', (tester) async {
    await tester.pumpWidget(const GlassTestApp(home: AlarmPage()));
    await tester.toggleGlassSwitch(find.byType(GlassSwitch));
    await tester.pickGlassContextMenuItem(find.text('7:00'), 'Delete');
    await tester.pickGlassAlertAction('Delete Alarm');
    expect(find.text('7:00'), findsNothing);
  });
}
```

What the screen costs at rest and under a finger:

```dart
void main() {
  setUp(MotionClock.debugReset);

  testWidgets('the alarms rest, and a drag builds the slider alone', (
    tester,
  ) async {
    await tester.pumpWidget(const GlassTestApp(home: AlarmPage()));
    await tester.expectFramesRest();

    final work = await tester.watchFrameWork(
      () => tester.setGlassSlider(find.byType(GlassSlider), 0.8),
    );
    expect(work.mostRebuilt, lessThan(100), reason: '$work');
  });
}
```

The same screen under every accessibility setting:

```dart
void main() {
  setUp(MotionClock.debugReset);

  for (final setting in GlassAccessibilitySettings.all) {
    testWidgets('alarms lay out at ${setting.name}', (tester) async {
      await tester.pumpWidget(
        GlassTestApp(
          home: const AlarmPage(),
          builder: (context, child) => setting.wrap(child!),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
```
