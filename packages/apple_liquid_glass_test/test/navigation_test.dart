import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/glass_failure.dart';

void _window(WidgetTester tester, Size size, {double top = 0}) {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.view.padding = FakeViewPadding(top: top * 2);
  addTearDown(tester.view.reset);
}

Widget _page(String name) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(title: Text(name)),
  child: ListView(children: [Text('$name page')]),
);

List<GlassTab> _tabs({
  bool list = false,
  String inbox = 'Inbox',
  VoidCallback? onReselected,
}) => [
  GlassTab(
    id: 'inbox',
    icon: const SizedBox.square(dimension: 24),
    label: Text(inbox),
    builder: (context) => _page(inbox),
    onReselected: onReselected,
    detailPlaceholderBuilder: list
        ? (context) => const Text('Nothing open')
        : null,
  ),
  GlassTab(
    id: 'drafts',
    icon: const SizedBox.square(dimension: 24),
    label: const Text('Drafts'),
    builder: (context) => _page('Drafts'),
  ),
  GlassTab(
    id: 'sent',
    icon: const SizedBox.square(dimension: 24),
    label: const Text('Sent'),
    builder: (context) => _page('Sent'),
  ),
];

bool _searchFocused(WidgetTester tester) => tester
    .widgetList<EditableText>(
      find.descendant(
        of: find.byType(GlassSearchField),
        matching: find.byType(EditableText),
      ),
    )
    .any((field) => field.focusNode.hasFocus);

// The tab sidebar over the content, hidden into its button, and a list
// tab's column beside its pages, whatever the window.
final _sidebarOver = GlassTabLayoutPolicy.custom(
  (environment, size) => const GlassTabLayout.sidebar(),
);

