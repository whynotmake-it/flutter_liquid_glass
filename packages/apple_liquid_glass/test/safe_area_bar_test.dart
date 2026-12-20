import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/windows.dart';

Widget _app(Widget child, {TextScaler textScaler = TextScaler.noScaling}) =>
    MediaQuery(
      data: MediaQueryData(
        size: const Size(402, 874),
        devicePixelRatio: 3,
        padding: const EdgeInsets.only(top: 62, bottom: 34),
        textScaler: textScaler,
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(child: child),
      ),
    );

PreferredSizeWidget _bar(double height) => PreferredSize(
  preferredSize: Size.fromHeight(height),
  child: SizedBox(height: height),
);

const _filters = Key('filters');

Widget _filterBar({VoidCallback? onTap}) => GestureDetector(
  key: _filters,
  onTap: onTap,
  child: const Padding(
    padding: EdgeInsets.symmetric(vertical: 10),
    child: Text('Filters'),
  ),
);

Widget _rows(ScrollController controller) => ListView(
  controller: controller,
  children: [
    for (var i = 0; i < 40; i++) SizedBox(height: 50, child: Text('Row $i')),
  ],
);

List<GlassScrollEdgeDetails> _edges(WidgetTester tester) => [
  for (final band in tester.widgetList<ScrollEdgeBand>(
    find.byType(ScrollEdgeBand),
  ))
    band.details,
];

GlassScrollEdgeDetails _edge(WidgetTester tester, AxisDirection edge) =>
    _edges(tester).firstWhere((details) => details.edge == edge);

