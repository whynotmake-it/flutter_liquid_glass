import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/liquid/scroll_edge.dart';
import 'package:apple_liquid_glass/src/surfaces/scroll_edge.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/navigation_bar_search.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/navigation_bar_supplements.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget child, {
  GlassRenderer renderer = const FlatGlassRenderer(),
  bool reduceTransparency = false,
}) => MediaQuery(
  data: MediaQueryData(
    size: GlassTestWindows.iPhone.size,
    devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
    padding: GlassTestWindows.iPhone.padding,
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassScope(
      renderer: renderer,
      child: GlassTraitsOverride(
        data: GlassTraitsOverrideData(
          reduceTransparency: reduceTransparency,
        ),
        child: child,
      ),
    ),
  ),
);

PreferredSizeWidget _bar(double height) => PreferredSize(
  preferredSize: Size.fromHeight(height),
  child: SizedBox(height: height),
);

Widget _page({
  GlassScrollEdgeEffects edgeEffects = const GlassScrollEdgeEffects(),
  ScrollController? controller,
  bool reverse = false,
}) => GlassPageScaffold(
  navigationBar: _bar(54),
  toolbar: _bar(48),
  child: GlassContentScroll(
    edgeEffects: edgeEffects,
    child: ListView(
      controller: controller,
      reverse: reverse,
      children: [
        for (var i = 0; i < 40; i++)
          SizedBox(height: 50, child: Text('Row $i')),
      ],
    ),
  ),
);

// An app's own bar: 40 points tall to Flutter's slots, [extent] to a page.
class const _ScaffoldBar(
  final GlassBarEdge _edge, {
  required final double extent,
  final double after = 0,
}) extends StatelessWidget implements GlassScaffoldBar {
  this;

  @override
  GlassBarEdge get edge => _edge;

  @override
  Size get preferredSize => const Size.fromHeight(40);

  @override
  double extentOf(BuildContext context) => extent;

  @override
  double scrolledUnderAfterOf(BuildContext context) => after;

  @override
  Widget build(BuildContext context) => SizedBox(height: extent);
}

Widget _rows(ScrollController controller) => GlassContentScroll(
  child: ListView(
    controller: controller,
    children: [
      for (var i = 0; i < 40; i++) SizedBox(height: 50, child: Text('Row $i')),
    ],
  ),
);

List<GlassScrollEdgeDetails> _edges(WidgetTester tester) => [
  for (final edge in tester.widgetList<ScrollEdgeBand>(
    find.byType(ScrollEdgeBand),
  ))
    edge.details,
];

