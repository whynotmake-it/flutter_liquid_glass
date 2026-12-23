import 'dart:math' as math;
import 'dart:ui' show Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  List<String> log, {
  Map<ShortcutActivator, Intent>? shortcuts,
  TextDirection direction = TextDirection.ltr,
}) => WidgetsApp(
  color: const Color(0xFF000000),
  shortcuts: shortcuts,
  builder: (context, _) => Directionality(
    textDirection: direction,
    child: GlassTestScope(
      child: FocusScope(
        autofocus: true,
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 402,
            child: GlassSwipeActions(
              trailing: [
                GlassSwipeAction(
                  title: 'Delete',
                  destructive: true,
                  onPressed: () => log.add('Delete'),
                ),
                GlassSwipeAction(
                  title: 'Flag',
                  onPressed: () => log.add('Flag'),
                ),
              ],
              child: const GlassListRow(title: Text('Message')),
            ),
          ),
        ),
      ),
    ),
  ),
);

Future<void> _open(WidgetTester tester) async {
  await tester.drag(
    find.text('Message'),
    const Offset(-200, 0),
    touchSlopX: 0,
  );
  await tester.settleMotion();
}

Future<String?> _tab(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.pump();
  return _focused(tester);
}

String? _focused(WidgetTester tester) {
  final node =
      tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode;
  String? found;
  bool visit(SemanticsNode n) {
    final data = n.getSemanticsData();
    if (data.flagsCollection.isFocused == Tristate.isTrue) {
      found = data.label;
      return false;
    }
    n.visitChildren(visit);
    return found == null;
  }

  if (node != null) visit(node);
  return found;
}

