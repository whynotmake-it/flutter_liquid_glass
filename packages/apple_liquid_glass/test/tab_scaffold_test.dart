import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/windows.dart';

Widget _app(Widget child) => MediaQuery(
  data: const MediaQueryData(
    size: Size(402, 874),
    devicePixelRatio: 3,
    padding: EdgeInsets.only(top: 62, bottom: 34),
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(child: child),
  ),
);

class const _Counter(final String name) extends StatefulWidget {
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState() extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => taps++),
    child: Text('${widget.name} $taps'),
  );
}

class const _Shell({required final List<int> built}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    tabs: [
      for (final (i, name) in [(0, 'One'), (1, 'Two')])
        GlassTab(
          id: name,
          icon: const SizedBox.square(dimension: 24),
          label: Text(name),
          builder: (context) {
            built.add(i);
            return GlassPageScaffold(
              navigationBar: GlassNavigationBar(title: Text('Page $i')),
              child: GlassContentScroll(
                child: ListView(
                  children: [
                    _Counter('Tab $i'),
                    for (var r = 0; r < 40; r++)
                      SizedBox(key: ValueKey('$i.$r'), height: 50),
                  ],
                ),
              ),
            );
          },
        ),
    ],
  );
}

// One tab without bars, one with a navigation bar and a toolbar.
class const _Bare() extends StatefulWidget {
  @override
  State<_Bare> createState() => _BareState();
}

