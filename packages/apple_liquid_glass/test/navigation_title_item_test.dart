import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/bar_items.dart';

Widget _app(
  GlobalKey<NavigatorState> navigator,
  Widget home, {
  TextDirection direction = TextDirection.ltr,
}) => WidgetsApp(
  navigatorKey: navigator,
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => Directionality(
    textDirection: direction,
    child: MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(padding: const EdgeInsets.only(top: 62, bottom: 34)),
      child: GlassTestScope(child: child!),
    ),
  ),
  home: home,
);

Widget _page(
  String title, {
  GlassBarItem? titleItem,
  List<GlassBarEntry> leading = const [],
  List<GlassBarEntry> trailing = const [],
  GlassNavigationBarStyle? style,
}) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(
    title: Text(title),
    titleItem: titleItem,
    leading: leading,
    trailing: trailing,
    style: style,
  ),
  child: const ColoredBox(color: Color(0xFFFFFFFF)),
);

const _content = Key('content');

GlassBarItem _custom() => const GlassBarItem.custom(
  child: SizedBox.expand(key: _content),
);

Future<void> _phone(WidgetTester tester, {double width = 402}) async {
  tester.view.physicalSize = Size(width * 3, 874 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

// Every capsule body the bars draw now, in global coordinates.
List<Rect> _capsules(WidgetTester tester) => [
  for (final probe in tester.probeGlassContainers())
    for (final body in probe.unions)
      if (body.frame.rect != null && body.isShown) body.scaledRect,
];

Rect _capsuleAt(WidgetTester tester, Finder finder) => _capsules(
  tester,
).singleWhere((rect) => rect.contains(tester.getCenter(finder)));

Future<void> _pushed(
  WidgetTester tester,
  GlobalKey<NavigatorState> navigator,
  Widget page,
) async {
  unawaited(
    navigator.currentState!.push(GlassPageRoute<void>(builder: (_) => page)),
  );
  await tester.settleMotion();
}

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('a title item fills the room between the back button and the '
        'trailing capsule, 12 points from each, its content as wide as its '
        'capsule (${direction.name})', (tester) async {
      await _phone(tester);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        _app(navigator, _page('Home'), direction: direction),
      );
      await _pushed(
        tester,
        navigator,
        _page(
          'Thread',
          titleItem: _custom(),
          trailing: [barIcon('a'), barIcon('b')],
        ),
      );
      final title = _capsuleAt(tester, find.byKey(_content));
      final trailing = _capsuleAt(tester, find.byKey(const Key('a')));
      final back = _capsules(tester).singleWhere(
        (rect) => rect != title && rect != trailing,
      );
      final rtl = direction == TextDirection.rtl;
      final (before, after) = rtl ? (trailing, back) : (back, trailing);
      expect(title.left - before.right, moreOrLessEquals(12, epsilon: 0.01));
      expect(after.left - title.right, moreOrLessEquals(12, epsilon: 0.01));
      const metrics = GlassBarMetrics.navigation;
      expect(
        tester.getSize(find.byKey(_content)).width,
        moreOrLessEquals(
          title.width - 2 * metrics.capsulePadding,
          epsilon: 0.01,
        ),
      );
      expect(
        tester.getCenter(find.byKey(_content)).dx,
        moreOrLessEquals(title.center.dx, epsilon: 0.01),
      );
      expect(find.text('Thread'), findsNothing);
    });
  }

  for (final menu in [false, true]) {
    testWidgets('a button title item draws its label in the middle of its '
        'capsule${menu ? ', with a menu' : ''}', (tester) async {
      await _phone(tester);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        _app(
          navigator,
          _page(
            'Home',
            titleItem: GlassBarItem(
              label: const Text('Thread', key: Key('label')),
              onPressed: menu ? null : () {},
              menuChildren: menu
                  ? [GlassMenuItem(title: 'Today', onPressed: () {})]
                  : null,
            ),
            trailing: [barIcon('a')],
          ),
        ),
      );
      await tester.settleMotion();
      final title = _capsuleAt(tester, find.byKey(const Key('label')));
      expect(title.width, greaterThan(200));
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(const Key('label')),
          matching: find.byType(RichText),
        ),
      );
      final drawn = paragraph
          .getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 6),
          )
          .map((box) => box.toRect())
          .reduce((a, b) => a.expandToInclude(b))
          .shift(paragraph.localToGlobal(Offset.zero));
      expect(drawn.center.dx, moreOrLessEquals(title.center.dx, epsilon: 0.5));
      expect(drawn.center.dy, moreOrLessEquals(title.center.dy, epsilon: 1.5));
    });
  }

  testWidgets('a press on a button title item lifts its capsule', (
    tester,
  ) async {
    await _phone(tester);
    final navigator = GlobalKey<NavigatorState>();
    const label = Key('label');
    await tester.pumpWidget(
      _app(
        navigator,
        _page(
          'Home',
          titleItem: GlassBarItem(
            label: const Text('Thread', key: label),
            onPressed: () {},
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final rest = _capsuleAt(tester, find.byKey(label));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(label)),
    );
    await tester.pumpMotionFrames(20);
    expect(
      _capsuleAt(tester, find.byKey(label)).width,
      greaterThan(rest.width + 1),
    );
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('as the bar narrows the trailing and leading buttons fold into '
      'the overflow menu before a title item narrows below its minimum, at '
      'metrics of its own', (tester) async {
    await _phone(tester, width: 320);
    final navigator = GlobalKey<NavigatorState>();
    final metrics = GlassBarMetrics.navigation.copyWith(
      groupGap: 16,
      capsulePadding: 6,
      titleItemMinWidth: 200,
    );
    await tester.pumpWidget(
      _app(
        navigator,
        _page(
          'Home',
          titleItem: _custom(),
          leading: [barIcon('x')],
          trailing: [
            for (final name in ['a', 'b', 'c', 'd']) barIcon(name),
          ],
          style: GlassNavigationBarStyle(metrics: metrics),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.bySemanticsLabel('x'), findsNothing);
    expect(find.bySemanticsLabel('a'), findsNothing);
    final title = _capsuleAt(tester, find.byKey(_content));
    expect(title.width, greaterThanOrEqualTo(200 - 0.01));
    final others = _capsules(tester).where((rect) => rect != title).toList();
    expect(others, hasLength(1), reason: 'the overflow button alone');
    expect(
      others.single.left - title.right,
      moreOrLessEquals(16, epsilon: 0.01),
    );
  });

  testWidgets('a push to a page without a title item takes it away, and the '
      'pop brings it back', (tester) async {
    await _phone(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(navigator, _page('Home', titleItem: _custom())),
    );
    await tester.settleMotion();
    expect(find.byKey(_content), findsOneWidget);
    await _pushed(tester, navigator, _page('Next'));
    expect(find.byKey(_content), findsNothing);
    expect(find.text('Next'), findsOneWidget);
    navigator.currentState!.pop();
    await tester.settleMotion();
    expect(find.byKey(_content), findsOneWidget);
    expect(_capsuleAt(tester, find.byKey(_content)).width, greaterThan(200));
  });
}