void main() {
  testWidgets('an action with an icon shows its title after it, the icon '
      'in a 20 point room 4 before it; without the title it stands alone', (
    tester,
  ) async {
    Widget app({required bool titled}) => WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, _) => Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 402,
              child: GlassSwipeActions(
                trailing: [
                  GlassSwipeAction(
                    title: 'Delete',
                    icon: const SizedBox(
                      key: Key('trash'),
                      width: 14,
                      height: 16,
                    ),
                    showsTitle: titled,
                    destructive: true,
                    onPressed: () {},
                  ),
                ],
                child: const GlassListRow(title: Text('Message')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(app(titled: true));
    await _open(tester);
    final icon = tester.getRect(find.byKey(const Key('trash')));
    final title = tester.getRect(find.text('Delete'));
    expect(title.left - icon.center.dx, closeTo(10 + 4, 0.01));
    await tester.pumpWidget(app(titled: false));
    await tester.settleMotion();
    expect(find.text('Delete'), findsNothing);
    expect(find.byKey(const Key('trash')), findsOneWidget);
  });

  testWidgets('a closed row is no Tab stop; an open row stops on each '
      'action, which shows its focus, and Space presses the focused one', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(_app(log));
    expect(await _tab(tester), isNull);
    expect(await _tab(tester), isNull);

    await _open(tester);
    final stops = {await _tab(tester), await _tab(tester)};
    expect(stops, {'Delete', 'Flag'});
    final focused = _focused(tester)!;
    final ring = tester.widget<GlassHighlightPaint>(
      find.ancestor(
        of: find.text(focused),
        matching: find.byType(GlassHighlightPaint),
      ),
    );
    expect(ring.states!.value, contains(WidgetState.focused));
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.settleMotion();
    expect(log, [focused]);
    expect(await _tab(tester), isNull);
    semantics.dispose();
  });

  testWidgets("an app's own activation key presses the focused action", (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(
      _app(
        log,
        shortcuts: {
          ...WidgetsApp.defaultShortcuts,
          const SingleActivator(LogicalKeyboardKey.space):
              const DoNothingAndStopPropagationIntent(),
          const SingleActivator(LogicalKeyboardKey.keyD):
              const ActivateIntent(),
        },
      ),
    );
    await _open(tester);
    final focused = await _tab(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(log, isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await tester.settleMotion();
    expect(log, [focused]);
    semantics.dispose();
  });

  testWidgets('an open row reads its actions as buttons where they are '
      'drawn and keeps them as custom actions; a closed row reads none', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app([]));
    expect(find.bySemanticsLabel('Delete'), findsNothing);
    expect(find.bySemanticsLabel('Flag'), findsNothing);

    await _open(tester);
    for (final label in ['Delete', 'Flag']) {
      final node = tester.getSemantics(find.bySemanticsLabel(label));
      final data = node.getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      final rect = tester.getRect(find.text(label));
      final drawn = node.transform == null
          ? node.rect
          : MatrixUtils.transformRect(node.transform!, node.rect);
      expect(drawn.width, greaterThanOrEqualTo(rect.width));
    }
    final row = tester.getSemantics(find.byType(GlassSwipeActions));
    expect(row.getSemanticsData().customSemanticsActionIds, hasLength(2));
    semantics.dispose();
  });

  testWidgets('a drag that starts on an action moves the row and presses '
      'nothing; a tap presses it', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(_app(log));
    final closed = tester.getTopLeft(find.text('Message')).dx;
    await _open(tester);
    await tester.drag(find.text('Flag'), const Offset(200, 0), touchSlopX: 0);
    await tester.settleMotion();
    expect(log, isEmpty);
    expect(tester.getTopLeft(find.text('Message')).dx, closeTo(closed, 0.5));

    await _open(tester);
    await tester.tap(find.text('Flag'));
    await tester.settleMotion();
    expect(log, ['Flag']);
    expect(tester.getTopLeft(find.text('Message')).dx, closeTo(closed, 0.5));
  });

  testWidgets('right to left, the actions open on the left and take '
      'taps there', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(_app(log, direction: TextDirection.rtl));
    await tester.drag(
      find.text('Message'),
      const Offset(200, 0),
      touchSlopX: 0,
    );
    await tester.settleMotion();
    final row = tester.getRect(find.byType(GlassSwipeActions));
    expect(tester.getCenter(find.text('Delete')).dx - row.left, lessThan(80));
    await tester.tap(find.text('Delete'));
    await tester.settleMotion();
    expect(log, ['Delete']);
  });

  group('a release, as UIKit 27.2 measured', () {
    double shown(WidgetTester tester) =>
        tester.getTopLeft(find.text('Message')).dx -
        tester.getTopLeft(find.byType(GlassSwipeActions)).dx;

    testWidgets('a quick short flick only opens the row', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(_app(log));
      final rest = shown(tester);
      await tester.flingFrom(
        tester.getCenter(find.text('Message')) + const Offset(120, 0),
        const Offset(-150, 0),
        3000,
      );
      await tester.settleMotion();
      expect(log, isEmpty);
      expect(find.text('Delete'), findsOneWidget);
      expect(shown(tester), lessThan(rest - 100));
      expect(shown(tester), greaterThan(rest - 250));
    });

    testWidgets('the row moves past the 25 point slop 1:1 and a full swipe '
        'commits only at 0.77 of the row, with a 50 point step', (
      tester,
    ) async {
      final log = <String>[];
      await tester.pumpWidget(_app(log));
      final rest = shown(tester);
      final finger = await tester.startGesture(const Offset(390, 26));
      await finger.moveBy(const Offset(-125, 0));
      await tester.pump(glassPumpStep);
      expect(shown(tester), moreOrLessEquals(rest - 100));
      await finger.moveBy(const Offset(-180, 0));
      await tester.pump(glassPumpStep);
      expect(shown(tester), moreOrLessEquals(rest - 280));
      await finger.moveBy(const Offset(-40, 0));
      await tester.pump(glassPumpStep);
      expect(shown(tester), moreOrLessEquals(rest - 320 - 50.33));
      await finger.up();
      await tester.settleMotion();
      expect(log, ['Delete']);
    });

    testWidgets('past the commit a destructive first action stands its title '
        '16 points in from its edge toward the row, through the release that '
        'performs it; back under the commit the title is centered again', (
      tester,
    ) async {
      final log = <String>[];
      await tester.pumpWidget(_app(log));
      Rect button() => tester.getRect(
        find
            .ancestor(of: find.text('Delete'), matching: find.byType(ClipRRect))
            .first,
      );
      Rect title() => tester.getRect(find.text('Delete'));
      final finger = await tester.startGesture(const Offset(390, 26));
      await finger.moveBy(const Offset(-125, 0));
      await tester.pump(glassPumpStep);
      await finger.moveBy(const Offset(-180, 0));
      await tester.pump(glassPumpStep);
      expect(title().center.dx, moreOrLessEquals(button().center.dx));
      await finger.moveBy(const Offset(-40, 0));
      await tester.pump(glassPumpStep);
      expect(title().left, moreOrLessEquals(button().left + 16));
      await finger.moveBy(const Offset(200, 0));
      await tester.pump(glassPumpStep);
      expect(title().center.dx, moreOrLessEquals(button().center.dx));
      await finger.moveBy(const Offset(-200, 0));
      await tester.pump(glassPumpStep);
      expect(title().left, moreOrLessEquals(button().left + 16));
      await finger.up();
      await tester.pump(glassPumpStep);
      await tester.pump(glassPumpStep);
      expect(title().left, moreOrLessEquals(button().left + 16));
      await tester.settleMotion();
      expect(log, ['Delete']);
    });

    testWidgets('a full swipe brought back under the commit and released '
        'moving back closes the row, wherever it stands', (tester) async {
      final clock = ManualMotionClock();
      final log = <String>[];
      await tester.pumpWidget(MotionClockScope(clock: clock, child: _app(log)));
      final rest = shown(tester);
      final finger = await tester.startGesture(const Offset(390, 26));
      for (final dx in const <double>[-345, 50, 50, 50, 50]) {
        await tester.runMotionClock(clock, glassPumpStep);
        await finger.moveBy(Offset(dx, 0));
      }
      await tester.runMotionClock(clock, const Duration(milliseconds: 300));
      await finger.up();
      await tester.runMotionClock(clock, const Duration(seconds: 2));
      expect(log, isEmpty);
      expect(shown(tester), moreOrLessEquals(rest));
    });

    testWidgets("the pan's speed at the release decides past 50 points a "
        'second, which a still finger keeps: pulled open and held, it opens '
        'even a little open; pushed back, it closes', (tester) async {
      final clock = ManualMotionClock();
      final log = <String>[];
      await tester.pumpWidget(MotionClockScope(clock: clock, child: _app(log)));
      final rest = shown(tester);
      Future<void> swipe(Offset from, List<double> moves) async {
        final finger = await tester.startGesture(from);
        for (final dx in moves) {
          await tester.runMotionClock(clock, glassPumpStep);
          await finger.moveBy(Offset(dx, 0));
        }
        await tester.runMotionClock(clock, const Duration(milliseconds: 300));
        await finger.up();
        await tester.runMotionClock(clock, const Duration(seconds: 2));
      }

      await swipe(const Offset(390, 26), [-30]);
      expect(shown(tester), lessThan(rest - 100));
      await swipe(const Offset(200, 26), [-60, 10, 10]);
      expect(shown(tester), moreOrLessEquals(rest));
      expect(log, isEmpty);
    });

    testWidgets('released with no speed, the row opens past half its strip '
        'and closes short of it', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(_app(log));
      final rest = shown(tester);
      Future<void> release(double reveal) async {
        final finger = await tester.startGesture(const Offset(390, 26));
        await finger.moveBy(Offset(-25 - reveal, 0));
        await tester.pump(glassPumpStep);
        await tester.pump(const Duration(milliseconds: 300));
        await finger.up();
        await tester.settleMotion();
      }

      await release(40);
      expect(shown(tester), moreOrLessEquals(rest));
      await release(140);
      final strip = rest - shown(tester);
      expect(strip / 2, inExclusiveRange(40, 140));
      expect(log, isEmpty);
    });
  });

  group('the look and the leading side, as UIKit 27.2 measured', () {
    Widget both(List<String> log) => WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, _) => Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 402,
              child: GlassSwipeActions(
                trailing: [
                  GlassSwipeAction(
                    title: 'Delete',
                    destructive: true,
                    onPressed: () => log.add('Delete'),
                  ),
                  GlassSwipeAction(
                    title: 'Flag',
                    onPressed: () => log.add('Flag'),
                  ),
                ],
                leading: [
                  GlassSwipeAction(
                    title: 'Pin',
                    onPressed: () => log.add('Pin'),
                  ),
                  GlassSwipeAction(
                    title: 'Read',
                    onPressed: () => log.add('Read'),
                  ),
                ],
                child: const GlassListRow(title: Text('Message')),
              ),
            ),
          ),
        ),
      ),
    );

    Rect button(WidgetTester tester, String title) => tester.getRect(
      find
          .ancestor(of: find.text(title), matching: find.byType(ClipRRect))
          .first,
    );

    testWidgets('a title grows in the footnote style up to 17 points at XXL; '
        'buttons stand 8 shorter than the strip, up to 80 beside a title '
        'alone with corners of 16 and up to 50 as capsules of icons', (
      tester,
    ) async {
      Widget app(double text) => WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(text / 17)),
          child: GlassTestScope(
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 402,
                child: GlassSwipeActions(
                  trailing: [
                    GlassSwipeAction(title: 'Delete', onPressed: () {}),
                  ],
                  leading: [
                    GlassSwipeAction(
                      title: 'Pin',
                      icon: const SizedBox(key: Key('pin')),
                      showsTitle: false,
                      onPressed: () {},
                    ),
                  ],
                  child: const GlassListRow(title: Text('Message')),
                ),
              ),
            ),
          ),
        ),
      );
      Future<Rect> open(Offset by, Finder inside) async {
        await tester.drag(find.text('Message'), by, touchSlopX: 0);
        await tester.settleMotion();
        return tester.getRect(
          find.ancestor(of: inside, matching: find.byType(ClipRRect)).first,
        );
      }

      for (final (text, title) in [(17.0, 13.0), (21.0, 17.0), (40.0, 17.0)]) {
        await tester.pumpWidget(app(text));
        final strip = tester.getSize(find.byType(GlassSwipeActions)).height - 1;
        final delete = await open(const Offset(-200, 0), find.text('Delete'));
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text('Delete'),
        );
        expect(
          paragraph.textScaler.scale(paragraph.text.style!.fontSize!),
          closeTo(title, 1e-9),
          reason: 'at $text',
        );
        expect(delete.height, math.min(strip - 8, 80), reason: 'at $text');
        final clip = tester.widget<ClipRRect>(
          find
              .ancestor(
                of: find.text('Delete'),
                matching: find.byType(ClipRRect),
              )
              .first,
        );
        expect(clip.borderRadius, BorderRadius.circular(16));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(app(text));
        final pin = await open(
          const Offset(200, 0),
          find.byKey(const Key('pin')),
        );
        expect(pin.height, math.min(strip - 8, 50), reason: 'at $text');
      }
    });

    testWidgets('open, the buttons stand 44 tall 4.67 below the row, as wide '
        'as the widest, 10 apart and 10 from the edge, and the row moves by '
        'the strip', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(both(log));
      final row = tester.getRect(find.byType(GlassSwipeActions));
      final rest = tester.getTopLeft(find.text('Message')).dx;
      await tester.drag(
        find.text('Message'),
        const Offset(-200, 0),
        touchSlopX: 0,
      );
      await tester.settleMotion();
      final delete = button(tester, 'Delete');
      final flag = button(tester, 'Flag');
      expect(delete.height, 44);
      expect(delete.top - row.top, moreOrLessEquals(4.67));
      expect(flag.width, delete.width);
      expect(delete.right, moreOrLessEquals(row.right - 10));
      expect(delete.left - flag.right, moreOrLessEquals(10));
      final strip = 10 + delete.width + 10 + flag.width + 10;
      expect(
        tester.getTopLeft(find.text('Message')).dx,
        moreOrLessEquals(rest - strip),
      );
      expect(
        find.byType(GlassSwipeActions),
        paints..rrect(color: const Color(0xFFE5E5EA)),
      );
    });

    testWidgets('under a finger a button grows from nothing as its place '
        'opens, the outermost first', (tester) async {
      await tester.pumpWidget(both([]));
      final finger = await tester.startGesture(
        tester.getCenter(find.text('Message')),
      );
      await finger.moveBy(const Offset(-25 - 40, 0));
      await tester.pump(glassPumpStep);
      expect(button(tester, 'Delete').width, greaterThan(0));
      expect(button(tester, 'Delete').width, lessThan(60));
      expect(find.text('Flag'), findsNothing);
      await finger.moveBy(const Offset(-130, 0));
      await tester.pump(glassPumpStep);
      final delete = button(tester, 'Delete');
      expect(find.text('Flag'), findsOneWidget);
      expect(button(tester, 'Flag').width, lessThan(delete.width));
      await finger.up();
      await tester.settleMotion();
    });

    testWidgets('a swipe toward the leading edge opens the leading actions '
        'there, the first outermost; past 0.525 of the row it commits and '
        'the row resists, and a release performs it', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(both(log));
      final row = tester.getRect(find.byType(GlassSwipeActions));
      await tester.drag(
        find.text('Message'),
        const Offset(150, 0),
        touchSlopX: 0,
      );
      await tester.settleMotion();
      expect(button(tester, 'Pin').left, moreOrLessEquals(row.left + 10));
      expect(
        button(tester, 'Read').left,
        greaterThan(button(tester, 'Pin').right),
      );
      expect(log, isEmpty);
      await tester.tapAt(row.centerRight - const Offset(20, 0));
      await tester.settleMotion();

      final rest = tester.getTopLeft(find.text('Message')).dx;
      final finger = await tester.startGesture(
        row.centerLeft + const Offset(40, 0),
      );
      await finger.moveBy(const Offset(25 + 300, 0));
      await tester.pump(glassPumpStep);
      const commit = SwipeActionsMotion.commitShare * 402;
      final at = tester.getTopLeft(find.text('Message')).dx - rest;
      expect(at, moreOrLessEquals(commit + math.pow(300 - commit, 0.7)));
      expect(find.text('Read'), findsNothing);
      await finger.up();
      await tester.settleMotion();
      expect(log, ['Pin']);
      expect(
        tester.getTopLeft(find.text('Message')).dx,
        moreOrLessEquals(rest),
      );
    });

    testWidgets('a row with trailing actions only stays put and untinted '
        'under a drag toward its leading edge', (tester) async {
      await tester.pumpWidget(_app([]));
      double at() => tester.getTopLeft(find.text('Message')).dx;
      final rest = at();
      final finger = await tester.startGesture(
        tester.getCenter(find.text('Message')),
      );
      await finger.moveBy(const Offset(25 + 60, 0));
      await tester.pump(glassPumpStep);
      expect(at(), rest);
      expect(
        find.byType(GlassSwipeActions),
        isNot(paints..rrect(color: const Color(0xFFE5E5EA))),
      );
      await finger.up();
      await tester.settleMotion();
    });

    testWidgets('after a release the buttons scale in, overshooting, and '
        'stand whole', (tester) async {
      await tester.pumpWidget(both([]));
      final row = tester.getRect(find.byType(GlassSwipeActions));
      final finger = await tester.startGesture(row.center);
      await tester.pump(glassPumpStep);
      await finger.moveBy(const Offset(-25 - 30, 0));
      await tester.pump(glassPumpStep);
      await finger.up();
      final widths = <double>[];
      for (var i = 0; i < 40; i++) {
        await tester.pump(glassPumpStep);
        var scale = 1.0;
        expect(
          find.byType(GlassSwipeActions),
          paints..everything((method, arguments) {
            if (method == #transform) {
              scale = (arguments[0] as List<double>)[0];
            }
            return true;
          }),
        );
        widths.add(scale);
      }
      expect(widths.reduce((a, b) => a < b ? a : b), lessThan(0.5));
      expect(widths.reduce((a, b) => a > b ? a : b), greaterThan(1.01));
      await tester.settleMotion();
      expect(find.text('Delete'), findsOneWidget);
      expect(find.text('Flag'), findsOneWidget);
    });
  });

  group('room, as iOS 27.2 stands the actions at every text size', () {
    Widget app(
      List<GlassSwipeAction> trailing, {
      double row = 53,
      double text = 17,
    }) => WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, _) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(text / 17)),
        child: GlassTestScope(
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 402,
              child: GlassSwipeActions(
                trailing: trailing,
                child: SizedBox(
                  height: row,
                  child: const Center(child: Text('Message')),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    GlassSwipeAction iconAndTitle(String title) => GlassSwipeAction(
      title: title,
      icon: SizedBox(key: Key(title)),
      onPressed: () {},
    );
    // Short of a full swipe's commit, 0.525 of the row for actions that
    // do not destroy.
    Future<void> open(WidgetTester tester) async {
      await tester.drag(
        find.text('Message'),
        const Offset(-200, 0),
        touchSlopX: 0,
      );
      await tester.settleMotion();
    }

    Rect pill(WidgetTester tester, Finder inside) => tester.getRect(
      find.ancestor(of: inside, matching: find.byType(ClipRRect)).first,
    );

    testWidgets('where every action has an icon and a title and the strip is '
        '60 tall, the icon stands in a capsule 60 wide with the title 4 '
        'below in secondaryLabel, the two centered; at room for 50 it is a '
        '50 point circle', (tester) async {
      // Rows of AX1, AX3 and AX4 (iOS 27.2 simulator: strips 63.67, 78 and
      // 86.33), and XXXL's 59, which keeps the title beside the icon.
      for (final row in [64.67, 79.0, 87.33, 60.0]) {
        await tester.pumpWidget(
          app(
            [
              iconAndTitle('Delete'),
              iconAndTitle('Flag'),
            ],
            row: row,
            text: 40,
          ),
        );
        await open(tester);
        final box = tester.getRect(find.byType(GlassSwipeActions));
        final room = row - 1 - 8;
        final delete = pill(tester, find.byKey(const Key('Delete')));
        final flag = pill(tester, find.byKey(const Key('Flag')));
        final title = tester.getRect(find.text('Delete'));
        if (row == 60) {
          expect(delete.height, 50, reason: 'row $row');
          expect(title.center.dy, moreOrLessEquals(delete.center.dy));
          continue;
        }
        final button = math.min<double>(50, room - title.height - 4);
        final wide = button == 50 ? 50.0 : 60.0;
        expect(delete.size, Size(wide, button), reason: 'row $row');
        expect(flag.size, Size(wide, button), reason: 'row $row');
        expect(title.top - delete.bottom, moreOrLessEquals(4));
        expect(title.center.dx, moreOrLessEquals(delete.center.dx));
        expect(
          delete.top - box.top - 0.67,
          moreOrLessEquals((room - button - 4 - title.height) / 2 + 4),
          reason: 'row $row',
        );
        // Each column as wide as the widest title or button, its button
        // centered on it.
        final column = math.max(title.width, wide);
        expect(delete.center.dx, moreOrLessEquals(box.right - 10 - column / 2));
        expect(
          flag.center.dx,
          moreOrLessEquals(box.right - 10 - column - 10 - column / 2),
        );
        expect(
          tester.widget<Text>(find.text('Delete')).style!.color,
          GlassDynamicColor.resolve(
            GlassColors.secondaryLabel,
            tester.element(find.text('Delete')),
          ),
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('an icon alone is a 50 point circle once the buttons of its '
        'side are capped at 50, and 60 wide below the cap or beside a '
        'title alone', (tester) async {
      final pin = GlassSwipeAction(
        title: 'Pin',
        icon: const SizedBox(key: Key('pin')),
        showsTitle: false,
        onPressed: () {},
      );
      final read = GlassSwipeAction(title: 'R', onPressed: () {});
      for (final (row, side, size) in [
        (53.0, [pin], const Size(60, 44)),
        (70.0, [pin], const Size(50, 50)),
        (70.0, [pin, read], const Size(60, 61)),
      ]) {
        await tester.pumpWidget(app(side, row: row));
        await open(tester);
        expect(
          pill(tester, find.byKey(const Key('pin'))).size,
          size,
          reason: 'row $row, ${side.length} actions',
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('the buttons share the widest width where the row holds '
        'them so, else each takes its own, and where it does not hold even '
        'that, an action with an icon drops its title', (tester) async {
      await tester.pumpWidget(
        app([
          GlassSwipeAction(title: 'Delete', onPressed: () {}),
          GlassSwipeAction(title: 'Flag', onPressed: () {}),
        ]),
      );
      await open(tester);
      final delete = pill(tester, find.text('Delete'));
      expect(pill(tester, find.text('Flag')).width, delete.width);
      expect(
        delete.width,
        moreOrLessEquals(tester.getSize(find.text('Delete')).width + 24),
      );
      await tester.pumpWidget(const SizedBox());

      await tester.pumpWidget(
        app([
          GlassSwipeAction(title: 'Delete', onPressed: () {}),
          GlassSwipeAction(title: 'Move elsewhere', onPressed: () {}),
        ]),
      );
      await open(tester);
      for (final title in ['Delete', 'Move elsewhere']) {
        expect(
          pill(tester, find.text(title)).width,
          moreOrLessEquals(tester.getSize(find.text(title)).width + 24),
          reason: title,
        );
      }
      final row = tester.getRect(find.byType(GlassSwipeActions));
      final own = pill(tester, find.text('Delete'));
      final next = pill(tester, find.text('Move elsewhere'));
      expect(own.right, moreOrLessEquals(row.right - 10));
      expect(own.left - next.right, moreOrLessEquals(10));
      expect(
        tester.getTopLeft(find.text('Message')).dx,
        moreOrLessEquals(
          (row.width - tester.getSize(find.text('Message')).width) / 2 +
              row.left -
              (10 + own.width + 10 + next.width + 10),
        ),
      );
      await tester.pumpWidget(const SizedBox());

      const titles = ['Delete', 'Archive', 'Flag', 'Move'];
      await tester.pumpWidget(app([for (final t in titles) iconAndTitle(t)]));
      await open(tester);
      for (final title in titles) {
        expect(find.text(title), findsNothing, reason: title);
        expect(pill(tester, find.byKey(Key(title))).width, 60, reason: title);
      }
    });
  });

  group('a full swipe past the commit', () {
    Widget row(List<GlassSwipeAction> trailing, {String title = 'Message'}) =>
        WidgetsApp(
          color: const Color(0xFF000000),
          builder: (context, _) => GlassTestScope(
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 402,
                child: GlassSwipeActions(
                  trailing: trailing,
                  child: GlassListRow(title: Text(title)),
                ),
              ),
            ),
          ),
        );

    Future<void> swipe(WidgetTester tester) async {
      await tester.drag(
        find.text('Message'),
        const Offset(-390, 0),
        touchSlopX: 0,
      );
      await tester.settleMotion();
    }

    for (final destructive in [false, true]) {
      testWidgets('performs a ${destructive ? 'destructive ' : ''}trailing '
          'action once and leaves the row ${destructive ? 'off' : 'at home'}', (
        tester,
      ) async {
        final log = <String>[];
        await tester.pumpWidget(
          row([
            GlassSwipeAction(
              title: 'Act',
              destructive: destructive,
              onPressed: () => log.add('Act'),
            ),
          ]),
        );
        final home = tester.getTopLeft(find.text('Message')).dx;
        await swipe(tester);
        expect(log, ['Act']);
        expect(
          tester.getTopLeft(find.text('Message')).dx,
          destructive ? home - 402 : home,
        );
      });
    }
  });

  testWidgets('an open row whose actions go closes, and its controller tells '
      'after the frame', (tester) async {
    final controller = GlassSwipeActionsController();
    addTearDown(controller.dispose);
    Widget app({required bool acts}) => WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, _) => GlassTestScope(
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 402,
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, child) => GlassSwipeActions(
                controller: controller,
                trailing: [
                  if (acts) GlassSwipeAction(title: 'Flag', onPressed: () {}),
                ],
                child: child!,
              ),
              child: const GlassListRow(title: Text('Message')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(app(acts: true));
    final home = tester.getTopLeft(find.text('Message')).dx;
    controller.open();
    await tester.settleMotion();
    expect(tester.getTopLeft(find.text('Message')).dx, lessThan(home - 40));
    await tester.pumpWidget(app(acts: false));
    await tester.settleMotion();
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.text('Message')).dx, home);
    expect(controller.openSide, isNull);
  });
}