void main() {
  testWidgets('find.glassTab finds a tab bar tab by its title or id, not '
      'its title elsewhere, and selectGlassTab taps it', (tester) async {
    var tab = 0;
    await tester.pumpWidget(
      GlassTestApp(
        home: StatefulBuilder(
          builder: (context, set) => Column(
            children: [
              const Text('Inbox'),
              const Spacer(),
              GlassTabBar(
                selectedIndex: tab,
                onDestinationSelected: (index) => set(() => tab = index),
                destinations: const [
                  GlassTabDestination(
                    icon: SizedBox.square(dimension: 24),
                    label: Text('Inbox'),
                  ),
                  GlassTabDestination(
                    id: 'drafts',
                    icon: SizedBox.square(dimension: 24),
                    label: Text('Drafts'),
                  ),
                  GlassTabDestination(
                    icon: SizedBox.square(dimension: 24),
                    label: Text('Sent'),
                    semanticLabel: 'Sent mail',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Inbox'), findsNWidgets(2));
    expect(find.glassTab('Inbox'), findsOneWidget);
    expect(find.glassTab('drafts'), findsOneWidget);
    expect(find.glassTab('Drafts'), findsOneWidget);
    expect(find.glassTab('Sent mail'), findsOneWidget);
    expect(find.glassTab('Outbox'), findsNothing);
    await tester.selectGlassTab('drafts');
    expect(tab, 1);
    expect(find.glassTab('drafts'), findsOneWidget, reason: 'one copy');
    await tester.selectGlassTab('Sent mail');
    expect(tab, 2);
    await tester.selectGlassTab('Inbox');
    expect(tab, 0);
  });

  testWidgets('find.glassTab finds a prominent tab in its circle', (
    tester,
  ) async {
    _window(tester, const Size(402, 874));
    var tab = 0;
    await tester.pumpWidget(
      GlassTestApp(
        home: StatefulBuilder(
          builder: (context, set) => Align(
            alignment: Alignment.bottomCenter,
            child: GlassTabBar(
              selectedIndex: tab,
              onDestinationSelected: (index) => set(() => tab = index),
              destinations: const [
                GlassTabDestination(
                  icon: SizedBox.square(dimension: 24),
                  label: Text('Home'),
                ),
                GlassTabDestination(
                  icon: SizedBox.square(dimension: 24),
                  label: Text('Library'),
                ),
                GlassTabDestination(
                  icon: SizedBox.square(dimension: 24),
                  label: Text('Search'),
                  prominent: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.glassTab('Search'), findsOneWidget);
    await tester.selectGlassTab('Search');
    expect(tab, 2);
    await tester.selectGlassTab('Library');
    expect(tab, 1);
  });

  testWidgets('selectGlassTab picks a tab of a tab scaffold from its bar on '
      'a phone', (tester) async {
    _window(tester, const Size(402, 874), top: 62);
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassTabScaffold(controller: controller, tabs: _tabs()),
      ),
    );
    await tester.settleMotion();
    await tester.selectGlassTab('Sent');
    expect(controller.selectedTab, 'sent');
    expect(find.text('Sent page'), findsOneWidget);
  });

  testWidgets('selectGlassTab picks a row of the tab sidebar beside the '
      'content', (tester) async {
    _window(tester, const Size(1210, 834), top: 32);
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassTabScaffold(controller: controller, tabs: _tabs()),
      ),
    );
    await tester.settleMotion();
    expect(find.byType(GlassTabSidebar), findsOneWidget);
    await tester.selectGlassTab('drafts');
    expect(controller.selectedTab, 'drafts');
    expect(find.text('Drafts page'), findsOneWidget);
  });

  testWidgets('selectGlassTab shows a sidebar hidden into its button and '
      'picks the row', (tester) async {
    _window(tester, const Size(1032, 1376), top: 32);
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassTabScaffold(
          controller: controller,
          layout: _sidebarOver,
          tabs: _tabs(),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.glassTab('Sent'), findsNothing);
    await tester.selectGlassTab('Sent');
    expect(controller.selectedTab, 'sent');
  });

  testWidgets('toggleGlassSidebar hides and shows the list column of a '
      'split view', (tester) async {
    _window(tester, const Size(1210, 834));
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassSplitView(
          controller: controller,
          primary: _page('List'),
          secondary: _page('Detail'),
        ),
      ),
    );
    await tester.settleMotion();
    double listRight() => tester.getRect(find.text('List page')).right;
    expect(listRight(), greaterThan(0));
    await tester.toggleGlassSidebar();
    expect(controller.showsPrimary, isFalse);
    expect(listRight(), lessThanOrEqualTo(0));
    await tester.toggleGlassSidebar();
    expect(controller.showsPrimary, isTrue);
    expect(listRight(), greaterThan(0));
  });

  testWidgets(
    'find.glassSidebarButton needs semantics on',
    semanticsEnabled: false,
    (tester) async {
      expect(find.glassSidebarButton, throwsStateError);
    },
  );

  testWidgets('find.glassSidebarButton finds the sidebar button shown or '
      'hidden', (tester) async {
    _window(tester, const Size(1210, 834));
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassSplitView(
          controller: controller,
          primary: _page('List'),
          secondary: _page('Detail'),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.glassSidebarButton(), findsOneWidget);
    controller.showsPrimary = false;
    await tester.settleMotion();
    expect(find.glassSidebarButton(), findsOneWidget);
  });

  testWidgets('toggleGlassSidebar tells the tab sidebar from the list '
      "column of a tab's split view by the shell", (tester) async {
    _window(tester, const Size(1032, 1376), top: 32);
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassTabScaffold(
          controller: controller,
          layout: _sidebarOver,
          tabs: _tabs(list: true),
        ),
      ),
    );
    await tester.settleMotion();
    await expectLater(
      tester.toggleGlassSidebar(),
      throwsGlassFailure('Several shells'),
    );
    await tester.toggleGlassSidebar(find.byType(GlassSplitView));
    expect(controller.splitOf('inbox').showsPrimary, isFalse);
    await tester.toggleGlassSidebar(find.byType(GlassTabScaffold));
    expect(controller.sidebarShown, isTrue);
  });

  for (final physics in [
    const ClampingScrollPhysics(),
    const BouncingScrollPhysics(),
  ]) {
    testWidgets('scrollGlassContent stops at the end of the content, '
        '${physics.runtimeType}', (tester) async {
      _window(tester, const Size(402, 874));
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        GlassTestApp(
          home: ListView.builder(
            controller: scroll,
            physics: physics,
            itemCount: 40,
            itemBuilder: (context, i) =>
                SizedBox(height: 44, child: Text('Note $i')),
          ),
        ),
      );
      await tester.scrollGlassContent(find.byType(ListView), 100000);
      expect(scroll.offset, moreOrLessEquals(40 * 44 - 874, epsilon: 0.5));
      await tester.scrollGlassContent(find.byType(ListView), -100000);
      expect(scroll.offset, moreOrLessEquals(0, epsilon: 0.5));
    });
  }

  testWidgets('scrollGlassContent says so when the content does not scroll', (
    tester,
  ) async {
    _window(tester, const Size(402, 874));
    await tester.pumpWidget(
      GlassTestApp(
        home: ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 40,
          itemBuilder: (context, i) =>
              SizedBox(height: 44, child: Text('Note $i')),
        ),
      ),
    );
    await expectLater(
      () => tester.scrollGlassContent(find.byType(ListView), 200),
      throwsGlassFailure('The content stopped 200.0 short'),
    );
  });

  testWidgets('scrollGlassContent scrolls the content under the bars by a '
      'finger, there and back', (tester) async {
    _window(tester, const Size(402, 874), top: 62);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassPageScaffold(
          navigationBar: const GlassNavigationBar(largeTitle: Text('Notes')),
          child: GlassContentScroll(
            child: ListView.builder(
              controller: scroll,
              itemCount: 100,
              itemBuilder: (context, i) =>
                  SizedBox(height: 44, child: Text('Note $i')),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    await tester.scrollGlassContent(find.byType(GlassContentScroll), 300);
    expect(scroll.offset, moreOrLessEquals(300, epsilon: 0.5));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.scrollGlassContent(find.byType(ListView), -120);
    expect(scroll.offset, moreOrLessEquals(180, epsilon: 0.5));
  });

  group('page actions', () {
    Future<GlobalKey<NavigatorState>> pushed(WidgetTester tester) async {
      _window(tester, const Size(402, 874), top: 62);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        GlassTestApp(
          navigatorKey: navigator,
          home: _page('Home'),
        ),
      );
      await tester.settleMotion();
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(builder: (context) => _page('Next')),
        ),
      );
      await tester.settleMotion();
      return navigator;
    }

    testWidgets('popGlassPage taps the back button and waits for the page '
        'to go', (tester) async {
      final navigator = await pushed(tester);
      expect(find.backButton(), findsOneWidget);
      await tester.popGlassPage();
      expect(find.backButton(), findsNothing);
      expect(navigator.currentState!.canPop(), isFalse);
      expect(find.text('Next page'), findsNothing);
      expect(find.text('Home page'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await expectLater(
        tester.popGlassPage(),
        throwsGlassFailure('No navigation bar shows a back button.'),
      );
    });

    testWidgets('swipeGlassPageBack pops the page from its leading edge', (
      tester,
    ) async {
      final navigator = await pushed(tester);
      await tester.swipeGlassPageBack();
      expect(navigator.currentState!.canPop(), isFalse);
      expect(find.text('Next page'), findsNothing);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('startGlassPageBackSwipe holds the page where it has come, '
        'and a release short of half returns it', (tester) async {
      final navigator = await pushed(tester);
      final rest = tester.getTopLeft(find.text('Next page'));
      final gesture = await tester.startGlassPageBackSwipe(0.3);
      expect(
        tester.getTopLeft(find.text('Next page')).dx - rest.dx,
        moreOrLessEquals(402 * 0.3, epsilon: 0.5),
      );
      await gesture.up();
      await tester.settleMotion();
      expect(navigator.currentState!.canPop(), isTrue);
      expect(tester.getTopLeft(find.text('Next page')), rest);
    });
  });

  group('search actions', () {
    late GlassSearchController search;

    setUp(() => search = GlassSearchController());
    tearDown(() => search.dispose());

    // A stacked search does not follow a controller: its field's focus
    // alone says it is open.
    Future<void> openTypeAndClose(WidgetTester tester) async {
      await tester.openGlassSearch();
      expect(search.isOpen, isTrue);
      expect(_searchFocused(tester), isTrue);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.enterText(
        find.descendant(
          of: find.byType(GlassSearchField),
          matching: find.byType(EditableText),
        ),
        'fern',
      );
      await tester.settleMotion();
      await tester.closeGlassSearch();
      expect(search.isOpen, isFalse);
      expect(search.text, isEmpty);
      expect(_searchFocused(tester), isFalse);
      expect(tester.binding.hasScheduledFrame, isFalse);
    }

    testWidgets("a toolbar's search item", (tester) async {
      _window(tester, const Size(402, 874), top: 62);
      await tester.pumpWidget(
        GlassTestApp(
          home: GlassPageScaffold(
            navigationBar: const GlassNavigationBar(title: Text('Mail')),
            toolbar: GlassToolbar(
              items: [GlassBarItem.search(controller: search)],
            ),
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.settleMotion();
      await openTypeAndClose(tester);
    });

    testWidgets("a navigation bar's stacked search", (tester) async {
      _window(tester, const Size(402, 874), top: 62);
      await tester.pumpWidget(
        GlassTestApp(
          home: GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              largeTitle: const Text('Notes'),
              searchField: GlassSearchField(controller: search),
            ),
            child: GlassContentScroll(
              child: ListView(children: const [Text('Notes page')]),
            ),
          ),
        ),
      );
      await tester.settleMotion();
      await openTypeAndClose(tester);
    });

    testWidgets("a tab bar's search tab", (tester) async {
      _window(tester, const Size(402, 874), top: 62);
      await tester.pumpWidget(
        GlassTestApp(
          home: GlassTabScaffold(
            tabs: _tabs(),
            search: GlassTabBarSearch(controller: search),
            searchBuilder: (context) => _page('Search'),
          ),
        ),
      );
      await tester.settleMotion();
      await openTypeAndClose(tester);
      expect(find.text('Inbox page'), findsOneWidget);
    });

    // A selected tab whose title is as long as the gallery's Components:
    // the middle of its title lies on the field beside the circle.
    Future<void> searchUnderLongTitle(
      WidgetTester tester, {
      VoidCallback? onReselected,
    }) async {
      _window(tester, const Size(402, 874), top: 62);
      await tester.pumpWidget(
        GlassTestApp(
          home: GlassTabScaffold(
            tabs: _tabs(inbox: 'Components', onReselected: onReselected),
            search: GlassTabBarSearch(controller: search),
            searchBuilder: (context) => _page('Search'),
          ),
        ),
      );
      await tester.settleMotion();
    }

    testWidgets("a tab bar's search tab beside a long title", (tester) async {
      await searchUnderLongTitle(tester);
      await openTypeAndClose(tester);
      expect(find.text('Components page'), findsOneWidget);
    });

    testWidgets('selectGlassTab of the selected tab during a search leaves '
        'the search by the circle', (tester) async {
      var reselected = 0;
      await searchUnderLongTitle(tester, onReselected: () => reselected++);
      await tester.openGlassSearch();
      await tester.selectGlassTab('Components');
      expect(search.isOpen, isFalse);
      expect(find.text('Components page'), findsOneWidget);
      expect(reselected, 0);
    });

    testWidgets('selectGlassTab of another tab during a search leaves the '
        'search, then picks the tab', (tester) async {
      await searchUnderLongTitle(tester);
      await tester.openGlassSearch();
      await tester.selectGlassTab('drafts');
      expect(search.isOpen, isFalse);
      expect(find.text('Drafts page'), findsOneWidget);
    });

    testWidgets('of several searches, the one its finder finds', (
      tester,
    ) async {
      _window(tester, const Size(402, 874), top: 62);
      final stacked = GlassSearchController();
      addTearDown(stacked.dispose);
      await tester.pumpWidget(
        GlassTestApp(
          home: GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              largeTitle: const Text('Notes'),
              searchField: GlassSearchField(controller: stacked),
            ),
            toolbar: GlassToolbar(
              items: [GlassBarItem.search(controller: search)],
            ),
            child: GlassContentScroll(
              child: ListView(children: const [Text('Notes page')]),
            ),
          ),
        ),
      );
      await tester.settleMotion();
      await expectLater(tester.openGlassSearch(), throwsFlutterError);
      await tester.openGlassSearch(find.byType(GlassToolbar));
      expect(search.isOpen, isTrue);
      expect(stacked.isOpen, isFalse);
    });
  });

  testWidgets('find.glassBarItem finds a bar item by its key, and '
      'tapGlassBarItem taps it', (tester) async {
    var shared = 0;
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Notes'),
            trailing: [
              GlassBarItem(
                key: const ValueKey('share'),
                icon: const SizedBox.square(dimension: 20),
                semanticLabel: 'Share',
                onPressed: () => shared++,
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.glassBarItem(const ValueKey('share')), findsOneWidget);
    expect(find.glassBarItem(const ValueKey('edit')), findsNothing);
    await tester.tapGlassBarItem(const ValueKey('share'));
    expect(shared, 1);
  });
}
