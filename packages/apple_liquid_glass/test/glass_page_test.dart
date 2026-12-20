import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/page_route.dart'
    show GlassPageWrap;
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/page_zoom.dart';
import 'support/windows.dart';

const _detail = Key('detail');

typedef _Pages = ValueNotifier<List<Page<Object?>>>;

Widget _app(
  _Pages pages, {
  List<Page<Object?>>? removed,
  Widget Function(BuildContext, GlassPage<Object?>, Widget)? wrap,
}) {
  Widget navigator(BuildContext context, List<Page<Object?>> list, _) =>
      Navigator(
        restorationScopeId: 'nav',
        pages: list,
        onDidRemovePage: (page) {
          removed?.add(page);
          pages.value = [...pages.value]..remove(page);
        },
      );
  final Widget stack = ValueListenableBuilder(
    valueListenable: pages,
    builder: navigator,
  );
  return WidgetsApp(
    color: const Color(0xFF000000),
    restorationScopeId: 'app',
    builder: (context, _) => GlassTestScope(
      child: wrap == null ? stack : GlassPageWrap(wrap: wrap, child: stack),
    ),
  );
}

const _root = GlassPage<void>(
  key: ValueKey('root'),
  child: ColoredBox(
    color: Color(0xFFF2F2F7),
    child: Center(child: Text('Root')),
  ),
);

Widget _page(String text) => ColoredBox(
  key: _detail,
  color: const Color(0xFFFFFFFF),
  child: Center(child: Text(text)),
);

GlassPageRoute<Object?> _routeOf(WidgetTester tester, Finder finder) =>
    ModalRoute.of(tester.element(finder))! as GlassPageRoute<Object?>;

