import 'dart:ui' show SemanticsAction, Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

import 'conformance/harness.dart' show globalRect;
import 'presentations/support.dart' show focusedLabel;
import 'support/bar_items.dart';

Widget _app(
  Widget page, {
  TextDirection direction = TextDirection.ltr,
}) {
  final app = WidgetsApp(
    color: const Color(0xFFFFFFFF),
    builder: (context, child) =>
        Directionality(textDirection: direction, child: child!),
    pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, _, _) => builder(context),
    ),
    home: page,
  );
  return MediaQuery(
    data: MediaQueryData(
      size: GlassTestWindows.iPhone.size,
      devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
      padding: GlassTestWindows.iPhone.padding,
    ),
    child: Directionality(
      textDirection: direction,
      child: GlassTestScope(child: app),
    ),
  );
}

final _presses = <String>[];

GlassBarItem _item(String label) => barIcon(
  label,
  key: ValueKey(label),
  onPressed: () => _presses.add(label),
);

Widget _page({List<GlassBarItem>? trailing}) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(
    title: const Text('Page'),
    leading: [_item('A')],
    trailing:
        trailing ??
        [
          GlassBarItem(
            icon: const SizedBox.square(key: Key('Look'), dimension: 22),
            semanticLabel: 'Look',
            menuChildren: [
              GlassMenuItem(title: 'First', onPressed: () {}),
              const GlassMenuItem(title: 'Second'),
            ],
          ),
          _item('Edit'),
        ],
  ),
  child: const SizedBox.expand(),
);

Future<void> _phone(WidgetTester tester, Widget app) async {
  GlassTestWindows.iPhone.apply(tester);
  _presses.clear();
  await tester.pumpWidget(app);
  await tester.pump();
  await tester.pump();
}

Rect _rectOf(WidgetTester tester, String label) =>
    globalRect(tester, tester.getSemantics(find.bySemanticsLabel(label)));

// The items in reading order: left to right, or right to left.
List<String> _reading(WidgetTester tester, TextDirection direction) {
  final labels = ['A', 'Look', 'Edit'];
  labels.sort((a, b) {
    final x = _rectOf(tester, a).center.dx.compareTo(
      _rectOf(tester, b).center.dx,
    );
    return direction == TextDirection.ltr ? x : -x;
  });
  return labels;
}

Future<List<String?>> _tabs(WidgetTester tester, int count) async {
  final reached = <String?>[];
  for (var i = 0; i < count; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    reached.add(focusedLabel(tester));
  }
  return reached;
}

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('Tab stops at each item in reading order and the arrows move '
        'between neighbours, ${direction.name}', (tester) async {
      await _phone(tester, _app(_page(), direction: direction));
      final order = _reading(tester, direction);
      expect(await _tabs(tester, 3), order);

      final left = direction == TextDirection.ltr
          ? LogicalKeyboardKey.arrowLeft
          : LogicalKeyboardKey.arrowRight;
      final right = direction == TextDirection.ltr
          ? LogicalKeyboardKey.arrowRight
          : LogicalKeyboardKey.arrowLeft;
      await tester.sendKeyEvent(left);
      await tester.pump();
      expect(focusedLabel(tester), order[1]);
      await tester.sendKeyEvent(left);
      await tester.pump();
      expect(focusedLabel(tester), order[0]);
      await tester.sendKeyEvent(right);
      await tester.pump();
      expect(focusedLabel(tester), order[1]);
      expect(_presses, isEmpty);
    });
  }

  testWidgets('a menu opened by keyboard grows out of its item', (
    tester,
  ) async {
    await _phone(tester, _app(_page()));
    final glyph = find.byKey(const Key('Look'));
    final original = glyph.evaluate().single;
    final source = tester.getCenter(glyph);
    final order = _reading(tester, TextDirection.ltr);
    await _tabs(tester, order.indexOf('Look') + 1);
    expect(focusedLabel(tester), 'Look');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump(glassPumpStep);
    final copy = glyph.evaluate().where((e) => !identical(e, original));
    expect(copy, hasLength(1));
    final near = (copy.single.renderObject! as RenderBox).localToGlobal(
      const Offset(11, 11),
    );
    expect((near - source).distance, lessThan(12));
    await tester.settleMotion();
    expect(find.text('First'), findsOneWidget);
    final look = tester.getSemantics(find.bySemanticsLabel('Look').first);
    expect(look.getSemanticsData().flagsCollection.isExpanded, Tristate.isTrue);
  });

  testWidgets('each item is one enabled, focusable node with its label; only '
      'the menu item reads as collapsed', (tester) async {
    await _phone(tester, _app(_page()));
    for (final label in ['A', 'Look', 'Edit']) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      final data = tester
          .getSemantics(find.bySemanticsLabel(label))
          .getSemanticsData();
      final flags = data.flagsCollection;
      expect(flags.isEnabled, Tristate.isTrue, reason: label);
      expect(flags.isFocused, Tristate.isFalse, reason: label);
      expect(data.hasAction(SemanticsAction.focus), isTrue, reason: label);
      expect(
        flags.isExpanded,
        label == 'Look' ? Tristate.isFalse : Tristate.none,
        reason: label,
      );
    }
  });

  testWidgets('a tap at the edge of the 44 point target presses the item', (
    tester,
  ) async {
    await _phone(tester, _app(_page()));
    final glyph = tester.getRect(find.byKey(const Key('Edit')));
    final target = _rectOf(tester, 'Edit');
    expect(target.bottom - glyph.bottom, greaterThan(8));
    await tester.tapAt(Offset(glyph.center.dx, target.bottom - 1));
    await tester.settleMotion();
    expect(_presses, ['Edit']);
  });

  testWidgets('an item that leaves takes no input and is not read', (
    tester,
  ) async {
    late StateSetter set;
    var old = true;
    await _phone(
      tester,
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return _page(trailing: [_item(old ? 'Old' : 'New')]);
          },
        ),
      ),
    );
    final at = tester.getCenter(find.byKey(const Key('Old')));
    set(() => old = false);
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(find.byKey(const Key('Old')), findsOneWidget, reason: 'it fades');
    expect(find.bySemanticsLabel('Old'), findsNothing);
    await tester.tapAt(at);
    await tester.settleMotion();
    expect(_presses, isNot(contains('Old')));
  });

  testWidgets(
    'a bar taken off the screen leaks nothing',
    experimentalLeakTesting: LeakTesting.settings.withTrackedAll(),
    (tester) async {
      await _phone(tester, _app(_page()));
      await tester.pumpMotionFrames(10);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(10);
    },
  );
}