void main() {
  testWidgets('a bar under the navigation bar stands at its far edge; the '
      'content starts under it and the hard band reaches past it', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Widget page({required bool bar}) => _app(
      GlassPageScaffold(
        navigationBar: const GlassNavigationBar(title: Text('Mail')),
        child: bar
            ? GlassSafeAreaBar(
                edge: AxisDirection.up,
                bar: _filterBar(),
                child: GlassContentScroll(child: _rows(controller)),
              )
            : GlassContentScroll(child: _rows(controller)),
      ),
    );
    await tester.pumpWidget(page(bar: false));
    final plain = _edge(tester, AxisDirection.up);
    final line = tester.getTopLeft(find.text('Row 0')).dy;
    await tester.pumpWidget(page(bar: true));
    final bar = tester.getRect(find.byKey(_filters));
    expect(bar.top, line);
    expect(bar.width, 402);
    expect(tester.getTopLeft(find.text('Row 0')).dy, bar.bottom);
    final top = _edge(tester, AxisDirection.up);
    expect(top.hard, plain.hard);
    expect(top.hard, isTrue);
    expect(top.extent, plain.extent + bar.height);
  });

  testWidgets('a bar above a toolbar keeps the content clear of it and the '
      'bottom band reaches its top', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: _bar(54),
          toolbar: _bar(48),
          child: GlassSafeAreaBar(
            edge: AxisDirection.down,
            bar: _filterBar(),
            child: GlassContentScroll(child: _rows(controller)),
          ),
        ),
      ),
    );
    final bar = tester.getRect(find.byKey(_filters));
    expect(bar.bottom, 874 - 34 - 48);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    expect(tester.getBottomLeft(find.text('Row 39')).dy, bar.top);
    expect(_edge(tester, AxisDirection.down).extent, 34 + 48 + bar.height);
  });

  testWidgets('the bar is as tall as it lays out: a larger text size moves '
      'the content and the band in the same frame', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Widget page(double scale) => _app(
      GlassPageScaffold(
        navigationBar: _bar(54),
        child: GlassSafeAreaBar(
          edge: AxisDirection.up,
          bar: _filterBar(),
          child: GlassContentScroll(child: _rows(controller)),
        ),
      ),
      textScaler: TextScaler.linear(scale),
    );
    await tester.pumpWidget(page(1));
    final small = tester.getRect(find.byKey(_filters));
    await tester.pumpWidget(page(2));
    final large = tester.getRect(find.byKey(_filters));
    expect(large.height, greaterThan(small.height));
    expect(tester.getTopLeft(find.text('Row 0')).dy, large.bottom);
    expect(_edge(tester, AxisDirection.up).extent, 62 + 54 + large.height);
  });

  testWidgets('a plain section header pins under the bar', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: _bar(54),
          child: GlassSafeAreaBar(
            edge: AxisDirection.up,
            bar: _filterBar(),
            child: GlassContentScroll(
              child: Builder(
                builder: (context) => CustomScrollView(
                  controller: controller,
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.only(
                        top: MediaQuery.paddingOf(context).top,
                      ),
                    ),
                    GlassSliverListSection(
                      layout: GlassListLayout.plain,
                      header: const Text('A'),
                      itemCount: 30,
                      itemBuilder: (context, i) =>
                          GlassListRow(title: Text('Row $i')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final bar = tester.getRect(find.byKey(_filters));
    controller.jumpTo(200);
    await tester.pump();
    expect(tester.getTopLeft(find.text('A')).dy - 4, bar.bottom);
    expect(_edge(tester, AxisDirection.up).reach!.value, greaterThan(0));
  });

  testWidgets('under a large title the bar rides the bar line up as the '
      'title scrolls away, and the content stays under it', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: const GlassNavigationBar(largeTitle: Text('Big')),
          child: GlassSafeAreaBar(
            edge: AxisDirection.up,
            bar: _filterBar(),
            child: GlassContentScroll(child: _rows(controller)),
          ),
        ),
      ),
    );
    await tester.pump();
    final rest = tester.getTopLeft(find.byKey(_filters)).dy;
    final collapse = tester
        .widget<GlassNavigationBar>(find.byType(GlassNavigationBar))
        .scrolledUnderAfterOf(
          tester.element(find.byType(GlassNavigationBar)),
        );
    expect(collapse, greaterThan(0));
    for (final scrolled in [10.0, collapse - 5, collapse + 30]) {
      controller.jumpTo(scrolled);
      await tester.pump();
      final top = rest - (scrolled < collapse ? scrolled : collapse);
      expect(
        tester.getTopLeft(find.byKey(_filters)).dy,
        moreOrLessEquals(top),
        reason: 'scrolled $scrolled',
      );
      if (scrolled < collapse) {
        expect(
          tester.getTopLeft(find.text('Row 0')).dy,
          moreOrLessEquals(tester.getBottomLeft(find.byKey(_filters)).dy),
        );
      }
    }
  });

  testWidgets('a bar moved to the bottom edge stops riding the scroll', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final edge = ValueNotifier(AxisDirection.up);
    addTearDown(edge.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: const GlassNavigationBar(largeTitle: Text('Big')),
          child: ValueListenableBuilder(
            valueListenable: edge,
            builder: (context, edge, _) => GlassSafeAreaBar(
              edge: edge,
              bar: _filterBar(),
              child: GlassContentScroll(child: _rows(controller)),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    controller.jumpTo(10);
    await tester.pump();
    edge.value = AxisDirection.down;
    await tester.pump();
    final bottom = tester.getBottomLeft(find.byKey(_filters)).dy;
    controller.jumpTo(30);
    await tester.pump();
    expect(tester.getBottomLeft(find.byKey(_filters)).dy, bottom);
    controller.jumpTo(0);
    await tester.pump();
    expect(tester.getBottomLeft(find.byKey(_filters)).dy, bottom);
  });

  testWidgets('the bar takes touches over content scrolled under it and '
      'reads before the content', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final semantics = tester.ensureSemantics();
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var taps = 0;
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: _bar(54),
          child: GlassSafeAreaBar(
            edge: AxisDirection.up,
            bar: _filterBar(onTap: () => taps++),
            child: GlassContentScroll(child: _rows(controller)),
          ),
        ),
      ),
    );
    controller.jumpTo(300);
    await tester.pump();
    await tester.tap(find.byKey(_filters));
    expect(taps, 1);
    final order = [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        node.label,
    ];
    final filters = order.indexOf('Filters');
    expect(filters, isNot(-1));
    expect(
      order.indexWhere((label) => label.startsWith('Row ')),
      greaterThan(filters),
    );
    semantics.dispose();
  });

  testWidgets('outside a page the bar stands at the media query padding and '
      'the content keeps clear of it', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassSafeAreaBar(
          edge: AxisDirection.up,
          bar: _filterBar(),
          child: GlassContentScroll(child: _rows(controller)),
        ),
      ),
    );
    final bar = tester.getRect(find.byKey(_filters));
    expect(bar.top, 62);
    expect(tester.getTopLeft(find.text('Row 0')).dy, bar.bottom);
    final top = _edge(tester, AxisDirection.up);
    expect(top.extent, 62 + bar.height);
    expect(top.hard, isFalse);
  });
}