void main() {
  testWidgets('the content starts under the navigation bar and scrolls '
      'clear of the toolbar', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(_page(controller: controller)));
    expect(tester.getTopLeft(find.text('Row 0')).dy, 62 + 54);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    expect(tester.getBottomLeft(find.text('Row 39')).dy, 874 - 34 - 48);
  });

  testWidgets('a scaffold bar of its own pads the page by its extent, not '
      'its preferred size, and its edge shows once the content scrolls past '
      'what the bar scrolls away', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: const _ScaffoldBar(
            GlassBarEdge.navigation,
            extent: 80,
            after: 30,
          ),
          toolbar: const _ScaffoldBar(GlassBarEdge.plain, extent: 50),
          child: _rows(controller),
        ),
      ),
    );
    await tester.pump();
    expect(tester.getTopLeft(find.text('Row 0')).dy, 62 + 80);
    final edges = _edges(tester);
    final top = edges.firstWhere((edge) => edge.edge == AxisDirection.up);
    final bottom = edges.firstWhere((edge) => edge.edge == AxisDirection.down);
    expect(top.hard, isTrue);
    expect(top.extent, 62 + 80 - 30);
    expect(bottom.hard, isFalse);
    expect(bottom.extent, 34 + 50);
    controller.jumpTo(20);
    await tester.pump();
    expect(top.presence.value, 0);
    controller.jumpTo(60);
    await tester.pump();
    expect(top.presence.value, 1);
  });

  testWidgets("a floating scaffold bar of its own stands at the page's "
      'bottom edge and pads the page by its own extent', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          toolbar: const _ScaffoldBar(
            GlassBarEdge.floating,
            extent: 100,
          ),
          child: _rows(controller),
        ),
      ),
    );
    await tester.pump();
    expect(tester.getBottomLeft(find.byType(_ScaffoldBar)).dy, 874);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    expect(tester.getBottomLeft(find.text('Row 39')).dy, 874 - 100);
  });

  testWidgets('the field a container gives its pages stacks under a '
      'navigation bar with none of its own, and the page starts under it', (
    tester,
  ) async {
    // A guard: its red is the bar not reading the supplement.
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    const field = SizedBox(key: ValueKey('field'), height: 36);
    await tester.pumpWidget(
      _app(
        GlassSearchSupplement(
          field: field,
          child: GlassPageScaffold(
            navigationBar: const GlassNavigationBar(title: Text('Inbox')),
            child: _rows(controller),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('field')), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Row 0')).dy,
      62 + 54 + StackedSearchMetrics.addedHeight,
    );
    final bar = tester.widget<GlassNavigationBar>(
      find.byType(GlassNavigationBar),
    );
    expect(bar.preferredSize.height, 54);
    expect(
      bar.scrolledUnderAfterOf(tester.element(find.byType(GlassNavigationBar))),
      StackedSearchMetrics.addedHeight,
    );
  });

  testWidgets('an edge effect fades in once content lies under its bar and '
      'out when it leaves', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(_page()));
    await tester.pump();
    final edges = _edges(tester);
    expect(edges, hasLength(2));
    final top = edges.firstWhere((edge) => edge.edge == AxisDirection.up);
    final bottom = edges.firstWhere((edge) => edge.edge == AxisDirection.down);
    expect(top.extent, 62 + 54);
    expect(top.hard, isFalse);
    expect(bottom.extent, 34 + 48);
    expect(top.presence.value, 0);
    expect(bottom.presence.value, 1);
    await tester.drag(find.byType(ListView), const Offset(0, -100));
    await tester.settleMotion();
    expect(top.presence.value, 1);
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.settleMotion();
    expect(top.presence.value, 0);
  });

  testWidgets('an edge effect on its way out finishes its fade when the '
      'content comes to rest and its view grows', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final foot = ValueNotifier(200.0);
    addTearDown(foot.dispose);
    await tester.pumpWidget(
      _app(
        ValueListenableBuilder(
          valueListenable: foot,
          builder: (context, foot, page) => Padding(
            padding: EdgeInsets.only(bottom: foot),
            child: page,
          ),
          child: _page(),
        ),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -100));
    await tester.settleMotion();
    final top = _edges(tester).firstWhere((e) => e.edge == AxisDirection.up);
    expect(top.presence.value, 1);
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position
        .animateTo(
          0,
          duration: const Duration(milliseconds: 48),
          curve: Curves.linear,
        )
        .ignore();
    while (position.pixels > 0 || position.isScrollingNotifier.value) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    foot.value = 0;
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(top.presence.value, inExclusiveRange(0, 1));
    }
    await tester.settleMotion();
    expect(top.presence.value, 0);
  });

  testWidgets('a soft band reaches softReach past its bar, and covers the '
      'bar alone under Reduce Transparency', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const soft = GlassScrollEdgeEffects(
      top: GlassScrollEdgeEffect.soft,
      bottom: GlassScrollEdgeEffect.soft,
    );
    double topBand() {
      final band = tester
          .widgetList<ScrollEdgeBand>(find.byType(ScrollEdgeBand))
          .firstWhere((band) => band.details.edge == AxisDirection.up);
      return tester.getSize(find.byWidget(band.paint)).height;
    }

    await tester.pumpWidget(_app(_page(edgeEffects: soft)));
    await tester.pump();
    expect(topBand(), 62 + 54 + ScrollEdgeBand.softReach);
    await tester.pumpWidget(
      _app(_page(edgeEffects: soft), reduceTransparency: true),
    );
    await tester.pump();
    expect(topBand(), 62 + 54);
  });

  testWidgets('a list that grows from the bottom shows the top edge for the '
      'content above it and the bottom edge for the content below it', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(_page(reverse: true)));
    await tester.pump();
    final edges = _edges(tester);
    final top = edges.firstWhere((edge) => edge.edge == AxisDirection.up);
    final bottom = edges.firstWhere((edge) => edge.edge == AxisDirection.down);
    expect(top.presence.value, 1);
    expect(bottom.presence.value, 0);
    await tester.drag(find.byType(ListView), const Offset(0, 100));
    await tester.settleMotion();
    expect(bottom.presence.value, 1);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.settleMotion();
    expect(bottom.presence.value, 0);
    expect(top.presence.value, 1);
  });

  testWidgets('under Reduce Motion from the tree an edge switches in the '
      'frame content reaches its bar', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      MotionTraitsOverride(
        reduceMotion: true,
        child: _app(_page()),
      ),
    );
    await tester.pump();
    final top = _edges(
      tester,
    ).firstWhere((edge) => edge.edge == AxisDirection.up);
    expect(top.presence.value, 0);
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await finger.moveBy(const Offset(0, -40));
    await finger.moveBy(const Offset(0, -60));
    await tester.pump(glassPumpStep);
    expect(top.presence.value, 1);
    await finger.up();
  });

  testWidgets('a hidden edge draws nothing', (tester) async {
    await tester.pumpWidget(
      _app(
        _page(
          edgeEffects: const GlassScrollEdgeEffects(
            bottom: GlassScrollEdgeEffect.hidden,
          ),
        ),
      ),
    );
    expect(_edges(tester).map((edge) => edge.edge), [AxisDirection.up]);
  });

  testWidgets('liquid glass blurs under the edge; flat and Reduce '
      'Transparency only dissolve', (tester) async {
    bool blurs() {
      final blurred = find.byType(ScrollEdge).evaluate().length;
      final flat = find.byType(FlatScrollEdge).evaluate().length;
      expect(blurred + flat, greaterThan(0));
      return blurred > 0 && flat == 0;
    }

    await tester.pumpWidget(_app(_page()));
    expect(blurs(), isFalse);
    await tester.pumpWidget(
      _app(_page(), renderer: const LiquidGlassRenderer()),
    );
    expect(blurs(), isTrue);
    await tester.pumpWidget(
      _app(
        _page(),
        renderer: const LiquidGlassRenderer(),
        reduceTransparency: true,
      ),
    );
    expect(blurs(), isFalse);
  });

  testWidgets('a tap on the status bar scrolls the content to its start', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(_page(controller: controller)));
    await tester.pump();
    controller.jumpTo(600);
    await tester.pump();
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.statusBar.name,
      SystemChannels.statusBar.codec.encodeMethodCall(
        const MethodCall('handleScrollToTop'),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
  });

  testWidgets('a tap on the status bar scrolls a list that grows from the '
      'bottom to its top end', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(_page(controller: controller, reverse: true)));
    await tester.pump();
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.statusBar.name,
      SystemChannels.statusBar.codec.encodeMethodCall(
        const MethodCall('handleScrollToTop'),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(controller.offset, controller.position.maxScrollExtent);
  });

  testWidgets('a scroll view with a start of its own takes the status '
      "bar's tap", (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var starts = 0;
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: _bar(54),
          child: GlassContentScroll(
            onScrollToTop: () => starts++,
            child: ListView(
              controller: controller,
              children: [
                for (var i = 0; i < 40; i++) const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    controller.jumpTo(600);
    await tester.pump();
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.statusBar.name,
      SystemChannels.statusBar.codec.encodeMethodCall(
        const MethodCall('handleScrollToTop'),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(starts, 1);
    expect(controller.offset, 600);
  });

  testWidgets('the bars follow the scroll view shown last', (tester) async {
    final first = ScrollController();
    final second = ScrollController();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    Widget page(int shown) => _app(
      GlassPageScaffold(
        navigationBar: _bar(54),
        child: IndexedStack(
          index: shown,
          children: [
            for (final controller in [first, second])
              TickerMode(
                enabled: controller == (shown == 0 ? first : second),
                child: GlassContentScroll(
                  child: ListView(
                    controller: controller,
                    children: [
                      for (var i = 0; i < 40; i++) const SizedBox(height: 50),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(page(0));
    await tester.pump();
    await tester.pumpWidget(page(1));
    await tester.pump();
    second.jumpTo(300);
    await tester.pump();
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.statusBar.name,
      SystemChannels.statusBar.codec.encodeMethodCall(
        const MethodCall('handleScrollToTop'),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(second.offset, 0);
  });

  testWidgets('a plain section header pins at the bar, grows the bar band '
      'by its height, and its section pushes it out, fading, until the next '
      'header reaches the bar', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: _bar(54),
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
                  for (final name in ['A', 'B', 'C'])
                    GlassSliverListSection(
                      layout: GlassListLayout.plain,
                      header: Text(name),
                      itemCount: 20,
                      itemBuilder: (context, i) =>
                          GlassListRow(title: Text('$name $i')),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    const line = 62.0 + 54;
    double header(String name) => tester.getTopLeft(find.text(name)).dy - 4;
    double reach() => _edges(
      tester,
    ).firstWhere((edge) => edge.edge == AxisDirection.up).reach!.value;
    final height = tester
        .getSize(
          find
              .ancestor(of: find.text('A'), matching: find.byType(Padding))
              .first,
        )
        .height;
    expect(header('A'), line + 22);
    expect(reach(), 0);

    controller.jumpTo(100);
    await tester.pump();
    expect(header('A'), line);
    expect(reach(), height);
    expect(
      find.byType(FlatScrollEdge).first,
      paints..rect(rect: Rect.fromLTWH(0, 0, 402, line + 40 + height)),
      reason: 'the soft band, 40 past the bar, grows by the header',
    );

    controller.jumpTo(1000);
    await tester.pump();
    final bAtRest = header('B') + 1000;
    controller.jumpTo(bAtRest - line - (height + 22 - 10));
    await tester.pump();
    expect(header('A'), moreOrLessEquals(line - 10));
    expect(header('A') + height, moreOrLessEquals(header('B') - 22));
    expect(
      tester.layers.whereType<OpacityLayer>().map((layer) => layer.alpha),
      contains(Color.getAlphaFromOpacity(1 - 10 / height)),
    );
    expect(reach(), height);

    controller.jumpTo(bAtRest - line);
    await tester.pump();
    expect(header('B'), moreOrLessEquals(line));
    expect(reach(), 0, reason: 'a header touching the bar is not pinned');

    controller.jumpTo(bAtRest - line + 1);
    await tester.pump();
    expect(header('B'), moreOrLessEquals(line));
    expect(reach(), height);
  });

  testWidgets('under a large title a plain header pins at the bar as its '
      'far edge rises with the title scrolling away', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: const GlassNavigationBar(largeTitle: Text('Big')),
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
    );
    await tester.pump();
    double header() => tester.getTopLeft(find.text('A')).dy - 4;
    final rest = header();
    final collapse = rest - 22 - (62 + 54);
    expect(collapse, greaterThan(0));
    for (final scrolled in [10.0, 30.0, collapse + 10, collapse + 40]) {
      controller.jumpTo(scrolled);
      await tester.pump();
      final line = 62 + 54 + collapse - math.min(scrolled, collapse);
      expect(
        header(),
        moreOrLessEquals(math.max(rest - scrolled, line)),
        reason: 'scrolled $scrolled',
      );
    }
  });
}
