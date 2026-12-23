import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _slow = Spring.response(0.9);

/// Shows a medium and large sheet wearing [style] under a theme of [theme]
/// and returns the top of its content over the 40 frames that follow the
/// tap.
Future<List<double>> _open(
  WidgetTester tester, {
  GlassSheetStyle? style,
  GlassSheetStyle? theme,
  bool reduceMotion = false,
}) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    GlassTestApp(
      theme: GlassThemeData(styles: [?theme]),
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: page!,
      ),
      home: sheetOpener(
        (context) => showGlassSheet<void>(
          context: context,
          builder: sheetContent,
          detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
          style: style,
        ),
      ),
    ),
  );
  await tester.tap(find.text('present'));
  await tester.pump();
  return _track(tester);
}

Future<List<double>> _track(WidgetTester tester) async {
  final tops = <double>[];
  for (var i = 0; i < 40; i++) {
    await tester.pump(glassPumpStep);
    tops.add(sheetRect(tester).top);
  }
  return tops;
}

/// How far each of [tops] lies from [rest].
List<double> _off(List<double> tops, double rest) => [
  for (final top in tops) (top - rest).abs(),
];

void main() {
  testWidgets('a sheet whose style sets a slower spring comes in and moves '
      'between its detents on it, and rests where the measured sheet '
      'rests', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final measuredOpen = await _open(tester);
    await tester.settleMotion();
    final medium = sheetRect(tester);
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.pump();
    final measuredMove = await _track(tester);
    await tester.settleMotion();
    final large = sheetRect(tester);

    const style = GlassSheetStyle(motion: GlassSheetMotionStyle(spring: _slow));
    final slowOpen = await _open(tester, style: style);
    await tester.settleMotion();
    expect(sheetRect(tester), rectMoreOrLessEquals(medium, epsilon: 0.01));
    expect(sheetOf(tester).detent, GlassSheetDetent.medium);
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.pump();
    final slowMove = await _track(tester);
    await tester.settleMotion();
    expect(sheetRect(tester), rectMoreOrLessEquals(large, epsilon: 0.01));
    expect(sheetOf(tester).detent, GlassSheetDetent.large);

    final measuredIn = _off(measuredOpen, medium.top);
    final slowIn = _off(slowOpen, medium.top);
    expect(measuredIn.last, lessThan(0.5));
    expect(slowIn.last, greaterThan(20));
    for (var i = 4; i < 40; i++) {
      expect(slowIn[i], greaterThan(measuredIn[i]), reason: 'open frame $i');
    }
    final measuredUp = _off(measuredMove, large.top);
    final slowUp = _off(slowMove, large.top);
    expect(measuredUp.last, lessThan(0.5));
    expect(slowUp.last, greaterThan(10));
    for (var i = 4; i < 40; i++) {
      expect(slowUp[i], greaterThan(measuredUp[i]), reason: 'move frame $i');
    }
  });

  testWidgets("a theme's spring and an instance's fling velocity both "
      'apply', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const theme = GlassSheetStyle(motion: GlassSheetMotionStyle(spring: _slow));
    const style = GlassSheetStyle(
      motion: GlassSheetMotionStyle(flingVelocity: 400),
    );
    final measuredOpen = await _open(tester);
    await tester.settleMotion();
    final medium = sheetRect(tester);

    // A short flick up at 700 points per second: under the measured 1000
    // the sheet settles back where it was.
    final themed = await _open(tester, theme: theme);
    await tester.settleMotion();
    await tester.flingFrom(sheetRect(tester).center, const Offset(0, -40), 700);
    await tester.settleMotion();
    expect(sheetOf(tester).detent, GlassSheetDetent.medium);
    expect(_off(themed, medium.top).last, greaterThan(20));

    final both = await _open(tester, style: style, theme: theme);
    expect(_off(measuredOpen, medium.top).last, lessThan(0.5));
    expect(
      _off(both, medium.top).last,
      greaterThan(20),
      reason: "the theme's spring",
    );
    await tester.settleMotion();
    await tester.flingFrom(sheetRect(tester).center, const Offset(0, -40), 700);
    await tester.settleMotion();
    expect(
      sheetOf(tester).detent,
      GlassSheetDetent.large,
      reason: "the instance's fling velocity",
    );
  });

  testWidgets('under Reduce Motion a sheet keeps the measured law, whatever '
      'its style says', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final measured = await _open(tester, reduceMotion: true);
    await tester.settleMotion();
    const style = GlassSheetStyle(motion: GlassSheetMotionStyle(spring: _slow));
    final styled = await _open(tester, style: style, reduceMotion: true);
    for (var i = 0; i < 40; i++) {
      expect(styled[i], moreOrLessEquals(measured[i], epsilon: 0.01));
    }
  });

  group('a sheet motion made with its own values', () {
    SheetMotion sheet({
      Spring? flingSpring,
      Projection? release,
      double? flingVelocity,
    }) {
      final motion = SheetMotion(
        heights: const [400, 800],
        width: 402,
        initial: 0,
        flingSpring: flingSpring,
        release: release,
        flingVelocity: flingVelocity,
        clock: ManualMotionClock(frameRate: 120),
      );
      motion.present(0);
      motion.advance(2);
      return motion;
    }

    // Drags from screen y [from] to [to] over 0.2 s from 2 s and lets go
    // at [velocity] points per second, down positive.
    void drag(SheetMotion motion, double from, double to, double velocity) {
      motion.dragStart(2, from);
      for (var i = 1; i <= 12; i++) {
        motion.dragUpdate(2 + i / 60, from + (to - from) * i / 12);
      }
      motion.dragEnd(2.2, velocity);
    }

    test('settles where its own release projects', () {
      final measured = sheet();
      drag(measured, 500, 490, -300);
      expect(measured.index, 0);
      final far = sheet(release: const Projection(lookahead: 1));
      drag(far, 500, 490, -300);
      expect(far.index, 1);
    });

    test('goes one detent on from its own fling velocity, on its own fling '
        'spring', () {
      final measured = sheet();
      drag(measured, 500, 480, -1500);
      expect(measured.index, 1);
      final firm = sheet(flingVelocity: 2000);
      drag(firm, 500, 480, -1500);
      expect(firm.index, 0);
      final slow = sheet(flingSpring: _slow);
      drag(slow, 500, 480, -1500);
      expect(slow.index, 1);
      measured.advance(2.4);
      slow.advance(2.4);
      expect(800 - slow.height, greaterThan(800 - measured.height + 20));
    });
  });
}