void main() {
  testWidgets('a page set on a navigator outside a tab slides in and pops '
      'through onDidRemovePage', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final pages = _Pages([_root]);
    addTearDown(pages.dispose);
    final removed = <Page<Object?>>[];
    await tester.pumpWidget(_app(pages, removed: removed));
    final detail = GlassPage<void>(
      key: const ValueKey('detail'),
      child: _page('Detail'),
    );
    pages.value = [_root, detail];
    await tester.pump();
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    final moving = tester.getRect(find.byKey(_detail));
    expect(moving.left, greaterThan(0));
    expect(moving.left, lessThan(402));
    await tester.settleMotion();
    expect(tester.getRect(find.byKey(_detail)).left, 0);
    expect(_routeOf(tester, find.byKey(_detail)), isA<GlassPageRoute<void>>());

    await tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
    await tester.settleMotion();
    expect(removed, [detail]);
    expect(find.byKey(_detail), findsNothing);
    expect(find.text('Root'), findsOneWidget);
  });

  testWidgets('a page with a source zooms out of it', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final link = MotionSource();
    final root = GlassPage<void>(
      key: const ValueKey('root'),
      child: Center(
        child: GlassZoomSource(
          source: link,
          child: const SizedBox(key: Key('card'), width: 160, height: 100),
        ),
      ),
    );
    final pages = _Pages([root]);
    addTearDown(pages.dispose);
    await tester.pumpWidget(_app(pages));
    final card = tester.getRect(find.byKey(const Key('card')));
    pages.value = [
      root,
      GlassPage<void>(
        key: const ValueKey('detail'),
        source: link,
        child: _page('Detail'),
      ),
    ];
    await tester.pump();
    await tester.pump(glassPumpStep);
    final early = tester.getRect(find.byKey(_detail));
    expect(early.width, lessThan(402));
    expect(early.width, greaterThan(card.width - 1));
    await tester.settleMotion();
    expect(
      tester.getRect(find.byKey(_detail)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
    expect(link.isHidden, isTrue);
  });

  testWidgets('a page of an equal key with a new child shows the new child '
      'in the same route', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final pages = _Pages([
      _root,
      GlassPage<void>(key: const ValueKey('detail'), child: _page('One')),
    ]);
    addTearDown(pages.dispose);
    await tester.pumpWidget(_app(pages));
    await tester.settleMotion();
    final route = _routeOf(tester, find.text('One'));
    pages.value = [
      _root,
      GlassPage<void>(key: const ValueKey('detail'), child: _page('Two')),
    ];
    await tester.pump();
    expect(find.text('One'), findsNothing);
    expect(find.text('Two'), findsOneWidget);
    expect(_routeOf(tester, find.text('Two')), same(route));
  });

  testWidgets("a new page's dimming color reaches the zoom's dim, its new "
      'title does not reach the route', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final link = MotionSource();
    final root = GlassPage<void>(
      key: const ValueKey('root'),
      child: Center(
        child: GlassZoomSource(
          source: link,
          child: const SizedBox(width: 160, height: 100),
        ),
      ),
    );
    GlassPage<void> detail(String title, Color dim) => GlassPage<void>(
      key: const ValueKey('detail'),
      title: title,
      source: link,
      zoomDimmingColor: dim,
      child: _page('Detail'),
    );
    final pages = _Pages([root]);
    addTearDown(pages.dispose);
    await tester.pumpWidget(_app(pages));
    pages.value = [root, detail('First', const Color(0x4000FF00))];
    for (var i = 0; i < 10; i++) {
      await tester.pump(glassPumpStep);
    }
    const dim = Color(0x40FF0000);
    pages.value = [root, detail('Second', dim)];
    await tester.pump();
    expect(find.byType(Navigator), dimsThePageBelow(dim));
    expect(_routeOf(tester, find.byKey(_detail)).title, 'First');
  });

  testWidgets('a page that does not request focus leaves it where it was', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final node = FocusNode(debugLabel: 'root');
    addTearDown(node.dispose);
    final root = GlassPage<void>(
      key: const ValueKey('root'),
      child: Focus(focusNode: node, child: const SizedBox.expand()),
    );
    final pages = _Pages([root]);
    addTearDown(pages.dispose);
    await tester.pumpWidget(_app(pages));
    node.requestFocus();
    await tester.pump();
    expect(node.hasPrimaryFocus, isTrue);
    pages.value = [
      root,
      GlassPage<void>(
        key: const ValueKey('detail'),
        requestFocus: false,
        child: _page('Detail'),
      ),
    ];
    await tester.settleMotion();
    expect(find.byKey(_detail), findsOneWidget);
    expect(node.hasPrimaryFocus, isTrue);
  });

  testWidgets('a page that stops traversal at its edges keeps Tab on its '
      'last focusable widget', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final first = FocusNode(debugLabel: 'first');
    final last = FocusNode(debugLabel: 'last');
    addTearDown(first.dispose);
    addTearDown(last.dispose);
    final pages = _Pages([
      _root,
      GlassPage<void>(
        key: const ValueKey('detail'),
        traversalEdgeBehavior: TraversalEdgeBehavior.stop,
        child: Column(
          children: [
            Focus(
              focusNode: first,
              child: const SizedBox(width: 10, height: 10),
            ),
            Focus(
              focusNode: last,
              child: const SizedBox(width: 10, height: 10),
            ),
          ],
        ),
      ),
    ]);
    addTearDown(pages.dispose);
    await tester.pumpWidget(_app(pages));
    await tester.settleMotion();
    last.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(last.hasPrimaryFocus, isTrue);
    expect(first.hasFocus, isFalse);
  });

  testWidgets('state under a page with a restoration id is restored', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final pages = _Pages([
      _root,
      const GlassPage<void>(
        key: ValueKey('detail'),
        restorationId: 'detail',
        child: _Counter(),
      ),
    ]);
    addTearDown(pages.dispose);
    await tester.pumpWidget(_app(pages));
    await tester.settleMotion();
    await tester.tap(find.byType(_Counter));
    await tester.tap(find.byType(_Counter));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    await tester.restartAndRestore();
    await tester.settleMotion();
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets("a page wrap above a navigator wraps each page's child, "
      'and a page under none is shown as it is', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final pages = _Pages([
      _root,
      GlassPage<void>(
        key: const ValueKey('detail'),
        name: 'detail',
        child: _page('Detail'),
      ),
    ]);
    addTearDown(pages.dispose);
    await tester.pumpWidget(
      _app(
        pages,
        wrap: (context, page, child) =>
            KeyedSubtree(key: ValueKey('wrapped ${page.name}'), child: child),
      ),
    );
    await tester.settleMotion();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('wrapped detail')),
        matching: find.byKey(_detail),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(pages));
    await tester.settleMotion();
    expect(find.byKey(_detail), findsOneWidget);
    expect(find.byKey(const ValueKey('wrapped detail')), findsNothing);
  });
}

class const _Counter() extends StatefulWidget {
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState() extends State<_Counter> with RestorationMixin {
  final _count = RestorableInt(0);

  @override
  String get restorationId => 'counter';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) =>
      registerForRestoration(_count, 'count');

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => setState(() => _count.value++),
    child: Center(child: Text('${_count.value}')),
  );
}