class _BareState() extends State<_Bare> {
  final controller = GlassTabController(initialTab: 'barred');

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    controller: controller,
    tabs: [
      GlassTab(
        id: 'bare',
        icon: const SizedBox.square(dimension: 24),
        label: const Text('Bare'),
        builder: (context) => const SizedBox.expand(),
      ),
      GlassTab(
        id: 'barred',
        icon: const SizedBox.square(dimension: 24),
        label: const Text('Barred'),
        builder: (context) => GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Barred'),
            trailing: [
              GlassBarItem(label: const Text('Edit'), onPressed: () {}),
            ],
          ),
          toolbar: GlassToolbar(
            items: [
              GlassBarItem(label: const Text('Share'), onPressed: () {}),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    ],
  );
}

// What a tab's page keeps: a count, a scroll and the focus scope its tab
// stands in, by the tab's name.
class _Kept() {
  final scrolls = <String, ScrollController>{};
  final scopes = <String, FocusNode>{};
}

class const _Probe(final String name, final _Kept kept) extends StatefulWidget {
  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState() extends State<_Probe> {
  final scroll = ScrollController();
  int taps = 0;

  @override
  void initState() {
    super.initState();
    widget.kept.scrolls[widget.name] = scroll;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.kept.scopes[widget.name] = FocusScope.of(context).ancestors
        .firstWhere((node) => '${node.debugLabel}'.startsWith('GlassTabScaff'));
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    child: ListView(
      controller: scroll,
      children: [
        GestureDetector(
          onTap: () => setState(() => taps++),
          child: Text('${widget.name} $taps'),
        ),
        const SizedBox(height: 3000),
      ],
    ),
  );
}

// Tabs the app changes under a scaffold: [names] to tabs with an id of
// their name, or without one.
class const _Dynamic({
  required final List<String> names,
  required final GlassTabController controller,
  required final _Kept kept,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Column(
      textDirection: TextDirection.ltr,
      children: [
        Text('selected ${controller.selectedTab}'),
        Expanded(
          child: GlassTabScaffold(
            controller: controller,
            tabs: [
              for (final name in names)
                GlassTab(
                  id: name,
                  icon: const SizedBox.square(dimension: 24),
                  label: Text('Tab $name'),
                  builder: (context) => _Probe(name, kept),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

void main() {
  group('tabs the app changes', () {
    Future<void> show(
      WidgetTester tester,
      GlassTabController controller,
      _Kept kept,
      List<String> names,
    ) async {
      await tester.pumpWidget(
        _app(_Dynamic(names: names, controller: controller, kept: kept)),
      );
      await tester.settleMotion();
    }

    // The tabs a, b and c, each built, c selected with a count of 1, a scroll
    // of 100 and a page pushed on it.
    Future<(GlassTabController, _Kept)> built(WidgetTester tester) async {
      iPhoneWithoutSafeArea.apply(tester);
      final controller = GlassTabController();
      addTearDown(controller.dispose);
      final kept = _Kept();
      await show(tester, controller, kept, ['a', 'b', 'c']);
      controller.selectedTab = 'b';
      await tester.settleMotion();
      controller.selectedTab = 'c';
      await tester.settleMotion();
      await tester.tap(find.text('c 0'));
      await tester.pump();
      kept.scrolls['c']!.jumpTo(100);
      controller.push('c', const GlassPage(child: Text('c page')));
      await tester.settleMotion();
      return (controller, kept);
    }

    testWidgets('a tab keeps its state, pages, scroll and selection when a '
        'tab before it goes', (tester) async {
      final (controller, kept) = await built(tester);
      final scrollOfC = kept.scrolls['c']!;
      final scopeOfC = kept.scopes['c']!;
      await show(tester, controller, kept, ['b', 'c']);
      expect(controller.selectedTab, 'c');
      expect(find.text('selected c'), findsOneWidget);
      expect(kept.scrolls['c'], same(scrollOfC));
      expect(scrollOfC.offset, 100);
      expect(find.text('c 1', skipOffstage: false), findsOneWidget);
      expect(find.text('c page'), findsOneWidget);
      expect(controller.pagesOf('c'), hasLength(1));
      expect(controller.pagesOf('a'), isEmpty);
      expect(kept.scopes['c'], same(scopeOfC));
      scopeOfC.addListener(() {});
    });

    testWidgets('a tab keeps what it holds when the tabs are reordered', (
      tester,
    ) async {
      final (controller, kept) = await built(tester);
      final scrollOfC = kept.scrolls['c']!;
      await show(tester, controller, kept, ['c', 'a', 'b']);
      expect(controller.selectedTab, 'c');
      expect(kept.scrolls['c'], same(scrollOfC));
      expect(find.text('c 1', skipOffstage: false), findsOneWidget);
      expect(find.text('c page'), findsOneWidget);
      expect(controller.pagesOf('c'), hasLength(1));
      expect(controller.pagesOf('a'), isEmpty);
      expect(controller.pagesOf('b'), isEmpty);
    });

    testWidgets('a reorder or a removal of the tabs tells the listeners '
        'nothing', (tester) async {
      final (controller, kept) = await built(tester);
      controller.splitOf('a').primaryWidth = 200;
      controller.splitOf('c').primaryWidth = 300;
      var heard = 0;
      controller.addListener(() => heard++);
      await show(tester, controller, kept, ['c', 'a', 'b']);
      await tester.settleMotion();
      expect(controller.layoutState.lists, {
        'a': const GlassSplitViewState(primaryWidth: 200),
        'c': const GlassSplitViewState(primaryWidth: 300),
      });
      await show(tester, controller, kept, ['c', 'b']);
      await tester.settleMotion();
      expect(heard, 0);
      expect(controller.selectedTab, 'c');
      expect(controller.layoutState.lists, {
        'c': const GlassSplitViewState(primaryWidth: 300),
      });
    });

    testWidgets('the focus scope of a tab that goes is disposed with it', (
      tester,
    ) async {
      final (controller, kept) = await built(tester);
      final scopeOfB = kept.scopes['b']!;
      await show(tester, controller, kept, ['a', 'c']);
      expect(controller.selectedTab, 'c');
      expect(() => scopeOfB.addListener(() {}), throwsFlutterError);
      expect(() => kept.scopes['c']!.addListener(() {}), returnsNormally);
    });

    testWidgets('a selection the scaffold does not have shows its first tab '
        'and stays as it is; a tap on that tab selects it, once, popping '
        'nothing', (tester) async {
      iPhoneWithoutSafeArea.apply(tester);
      final controller = GlassTabController(initialTab: 'gone')
        ..push('a', const GlassPage(child: Text('a page')));
      addTearDown(controller.dispose);
      final kept = _Kept();
      await show(tester, controller, kept, ['a', 'b']);
      expect(controller.selectedTab, 'gone');
      expect(find.text('selected gone'), findsOneWidget);
      expect(find.text('a page'), findsOneWidget);
      var heard = 0;
      controller.addListener(() => heard++);
      await tester.tap(find.text('Tab a').first);
      await tester.settleMotion();
      expect(controller.selectedTab, 'a');
      expect(heard, 1);
      expect(controller.pagesOf('a'), hasLength(1));
      expect(find.text('a page'), findsOneWidget);
      await tester.tap(find.text('Tab a').first);
      await tester.settleMotion();
      expect(controller.pagesOf('a'), isEmpty, reason: 'a reselect pops');
    });
  });

  testWidgets('the bar stands 21 points from the bottom and a tab is built '
      'when first selected', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final built = <int>[];
    await tester.pumpWidget(_app(_Shell(built: built)));
    expect(built, [0]);
    final bar = tester.getRect(find.byType(RawGlassSelector));
    expect(bar.bottom, 874 - 21);
    expect(bar.center.dx, 201);
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(built.toSet(), {0, 1});
    expect(find.text('Page 1'), findsOneWidget);
    expect(find.text('Page 0'), findsNothing);
  });

  testWidgets('a tab without bars shows none of the tab it left, and the '
      'bars come back with their tab', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      const GlassTestApp(
        home: _Bare(),
      ),
    );
    await tester.settleMotion();
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    await tester.tap(find.text('Bare'));
    await tester.settleMotion();
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Share'), findsNothing);
    await tester.tap(find.text('Barred'));
    await tester.settleMotion();
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
  });

  testWidgets('a tab left keeps its state', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final built = <int>[];
    await tester.pumpWidget(_app(_Shell(built: built)));
    await tester.tap(find.text('Tab 0 0'));
    await tester.pump();
    expect(find.text('Tab 0 1'), findsOneWidget);
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('One'));
    await tester.pumpAndSettle();
    expect(find.text('Tab 0 1'), findsOneWidget);
  });

  testWidgets('a page in a tab scrolls clear of the bar and draws no edge '
      'effect under it', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final built = <int>[];
    await tester.pumpWidget(_app(_Shell(built: built)));
    await tester.pump();
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    for (var i = 0; i < 3; i++) {
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
    }
    expect(
      tester.getBottomLeft(find.byKey(const ValueKey('0.39'))).dy,
      874 - 21 - 62,
    );
    final edges = tester
        .widgetList<ScrollEdgeBand>(find.byType(ScrollEdgeBand))
        .map((edge) => edge.details.edge);
    expect(edges, isNot(contains(AxisDirection.down)));
  });

  testWidgets('a page that hides the tab bar fades it away while it shows, '
      'so its toolbar takes the taps; a page pushed on it and another tab '
      'bring the bar back', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final tabs = GlassTabController();
    addTearDown(tabs.dispose);
    var shared = 0;
    var hides = true;
    late StateSetter rebuild;
    await tester.pumpWidget(
      GlassTestApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return GlassTabScaffold(
              controller: tabs,
              tabs: [
                GlassTab(
                  id: 'one',
                  icon: const SizedBox.square(dimension: 24),
                  label: const Text('One'),
                  builder: (context) => GlassPageScaffold(
                    hidesTabBar: hides,
                    toolbar: GlassToolbar(
                      items: [
                        GlassBarItem(
                          label: const Text('Share'),
                          onPressed: () => shared++,
                        ),
                      ],
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
                GlassTab(
                  id: 'two',
                  icon: const SizedBox.square(dimension: 24),
                  label: const Text('Two'),
                  builder: (context) => const SizedBox.expand(),
                ),
              ],
            );
          },
        ),
      ),
    );
    await tester.settleMotion();
    final bar = find.text('One');
    expect(bar.hitTestable(), findsNothing, reason: 'the bar faded away');
    await tester.tap(find.text('Share'));
    await tester.pump();
    expect(shared, 1);

    tabs.push('one', const GlassPage(child: SizedBox.expand()));
    await tester.settleMotion();
    expect(bar.hitTestable(), findsOneWidget, reason: 'the page above shows');
    tabs.pop('one');
    await tester.settleMotion();
    expect(bar.hitTestable(), findsNothing);

    tabs.selectedTab = 'two';
    await tester.settleMotion();
    expect(bar.hitTestable(), findsOneWidget, reason: 'another tab shows');
    tabs.selectedTab = 'one';
    await tester.settleMotion();
    expect(bar.hitTestable(), findsNothing);

    rebuild(() => hides = false);
    await tester.settleMotion();
    expect(bar.hitTestable(), findsOneWidget);
  });

  testWidgets('a shown page that starts hiding the tab bar fades it in '
      'place on a 0.3 s spring and takes its room back on the same curve '
      '(UIKit, iOS 27.2 simulator)', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    var hides = false;
    late StateSetter rebuild;
    var padding = -1.0;
    await tester.pumpWidget(
      GlassTestApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return GlassTabScaffold(
              tabs: [
                GlassTab(
                  id: 'one',
                  icon: const SizedBox.square(dimension: 24),
                  label: const Text('One'),
                  builder: (context) => GlassPageScaffold(
                    hidesTabBar: hides,
                    child: Builder(
                      builder: (context) {
                        padding = MediaQuery.paddingOf(context).bottom;
                        return const SizedBox.expand();
                      },
                    ),
                  ),
                ),
                GlassTab(
                  id: 'two',
                  icon: const SizedBox.square(dimension: 24),
                  label: const Text('Two'),
                  builder: (context) => const SizedBox.expand(),
                ),
              ],
            );
          },
        ),
      ),
    );
    await tester.settleMotion();
    final bar = find.text('One');
    final rest = tester.getRect(bar);
    expect(padding, 21 + 62);

    rebuild(() => hides = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getRect(bar), rest, reason: 'in place');
    expect(bar.hitTestable(), findsNothing);
    expect(padding, moreOrLessEquals(83 * 0.38, epsilon: 4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(padding, lessThan(2));

    rebuild(() => hides = false);
    await tester.settleMotion();
    expect(padding, 83);
    expect(bar.hitTestable(), findsOneWidget);
  });

  for (final pad in [false, true]) {
    testWidgets(
      'a scaffold pushed as a page gives the first page of a tab a '
      'back button to the page under it, '
      '${pad ? 'beside a detail on an iPad' : 'on a phone'}',
      (tester) async {
        if (pad) {
          GlassTestWindows.iPadPro11.apply(tester);
        } else {
          iPhoneWithoutSafeArea.apply(tester);
        }
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          GlassTestApp(
            home: Builder(
              builder: (context) => GlassPageScaffold(
                navigationBar: const GlassNavigationBar(title: Text('Outer')),
                child: GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    GlassPageRoute<void>(
                      builder: (context) => GlassTabScaffold(
                        tabs: [
                          for (final name in ['One', 'Two'])
                            GlassTab(
                              id: name,
                              icon: const SizedBox.square(dimension: 24),
                              label: Text(name),
                              builder: (context) => GlassPageScaffold(
                                navigationBar: GlassNavigationBar(
                                  title: Text('Inner $name'),
                                  previousPageTitle: 'Outer',
                                ),
                                child: const SizedBox.expand(),
                              ),
                              detailPlaceholderBuilder: name == 'One'
                                  ? (context) => const Text('Nothing open')
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  ),
                  child: const Center(child: Text('open')),
                ),
              ),
            ),
          ),
        );
        await tester.settleMotion();
        final back = find.semantics.byPredicate(
          (node) => node.flagsCollection.isButton && node.label == 'Outer',
        );
        Set<int> backs() => {for (final node in back.evaluate()) node.id};
        expect(backs(), isEmpty);
        await tester.tap(find.text('open'));
        await tester.settleMotion();
        expect(find.text('Inner One'), findsOneWidget);
        expect(backs(), hasLength(1));
        await tester.tap(find.text('Two'));
        await tester.settleMotion();
        expect(find.text('Inner Two'), findsOneWidget);
        expect(backs(), hasLength(1));
        tester.semantics.tap(back.first);
        await tester.settleMotion();
        expect(find.text('Inner Two'), findsNothing);
        expect(find.text('open'), findsOneWidget);
        semantics.dispose();
      },
    );
  }

  group('a floating tab bar', () {
    const icon = Key('action');
    List<GlassTabDestination> tabs(int count) => [
      for (var i = 0; i < count; i++)
        GlassTabDestination(
          icon: const SizedBox.square(dimension: 24),
          label: Text('Tab $i'),
        ),
    ];
    GlassTabBar bar(int count, {GlassTabBarAction? action}) => GlassTabBar(
      destinations: tabs(count),
      selectedIndex: 0,
      onDestinationSelected: (_) {},
      trailing: action,
    );
    Rect circle(WidgetTester tester) => tester.getRect(
      find.ancestor(
        of: find.byKey(icon),
        matching: find.byType(RawGlassButton),
      ),
    );

    testWidgets('gives its content the room under the bar and stands the bar '
        'where the scaffold does', (tester) async {
      iPhoneWithoutSafeArea.apply(tester);
      double? bottom;
      await tester.pumpWidget(
        _app(
          GlassFloatingTabBar(
            tabBar: bar(3),
            child: Builder(
              builder: (context) {
                bottom = MediaQuery.paddingOf(context).bottom;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      expect(bottom, 21 + 62);
      final rect = tester.getRect(find.byType(RawGlassSelector));
      expect(rect.bottom, 874 - 21);
      expect(rect.center.dx, 201);
      expect(rect.width, lessThan(402 - 42));
    });

    testWidgets("stands clear of Android's navigation, where the system "
        'takes the touches first, and gives the content room above it', (
      tester,
    ) async {
      iPhoneWithoutSafeArea.apply(tester);
      double? bottom;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(402, 874),
            devicePixelRatio: 3,
            padding: EdgeInsets.only(top: 24, bottom: 48),
            viewPadding: EdgeInsets.only(top: 24, bottom: 48),
            systemGestureInsets: EdgeInsets.only(bottom: 48),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: GlassTestScope(
              child: GlassFloatingTabBar(
                tabBar: bar(3),
                child: Builder(
                  builder: (context) {
                    bottom = MediaQuery.paddingOf(context).bottom;
                    return const SizedBox.expand();
                  },
                ),
              ),
            ),
          ),
        ),
      );
      expect(bottom, 48 + 62);
      expect(tester.getRect(find.byType(RawGlassSelector)).bottom, 874 - 48);
    });

    testWidgets('lays out wide on an iPhone in landscape: 44 tall, 20 above '
        'the bottom, at the middle, the content cleared by 64', (
      tester,
    ) async {
      GlassTestWindows.iPhoneLandscape.apply(tester);
      double? bottom;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(874, 402),
            devicePixelRatio: 3,
            padding: EdgeInsets.only(left: 62, right: 62, bottom: 20),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: GlassTestScope(
              child: GlassFloatingTabBar(
                tabBar: bar(4),
                child: Builder(
                  builder: (context) {
                    bottom = MediaQuery.paddingOf(context).bottom;
                    return const SizedBox.expand();
                  },
                ),
              ),
            ),
          ),
        ),
      );
      expect(bottom, 20 + 44);
      final rect = tester.getRect(find.byType(RawGlassSelector));
      expect(rect.height, 44);
      expect(rect.bottom, 402 - 20);
      expect(rect.center.dx, 437);
      expect(rect.width, lessThan(874 - 2 * 62 - 2 * 38));
    });

    testWidgets('lays a wide bar and its action circle out as one group 640 '
        'wide at the middle, the circle 44', (tester) async {
      GlassTestWindows.iPhoneLandscape.apply(tester);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(874, 402),
            devicePixelRatio: 3,
            padding: EdgeInsets.only(left: 62, right: 62, bottom: 20),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: GlassTestScope(
              child: GlassFloatingTabBar(
                tabBar: bar(
                  4,
                  action: GlassTabBarAction(
                    icon: const SizedBox.square(key: icon, dimension: 24),
                    semanticLabel: 'New',
                    onPressed: () {},
                  ),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      expect(circle(tester), const Rect.fromLTWH(713, 338, 44, 44));
      final tabs = tester.getRect(find.byType(RawGlassSelector));
      expect(tabs.left, 117);
      expect(tabs.right, 713 - 8);
      expect(tabs.height, 44);
    });

    testWidgets('puts an action circle at the trailing end and the bar at the '
        'leading one, on one glass group', (tester) async {
      iPhoneWithoutSafeArea.apply(tester);
      var pressed = 0;
      final action = GlassTabBarAction(
        icon: const SizedBox.square(key: icon, dimension: 24),
        semanticLabel: 'New',
        onPressed: () => pressed++,
      );
      for (final (count, direction) in [
        (2, TextDirection.ltr),
        (3, TextDirection.ltr),
        (3, TextDirection.rtl),
      ]) {
        await tester.pumpWidget(
          _app(
            Directionality(
              textDirection: direction,
              child: GlassFloatingTabBar(
                tabBar: bar(count, action: action),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
        final round = circle(tester);
        final tabs = tester.getRect(find.byType(RawGlassSelector));
        expect(round.size, const Size.square(62));
        expect(round.bottom, 874 - 21);
        expect(tabs.bottom, 874 - 21);
        if (direction == TextDirection.ltr) {
          expect(round.right, 402 - 21);
          expect(tabs.left, 21);
          if (count == 3) {
            expect(tabs.right, round.left - 8);
          } else {
            expect(tabs.right, lessThan(round.left - 8));
          }
        } else {
          expect(round.left, 21);
          expect(tabs.right, 402 - 21);
          expect(tabs.left, round.right + 8);
        }
        expect(
          find.ancestor(
            of: find.byType(RawGlassSelector),
            matching: find.byType(GlassGroup),
          ),
          findsOneWidget,
        );
        expect(
          find.ancestor(
            of: find.byKey(icon),
            matching: find.byType(GlassGroup),
          ),
          findsOneWidget,
        );
      }
      await tester.tap(find.byKey(icon));
      await tester.pump();
      expect(pressed, 1);
      expect(find.bySemanticsLabel('New'), findsOneWidget);
    });

    testWidgets('spans a phone wider than an iPhone, compact across, as '
        "UIKit's compact bar has no width limit", (tester) async {
      tester.view.physicalSize = const Size(600 * 3, 874 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(600, 874)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: GlassTestScope(
              child: GlassFloatingTabBar(
                tabBar: bar(
                  3,
                  action: GlassTabBarAction(
                    icon: const SizedBox.square(key: icon, dimension: 24),
                    semanticLabel: 'New',
                    onPressed: () {},
                  ),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      expect(circle(tester).right, 600 - 21);
      expect(tester.getRect(find.byType(RawGlassSelector)).left, 21);
    });
  });

  testWidgets("the scaffold's bar takes the app's focus node, states "
      'controller and accessory builder', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final focus = FocusNode(debugLabel: 'app bar');
    addTearDown(focus.dispose);
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    await tester.pumpWidget(
      _app(
        GlassTabScaffold(
          focusNode: focus,
          statesController: states,
          bottomAccessory: const Text('Playing'),
          accessoryBuilder: (context, details) => KeyedSubtree(
            key: const Key('app accessory'),
            child: details.child,
          ),
          tabs: [
            for (final name in ['One', 'Two'])
              GlassTab(
                id: name,
                icon: const SizedBox.square(dimension: 24),
                label: Text(name),
                builder: (context) => Center(child: Text('Page $name')),
              ),
          ],
        ),
      ),
    );
    await tester.settleMotion();
    expect(states.value, isEmpty);
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    focus.requestFocus();
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(focus.hasFocus, isTrue);
    expect(states.value, contains(WidgetState.focused));
    expect(
      find.descendant(
        of: find.byKey(const Key('app accessory')),
        matching: find.text('Playing'),
      ),
      findsOneWidget,
    );

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(201, 300));
    await mouse.moveTo(tester.getCenter(find.text('Two')));
    await tester.pump();
    expect(states.value, contains(WidgetState.hovered));
    await mouse.moveTo(const Offset(201, 300));
    await tester.pump();
    expect(states.value, isNot(contains(WidgetState.hovered)));
  });

  testWidgets(
    'tabs that go away while the focus is beside them leave a scaffold with '
    'no tab and no error',
    (
      tester,
    ) async {
      final tabs = ValueNotifier(['One', 'Two']);
      addTearDown(tabs.dispose);
      final beside = FocusNode();
      addTearDown(beside.dispose);
      await tester.pumpWidget(
        GlassTestApp(
          home: Focus(
            focusNode: beside,
            child: ValueListenableBuilder(
              valueListenable: tabs,
              builder: (context, names, _) => GlassTabScaffold(
                tabs: [
                  for (final name in names)
                    GlassTab(
                      id: name,
                      icon: const SizedBox.square(dimension: 24),
                      label: Text(name),
                      builder: (context) => Center(child: Text('Page $name')),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      beside.requestFocus();
      await tester.pump();
      expect(beside.hasPrimaryFocus, isTrue);
      tabs.value = [];
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      tabs.value = ['One'];
      await tester.pump();
      expect(find.text('Page One'), findsOneWidget);
    },
  );
}
