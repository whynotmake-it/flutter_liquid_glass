@Tags(['macos_pixels'])
library;

// What each conformance entry's glass costs a frame on the liquid renderer,
// at rest and in its main action (a press, or its overlay shown): the worst
// frame's passes, reads, filters built, pictures recorded and layers
// replayed. test/cost.txt holds them; any change, up or down, fails until it
// is written again with UPDATE_COST=1, so every change in what glass costs is
// a visible diff in its commit. The counts are the composer's plan with glass
// reading copies, as a device plans it, read on the host; the frame time is
// the device's.
import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart'
    show debugLiquidGlassReadsCopies;
import 'package:liquid_glass_renderer/painting.dart' show LiquidGlassFallback;
import 'package:liquid_glass_renderer/widgets.dart'
    show LiquidGlass, LiquidGlassTheme, debugOverrideLiquidGlassSupport;

import 'conformance/harness.dart';
import 'conformance/registry.dart';
import 'motion/fixtures/count_table.dart';

final _table = CountTable(
  'test/cost.txt',
  header: [
    'What each conformance entry costs a frame on the liquid renderer, the',
    'worst frame of each phase: passes reads filters pictures layers.',
  ],
);

void main() {
  // The plan a device makes: glass reads copies of what lies under it, as on
  // a Mac, where flutter_tester would read backdrop filters.
  setUp(() => debugLiquidGlassReadsCopies = true);

  for (final entry in registry.where((entry) => entry.fails.isEmpty)) {
    testWidgets('${entry.id} costs what test/cost.txt says', (tester) async {
      final worst = _Worst()..listen();
      try {
        final probe = await pumpEntry(
          tester,
          entry,
          renderer: const LiquidGlassRenderer(),
        );
        _table['${entry.id} rest'] = worst.take();
        if (entry.presents) {
          await present(tester, entry, probe);
        } else {
          final press = await tester.startGesture(
            tester.getCenter(entry.part ?? subject),
          );
          await tester.pumpMotionFrames(20);
          _table['${entry.id} pressed'] = worst.take();
          await press.up();
          await tester.pumpMotionFrames(entryFrames);
          return;
        }
        _table['${entry.id} shown'] = worst.take();
      } finally {
        worst.stop();
        await tester.pumpWidget(const SizedBox());
        await tester.pumpMotionFrames(30);
      }
    });
  }

  // Whole screens the architecture units change: a tab page with its bar
  // over a long list, at rest and scrolled under the bar, a sheet at medium
  // over it, and the menu of a bar button.
  testWidgets('the scenes cost what test/cost.txt says', (tester) async {
    final worst = _Worst()..listen();
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final navigator = GlobalKey<NavigatorState>();
    try {
      phone.apply(tester);
      await tester.pumpWidget(_sceneApp(navigator, _tabPage(scroll)));
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.page rest'] = worst.take();
      scroll.jumpTo(600);
      await tester.pumpMotionFrames(30);
      _table['scene.page scrolled'] = worst.take();
      showGlassSheet<void>(
        context: navigator.currentContext!,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        builder: (context) => const SizedBox.expand(),
      ).ignore();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.sheet medium'] = worst.take();
      navigator.currentState!.pop();
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      await tester.tap(find.bySemanticsLabel('More actions'));
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.bar menu shown'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  testWidgets('a page of box sections costs what test/cost.txt says', (
    tester,
  ) async {
    final worst = _Worst()..listen();
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        _sceneApp(GlobalKey<NavigatorState>(), _tabPage(scroll, box: true)),
      );
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.page box rest'] = worst.take();
      scroll.jumpTo(600);
      await tester.pumpMotionFrames(30);
      _table['scene.page box scrolled'] = worst.take();
      await tester.pumpWidget(
        _sceneApp(
          GlobalKey<NavigatorState>(),
          _tabPage(scroll, box: true, ids: true),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      scroll.jumpTo(0);
      await tester.pumpMotionFrames(30);
      worst.take();
      scroll.jumpTo(600);
      await tester.pumpMotionFrames(30);
      _table['scene.page box ids scrolled'] = worst.take();
      await tester.pumpWidget(
        _sceneApp(
          GlobalKey<NavigatorState>(),
          _tabPage(scroll, safeAreaBar: true),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      scroll.jumpTo(0);
      await tester.pumpMotionFrames(30);
      worst.take();
      scroll.jumpTo(600);
      await tester.pumpMotionFrames(30);
      _table['scene.page safe area bar scrolled'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  testWidgets('glass islands at rest cost what surfaces in a group cost; a '
      'container with no island over content costs what test/cost.txt says', (
    tester,
  ) async {
    final worst = _Worst()..listen();
    try {
      phone.apply(tester);
      for (final (row, scene) in [
        ('scene.group rest', _islandScene(islands: false)),
        ('scene.islands rest', _islandScene(islands: true)),
        ('GlassContainer empty', _islandScene(islands: false, empty: true)),
      ]) {
        await tester.pumpWidget(scene);
        await tester.pumpMotionFrames(entryFrames);
        _table[row] = worst.take();
        await tester.pumpWidget(const SizedBox());
        await tester.pumpMotionFrames(30);
        worst.take();
      }
    } finally {
      worst.stop();
    }
  });

  testWidgets('glass islands cost what test/cost.txt says as they grow, '
      'leave, materialize, unite and move', (tester) async {
    final worst = _Worst()..listen();
    try {
      phone.apply(tester);
      await tester.pumpWidget(const _Islands());
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      final islands = tester.state<_IslandsState>(find.byType(_Islands));
      islands.show([0, 1, 2, 3]);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.islands growing'] = worst.take();
      islands.show([0, 1, 2]);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.islands leaving'] = worst.take();
      islands.show([0, 1, 2, 9]);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.islands materializing'] = worst.take();
      islands.show([0, 1, 2]);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.islands materializing out'] = worst.take();
      // Two islands trade places: each slides, a plain move.
      islands.show([1, 0, 2]);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.islands moving'] = worst.take();
      islands.show([0, 1, 2]);
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      // Islands 0 and 1 become one union: its body is born in the change.
      await tester.pumpWidget(const _Islands(united: true));
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.islands union born'] = worst.take();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
      await tester.pumpWidget(const _Islands(united: true));
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      // Two members of a union trade places: their content slides.
      tester.state<_IslandsState>(find.byType(_Islands)).show([1, 0, 2]);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.islands union moving'] = worst.take();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
      await tester.pumpWidget(const _Islands(reduceMotion: true));
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      // Under Reduce Motion an island materializes by its opacity alone,
      // with no blur.
      tester.state<_IslandsState>(find.byType(_Islands)).show([0, 1, 2, 9]);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.islands materializing reduced'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  testWidgets("a toolbar's two capsules cost what test/cost.txt says as "
      'their items swap and hide', (tester) async {
    final worst = _Worst()..listen();
    try {
      phone.apply(tester);
      await tester.pumpWidget(const _Capsules());
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      final capsules = tester.state<_CapsulesState>(find.byType(_Capsules));
      capsules.show(const [3, 4, 5]);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.islands capsules swap'] = worst.take();
      capsules.show(const []);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.islands capsules hide'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  testWidgets("a page's island costs what test/cost.txt says as it flies "
      "into the bar's capsule and back", (tester) async {
    final worst = _Worst()..listen();
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFF000000),
          pageRouteBuilder: <T>(settings, builder) =>
              GlassPageRoute<T>(builder: builder, settings: settings),
          builder: (context, page) => GlassScope(
            renderer: const LiquidGlassRenderer(),
            child: ColoredBox(color: const Color(0xFF3366CC), child: page),
          ),
          home: const _BarIsland(),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      final page = tester.state<_BarIslandState>(find.byType(_BarIsland));
      page.move(inBar: true);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.bar island into capsule'] = worst.take();
      page.move(inBar: false);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.bar capsule into island'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // The bar transitions: a push from a root page whose bar has no leading
  // group, where a back button comes in place and a group grows out of the
  // one that stays, and the pop back to it.
  testWidgets('a push and the pop back to the root cost what test/cost.txt '
      'says', (tester) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        _sceneApp(
          navigator,
          _barPage('Home', trailing: [_barItem('add'), _barItem('edit')]),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      navigator.currentState!
          .push<void>(
            GlassPageRoute(
              builder: (_) => _barPage(
                'Next',
                trailing: [
                  _barItem('share'),
                  const GlassBarSpacer(),
                  _barItem('done'),
                ],
              ),
            ),
          )
          .ignore();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.bar push'] = worst.take();
      navigator.currentState!.pop();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.bar pop to root'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // A page that hides the tab bar pushed on a tab over a long list: the bar
  // fades while the page slides in.
  testWidgets('a push that hides the tab bar costs what test/cost.txt says', (
    tester,
  ) async {
    final worst = _Worst()..listen();
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final navigator = GlobalKey<NavigatorState>();
    try {
      phone.apply(tester);
      await tester.pumpWidget(_sceneApp(navigator, _tabPage(scroll)));
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      GlassTabStack.of(tester.element(find.text('Row 0').first)).push(
        GlassPage(
          child: GlassPageScaffold(
            hidesTabBar: true,
            navigationBar: const GlassNavigationBar(title: Text('Detail')),
            child: GlassContentScroll(
              child: ListView(
                children: [
                  for (var i = 0; i < 30; i++)
                    GlassListRow(title: Text('Detail $i'), onPressed: () {}),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.tab hidesTabBar push'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // The tab app past rest: the bar minimized under a scroll, the search tab
  // opened, a plain page pushed on a tab and, on an iPad's width, the
  // sidebar opened and folded to its rail. Each row is the worst frame of
  // the change and the rest after it.
  testWidgets('the tab app past rest costs what test/cost.txt says', (
    tester,
  ) async {
    final worst = _Worst()..listen();
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    final tabs = GlassTabController();
    addTearDown(tabs.dispose);
    final navigator = GlobalKey<NavigatorState>();
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        _sceneApp(
          navigator,
          _tabPage(
            scroll,
            search: search,
            minimize: GlassTabBarMinimizeBehavior.onScrollDown,
          ),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      await tester.timedDrag(
        find.text('Row 3').first,
        const Offset(0, -300),
        const Duration(milliseconds: 400),
      );
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.tab minimized'] = worst.take();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);

      await tester.pumpWidget(
        _sceneApp(navigator, _tabPage(scroll, search: search)),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      search.openView();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.tab search open'] = worst.take();
      search.closeView();
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      GlassTabStack.of(tester.element(find.text('Row 0').first)).push(
        GlassPage(
          child: GlassPageScaffold(
            navigationBar: const GlassNavigationBar(title: Text('Detail')),
            child: _list(),
          ),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.page push'] = worst.take();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);

      tester.view.physicalSize = const Size(1180, 820) * 2;
      tester.view.devicePixelRatio = 2;
      tabs.sidebarShown = false;
      await tester.pumpWidget(
        _sceneApp(navigator, _tabPage(scroll, controller: tabs)),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      tabs.sidebarShown = true;
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.tab sidebar open'] = worst.take();
      tabs.sidebarRail = true;
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.tab sidebar rail'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // A split view in a tablet window, a navigation bar over a list in each
  // column and the sidebar button in the primary column's bar: at rest, as
  // the primary column slides out and back, as a hand drags the divider, with
  // the primary column hidden, and as one stack.
  testWidgets('the split scenes cost what test/cost.txt says', (tester) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    tester.view.physicalSize = const Size(1180, 820) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    Future<void> fresh(Widget split) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
      worst.take();
      await tester.pumpWidget(_sceneApp(navigator, split));
      await tester.pumpMotionFrames(entryFrames);
    }

    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    final hidden = GlassSplitViewController(showsPrimary: false);
    addTearDown(hidden.dispose);
    try {
      await fresh(_splitScene(controller));
      _table['scene.split rest'] = worst.take();
      controller.hide(GlassSplitViewColumn.primary);
      await tester.pumpMotionFrames(entryFrames);
      controller.show(GlassSplitViewColumn.primary);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.split slide'] = worst.take();
      final drag = await tester.startGesture(
        tester.getCenter(find.byType(GlassColumnDivider)),
      );
      for (var i = 0; i < 10; i++) {
        await drag.moveBy(const Offset(-4, 0));
        await tester.pump(glassPumpStep);
      }
      await drag.up();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.split drag'] = worst.take();
      await fresh(_splitScene(hidden));
      _table['scene.split secondary only rest'] = worst.take();
      await fresh(_splitScene(controller, stacked: true));
      _table['scene.split stacked rest'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  testWidgets('a toolbar whose items are swapped, and one a push hides, cost '
      'what test/cost.txt says', (tester) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    final swapped = ValueNotifier(false);
    addTearDown(swapped.dispose);
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        _sceneApp(
          navigator,
          ValueListenableBuilder(
            valueListenable: swapped,
            // A group grows out of the leading one and one too large for the
            // trailing one comes in place, and the swap back takes both away.
            builder: (context, swapped, _) => _toolbarPage([
              _barItem('trash'),
              if (swapped) ...[const GlassBarSpacer(), _barItem('folder')],
              const GlassBarSpacer.flexible(),
              if (swapped) ...[
                _barItem('reply'),
                _barItem('share'),
                _barItem('heart'),
                const GlassBarSpacer(),
              ],
              _barItem('compose'),
            ]),
          ),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      swapped.value = true;
      await tester.pumpMotionFrames(entryFrames);
      swapped.value = false;
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.toolbar swap'] = worst.take();
      navigator.currentState!
          .push<void>(
            GlassPageRoute(builder: (_) => _toolbarPage(null)),
          )
          .ignore();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.toolbar hide'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  testWidgets("a toolbar's search costs what test/cost.txt says at rest and "
      'as it takes the focus over the keyboard', (tester) async {
    final worst = _Worst()..listen();
    final text = GlassSearchController();
    final focus = FocusNode();
    addTearDown(text.dispose);
    addTearDown(focus.dispose);
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        _sceneApp(
          GlobalKey<NavigatorState>(),
          _toolbarPage([
            _barItem('filter'),
            GlassBarItem.search(
              controller: text,
              field: GlassSearchField(controller: text, focusNode: focus),
            ),
            _barItem('compose'),
          ]),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.toolbar search rest'] = worst.take();
      focus.requestFocus();
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: 336 * 3);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.toolbar search focused'] = worst.take();
      expect(
        tester.getRect(find.byType(GlassSearchField)).bottom,
        874 - 336 - 10,
        reason: 'the search stands over the keyboard',
      );
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // A clear full-screen page leaves the page below painting under it, as
  // UIKit's overFullScreen leaves the presenter in the window.
  testWidgets('a page under a clear full-screen page costs what '
      'test/cost.txt says', (tester) async {
    final worst = _Worst()..listen();
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final navigator = GlobalKey<NavigatorState>();
    try {
      phone.apply(tester);
      await tester.pumpWidget(_sceneApp(navigator, _tabPage(scroll)));
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      showGlassFullScreen<void>(
        context: navigator.currentContext!,
        opaque: false,
        builder: (context) => const Center(child: Text('Over')),
      ).ignore();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.page under clear full screen'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // The cards of a list on a sheet's glass fill with what lies under them
  // through a color matrix, and a pressed row's highlight too; once the
  // sheet docks they are their opaque colour and read nothing.
  testWidgets('a list on a sheet costs what test/cost.txt says at rest, '
      'scrolled, pressed and docked', (tester) async {
    final worst = _Worst()..listen();
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final navigator = GlobalKey<NavigatorState>();
    try {
      phone.apply(tester);
      await tester.pumpWidget(_sceneApp(navigator, _list()));
      await tester.pumpMotionFrames(entryFrames);
      showGlassSheet<void>(
        context: navigator.currentContext!,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        builder: (context) => ListView(
          controller: scroll,
          children: [
            for (var s = 0; s < 3; s++)
              GlassListSection(
                header: Text('Section $s'),
                children: [
                  for (var i = 0; i < 4; i++)
                    GlassListRow(title: Text('Row $s.$i'), onPressed: () {}),
                ],
              ),
          ],
        ),
      ).ignore();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.sheet list rest'] = worst.take();
      scroll.jumpTo(120);
      await tester.pumpMotionFrames(30);
      _table['scene.sheet list scrolled'] = worst.take();
      final press = await tester.startGesture(
        tester.getCenter(find.text('Row 1.1')),
      );
      await tester.pumpMotionFrames(20);
      _table['scene.sheet list pressed'] = worst.take();
      await press.up();
      await tester.pumpMotionFrames(entryFrames);
      GlassSheet.of(
        tester.element(find.text('Row 1.1')),
      ).animateTo(GlassSheetDetent.large);
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.sheet list docking'] = worst.take();
      final docked = await tester.startGesture(
        tester.getCenter(find.text('Row 1.1')),
      );
      await tester.pumpMotionFrames(20);
      _table['scene.sheet list docked pressed'] = worst.take();
      await docked.up();
      await tester.pumpMotionFrames(entryFrames);
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // An app's own rows on a sheet, each filling through a GlassVibrantFill of
  // its own: while the sheet moves each row reads a copy, where a
  // GlassListSection's card reads one for all its rows.
  testWidgets('rows that each fill through a vibrant fill on a sheet cost '
      'what test/cost.txt says coming up, scrolled and going', (tester) async {
    final worst = _Worst()..listen();
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final navigator = GlobalKey<NavigatorState>();
    try {
      phone.apply(tester);
      await tester.pumpWidget(_sceneApp(navigator, _list()));
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      showGlassSheet<void>(
        context: navigator.currentContext!,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        builder: (context) => ListView.builder(
          controller: scroll,
          itemCount: 40,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 1),
            child: GlassVibrantFill(
              color: GlassDynamicColor.resolve(
                GlassColors.secondarySystemGroupedBackground,
                context,
              ),
              vibrancy: const GlassVibrancy(light: -15.3, dark: 15.3),
              child: SizedBox(height: 44, child: Text('Row $i')),
            ),
          ),
        ),
      ).ignore();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.sheet own rows present'] = worst.take();
      await tester.pumpMotionFrames(30);
      worst.take();
      for (var i = 0; i < 30; i++) {
        scroll.jumpTo(scroll.offset + 8);
        await tester.pump(const Duration(milliseconds: 16));
      }
      _table['scene.sheet own rows scrolled'] = worst.take();
      navigator.currentState!.pop();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.sheet own rows dismiss'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // A tooltip over a list, a glass hint a mouse brings up: the worst frame
  // of its appearing and at rest.
  testWidgets('a tooltip costs what test/cost.txt says', (tester) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    try {
      await tester.pumpWidget(
        _sceneApp(
          navigator,
          Stack(
            children: [
              _list(),
              const Center(
                child: GlassTooltip(
                  message: 'Share',
                  child: SizedBox.square(dimension: 44),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      await tester.showGlassTooltip(find.byType(GlassTooltip));
      _table['scene.tooltip appearing'] = worst.take();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.tooltip shown'] = worst.take();
      expect(find.text('Share'), findsOneWidget);
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // A popover over an iPad page, where it floats beside its anchor rather
  // than adapting to a sheet: the worst frame of its opening and at rest.
  testWidgets('a popover at regular width costs what test/cost.txt says', (
    tester,
  ) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    try {
      tester.view.physicalSize = const Size(1024, 1366) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_sceneApp(navigator, _list()));
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      showGlassPopover<void>(
        context: navigator.currentContext!,
        anchor: const GlassAnchor.rect(Rect.fromLTWH(900, 80, 44, 44)),
        builder: (context) => const SizedBox(
          width: 320,
          height: 240,
          child: Center(child: Text('Popover')),
        ),
      ).ignore();
      await tester.pumpMotionFrames(6);
      _table['scene.popover regular opening'] = worst.take();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.popover regular shown'] = worst.take();
      expect(find.byType(RawGlassPopover), findsOneWidget);
      expect(GlassSheet.maybeOf(tester.element(find.text('Popover'))), isNull);
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // The compact date picker's calendar overlay mid-open and shown.
  testWidgets("the compact date picker's overlay costs what test/cost.txt "
      'says', (tester) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        _sceneApp(
          navigator,
          Center(
            child: GlassCompactDatePicker(
              value: DateTime(2026, 10, 3, 9, 41),
              today: DateTime(2026, 10, 3),
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      // The calendar opens 0.14 s after the lift, as UIKit's does
      // (DatePickerTuning.openDelay): mid-open is past that.
      await tester.tap(find.byType(GlassCompactDatePicker));
      await tester.pumpMotionFrames(15);
      _table['scene.picker overlay opening'] = worst.take();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.picker overlay shown'] = worst.take();
      expect(find.text('October 2026'), findsOneWidget);
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // A page with its bar zoomed out of a card on a page with a bar:
  // mid-open, shown and back in its card.
  testWidgets('a page zoom costs what test/cost.txt says', (tester) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        _sceneApp(
          navigator,
          GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: const Text('Photos'),
              trailing: [_barItem('add')],
            ),
            child: Center(
              child: GlassZoomSource(
                source: link,
                borderRadius: BorderRadius.circular(16),
                child: const SizedBox(
                  width: 160,
                  height: 100,
                  child: ColoredBox(color: Color(0xFF3478F6)),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      navigator.currentState!
          .push(
            GlassPageRoute<void>(
              source: link,
              builder: (_) => _barPage(
                'Detail',
                trailing: [_barItem('share'), _barItem('done')],
              ),
            ),
          )
          .ignore();
      await tester.pumpMotionFrames(6);
      _table['scene.zoom page opening'] = worst.take();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.zoom page shown'] = worst.take();
      expect(link.isHidden, isTrue);
      navigator.currentState!.pop();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.zoom page back'] = worst.take();
      expect(link.isHidden, isFalse);
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // A sheet zoomed out of a card on a page with a bar: mid-open, shown,
  // scrubbed under a finger, mid-close and back in its card.
  testWidgets('a sheet zoom costs what test/cost.txt says', (tester) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        _sceneApp(
          navigator,
          GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: const Text('Photos'),
              trailing: [_barItem('add')],
            ),
            child: Center(
              child: GlassZoomSource(
                source: link,
                borderRadius: BorderRadius.circular(16),
                child: const SizedBox(
                  width: 160,
                  height: 100,
                  child: ColoredBox(color: Color(0xFF3478F6)),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      showGlassSheet<void>(
        context: navigator.currentContext!,
        source: link,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        builder: (context) => const SizedBox.expand(),
      ).ignore();
      await tester.pumpMotionFrames(6);
      _table['scene.zoom sheet opening'] = worst.take();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.zoom sheet shown'] = worst.take();
      expect(link.isHidden, isTrue);
      final scrub = await tester.startGesture(const Offset(201, 520));
      for (var i = 0; i < 12; i++) {
        await scrub.moveBy(const Offset(0, 8));
        await tester.pump(glassPumpStep);
      }
      _table['scene.zoom sheet scrubbed'] = worst.take();
      for (var i = 0; i < 8; i++) {
        await scrub.moveBy(Offset.zero);
        await tester.pump(glassPumpStep);
      }
      await scrub.up();
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      navigator.currentState!.pop();
      await tester.pumpMotionFrames(6);
      _table['scene.zoom sheet closing'] = worst.take();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.zoom sheet back'] = worst.take();
      expect(link.isHidden, isFalse);
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // A sheet grown out of a glass button on a page with a bar: mid-open,
  // shown, repainted at rest (where the fused glass hides), scrubbed under
  // a finger, mid-close and back in the button.
  testWidgets('a sheet grown out of a glass button costs what test/cost.txt '
      'says', (tester) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        _sceneApp(
          navigator,
          GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: const Text('Photos'),
              trailing: [_barItem('add')],
            ),
            child: Center(
              child: SizedBox.square(
                dimension: 44,
                child: GlassZoomSource(
                  source: link,
                  child: GlassButton(
                    onPressed: () {},
                    child: const SizedBox.square(dimension: 20),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      Future<void> show([GlassSheetDetent? initialDetent]) =>
          showGlassSheet<void>(
            context: navigator.currentContext!,
            source: link,
            initialDetent: initialDetent,
            detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
            builder: (context) => const SizedBox.expand(),
          );

      show().ignore();
      await tester.pumpMotionFrames(6);
      _table['scene.zoom sheet liquid opening'] = worst.take();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.zoom sheet liquid shown'] = worst.take();
      expect(link.isHidden, isTrue);
      tester.binding.renderViews.first.child!.markNeedsPaint();
      await tester.pump(glassPumpStep);
      _table['scene.zoom sheet liquid repainted'] = worst.take();
      final scrub = await tester.startGesture(const Offset(201, 520));
      for (var i = 0; i < 12; i++) {
        await scrub.moveBy(const Offset(0, 8));
        await tester.pump(glassPumpStep);
      }
      _table['scene.zoom sheet liquid scrubbed'] = worst.take();
      for (var i = 0; i < 8; i++) {
        await scrub.moveBy(Offset.zero);
        await tester.pump(glassPumpStep);
      }
      await scrub.up();
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      navigator.currentState!.pop();
      await tester.pumpMotionFrames(6);
      _table['scene.zoom sheet liquid closing'] = worst.take();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.zoom sheet liquid back'] = worst.take();
      expect(link.isHidden, isFalse);
      show(GlassSheetDetent.large).ignore();
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      navigator.currentState!.pop();
      await tester.pumpMotionFrames(6);
      _table['scene.zoom sheet liquid closing docked'] = worst.take();
      await tester.pumpMotionFrames(entryFrames);
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // A full-screen page zoomed out of a card on a page with a bar: mid-open,
  // shown, shrunk under a finger, mid-close and back in its card.
  testWidgets('a full-screen zoom costs what test/cost.txt says', (
    tester,
  ) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        _sceneApp(
          navigator,
          GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: const Text('Photos'),
              trailing: [_barItem('add')],
            ),
            child: Center(
              child: GlassZoomSource(
                source: link,
                borderRadius: BorderRadius.circular(16),
                child: const SizedBox(
                  width: 160,
                  height: 100,
                  child: ColoredBox(color: Color(0xFF3478F6)),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      showGlassFullScreen<void>(
        context: navigator.currentContext!,
        source: link,
        builder: (context) => const SizedBox.expand(),
      ).ignore();
      await tester.pumpMotionFrames(6);
      _table['scene.zoom full screen opening'] = worst.take();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.zoom full screen shown'] = worst.take();
      expect(link.isHidden, isTrue);
      final drag = await tester.startGesture(const Offset(201, 400));
      for (var i = 0; i < 12; i++) {
        await drag.moveBy(const Offset(0, 8));
        await tester.pump(glassPumpStep);
      }
      _table['scene.zoom full screen dragged'] = worst.take();
      for (var i = 0; i < 8; i++) {
        await drag.moveBy(Offset.zero);
        await tester.pump(glassPumpStep);
      }
      await drag.up();
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      navigator.currentState!.pop();
      await tester.pumpMotionFrames(6);
      _table['scene.zoom full screen closing'] = worst.take();
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.zoom full screen back'] = worst.take();
      expect(link.isHidden, isFalse);
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // A refresh control spinning over a list under a bar, then the content
  // scroll's indicator under a finger that scrolls the list.
  testWidgets('a refresh and a scroll indicator cost what test/cost.txt '
      'says', (tester) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    final refresh = Completer<void>();
    var refreshing = false;
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        _sceneApp(
          navigator,
          GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: const Text('Mail'),
              trailing: [_barItem('edit')],
            ),
            child: GlassContentScroll(
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  GlassSliverRefreshControl(
                    onRefresh: () {
                      refreshing = true;
                      return refresh.future;
                    },
                  ),
                  SliverList.builder(
                    itemCount: 30,
                    itemBuilder: (context, i) =>
                        GlassListRow(title: Text('Row $i'), onPressed: () {}),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      worst.take();
      final pull = await tester.startGesture(const Offset(201, 300));
      for (var i = 0; i < 50; i++) {
        await pull.moveBy(const Offset(0, 20));
        await tester.pump(glassPumpStep);
      }
      await pull.up();
      await tester.pumpMotionFrames(6);
      worst.take();
      await tester.pumpMotionFrames(30);
      _table['scene.refresh spin'] = worst.take();
      expect(refreshing, isTrue);
      refresh.complete();
      await tester.pumpMotionFrames(entryFrames);
      worst.take();

      final drag = await tester.startGesture(const Offset(201, 700));
      for (var i = 0; i < 30; i++) {
        await drag.moveBy(const Offset(0, -12));
        await tester.pump(glassPumpStep);
      }
      _table['scene.indicator scrolling'] = worst.take();
      expect(find.byType(GlassScrollIndicator), findsOneWidget);
      await drag.up();
      await tester.pumpMotionFrames(entryFrames);
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // Two pages with glass bars side by side, and over each other.
  testWidgets('an arrangement costs what test/cost.txt says', (tester) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    try {
      tester.view.physicalSize = const Size(1180, 820) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      for (final (name, layout) in const [
        ('split', GlassArrangementLayout.split()),
        ('overlay', GlassArrangementLayout.overlay()),
      ]) {
        await tester.pumpWidget(
          _sceneApp(
            navigator,
            GlassArrangement(
              layout: layout,
              primary: _barPage('Mailboxes', trailing: [_barItem('edit')]),
              secondary: _barPage('Inbox', trailing: [_barItem('compose')]),
            ),
          ),
        );
        await tester.pumpMotionFrames(entryFrames);
        _table['scene.arrangement $name rest'] = worst.take();
        await tester.pumpWidget(const SizedBox());
        await tester.pumpMotionFrames(30);
        worst.take();
      }
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // A bar of glass controls over a list at rest, riding the keyboard up on
  // its spring, and standing on it.
  testWidgets('a keyboard bar costs what test/cost.txt says at rest, riding '
      'the keyboard and on it', (tester) async {
    final worst = _Worst()..listen();
    final navigator = GlobalKey<NavigatorState>();
    final keyboard = GlassTestKeyboard();
    void inset(double height) {
      tester.view
        ..viewInsets = FakeViewPadding(bottom: height * 3)
        ..padding = FakeViewPadding(
          top: 62 * 3,
          bottom: (34 - height).clamp(0, 34) * 3,
        );
    }

    try {
      phone.apply(tester);
      tester.view.viewPadding = const FakeViewPadding(
        top: 62 * 3,
        bottom: 34 * 3,
      );
      inset(0);
      await tester.pumpWidget(
        _sceneApp(
          navigator,
          GlassKeyboardBar(
            bar: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Expanded(
                    child: GlassTextField(placeholder: 'Message'),
                  ),
                  const SizedBox(width: 8),
                  GlassButton(onPressed: () {}, child: const Text('Send')),
                ],
              ),
            ),
            child: _list(),
          ),
          keyboard: keyboard,
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.keyboard bar rest'] = worst.take();
      keyboard.announce(
        const GlassKeyboard(
          phase: GlassKeyboardPhase.showing,
          restHeight: 336,
          duration: Duration(milliseconds: 250),
        ),
      );
      for (var i = 0; i < 16; i++) {
        inset(336.0 * (i + 1) / 16);
        await tester.pump(glassPumpStep);
      }
      _table['scene.keyboard bar ride'] = worst.take();
      keyboard.announce(
        const GlassKeyboard(phase: GlassKeyboardPhase.shown, restHeight: 336),
      );
      await tester.pumpMotionFrames(entryFrames);
      _table['scene.keyboard bar shown'] = worst.take();
      expect(
        tester.getRect(find.byType(GlassButton)).bottom,
        lessThan(874 - 336),
      );
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  // GlassScope's default renderer, the adaptive one: the liquid renderer
  // while full glass is available, the fake glass renderer while it is not.
  testWidgets('a button under the adaptive renderer costs what test/cost.txt '
      'says at rest, as full glass becomes unavailable and as it comes '
      'back', (tester) async {
    final worst = _Worst()..listen();
    addTearDown(() => debugOverrideLiquidGlassSupport(null));
    LiquidGlassFallback drawn() => LiquidGlassTheme.of(
      tester.element(find.byType(LiquidGlass).first),
    ).effectiveFallback;
    try {
      phone.apply(tester);
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFF000000),
          builder: (context, _) => GlassScope(
            child: ColoredBox(
              color: const Color(0xFF3366CC),
              child: Center(
                child: GlassButton(
                  onPressed: () {},
                  child: const Text('Button'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpMotionFrames(entryFrames);
      expect(drawn(), LiquidGlassFallback.whereUnavailable);
      _table['scene.adaptive button rest'] = worst.take();
      debugOverrideLiquidGlassSupport(
        const LiquidGlassSupport.unavailable('a cost row'),
      );
      await tester.pumpMotionFrames(30);
      expect(drawn(), LiquidGlassFallback.always);
      _table['scene.adaptive button fallback'] = worst.take();
      debugOverrideLiquidGlassSupport(null);
      await tester.pumpMotionFrames(30);
      expect(drawn(), LiquidGlassFallback.whereUnavailable);
      _table['scene.adaptive button capable again'] = worst.take();
    } finally {
      worst.stop();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(30);
    }
  });

  tearDownAll(_table.check);
}

/// The worst frame since the last [take]: passes, reads, filters built,
/// pictures recorded, layers replayed, each its own worst.
final class _Worst() {
  var _passes = 0;
  var _reads = 0;
  var _filters = 0;
  var _pictures = 0;
  var _layers = 0;

  void _hear(LiquidGlassFrameReport report) {
    if (!report.planned) return;
    if (report.passes > _passes) _passes = report.passes;
    if (report.reads.length > _reads) _reads = report.reads.length;
    if (report.filtersBuilt > _filters) _filters = report.filtersBuilt;
    if (report.picturesRecorded > _pictures) {
      _pictures = report.picturesRecorded;
    }
    if (report.layersReplayed > _layers) _layers = report.layersReplayed;
  }

  void listen() => LiquidGlassFrameReports.addListener(_hear);

  void stop() => LiquidGlassFrameReports.removeListener(_hear);

  String take() {
    final cost = '$_passes $_reads $_filters $_pictures $_layers';
    _passes = _reads = _filters = _pictures = _layers = 0;
    return cost;
  }
}

Widget _sceneApp(
  GlobalKey<NavigatorState> navigator,
  Widget home, {
  GlassTestKeyboard? keyboard,
}) => WidgetsApp(
  navigatorKey: navigator,
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => GlassScope(
    renderer: const LiquidGlassRenderer(),
    keyboardReader: keyboard,
    child: child!,
  ),
  home: home,
);

Widget _tabPage(
  ScrollController scroll, {
  bool box = false,
  bool ids = false,
  bool safeAreaBar = false,
  GlassTabController? controller,
  GlassSearchController? search,
  GlassTabBarMinimizeBehavior minimize = GlassTabBarMinimizeBehavior.never,
}) => GlassTabScaffold(
  controller: controller,
  search: search == null ? null : GlassTabBarSearch(controller: search),
  minimizeBehavior: minimize,
  tabs: [
    for (final name in ['Home', 'Search', 'Library'])
      GlassTab(
        id: name,
        icon: const SizedBox.square(dimension: 24),
        label: Text(name),
        builder: (context) => GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: Text(name),
            trailing: [
              GlassBarItem(
                icon: const SizedBox.square(dimension: 22),
                semanticLabel: 'Add',
                onPressed: () {},
              ),
              GlassBarItem(
                icon: const SizedBox.square(dimension: 22),
                semanticLabel: 'More actions',
                menuChildren: [
                  GlassMenuItem(title: 'Rename', onPressed: () {}),
                  GlassMenuItem(title: 'Share', onPressed: () {}),
                ],
              ),
            ],
          ),
          child: _withBar(
            safeAreaBar,
            GlassContentScroll(
              child: box
                  ? ListView(
                      controller: name == 'Home' ? scroll : null,
                      children: [
                        for (var s = 0; s < 3; s++)
                          GlassListSection(
                            header: Text('Section $s'),
                            ids: ids
                                ? [for (var i = 0; i < 10; i++) '$s.$i']
                                : null,
                            children: [
                              for (var i = 0; i < 10; i++)
                                GlassListRow(
                                  title: Text('Row $i'),
                                  onPressed: () {},
                                ),
                            ],
                          ),
                      ],
                    )
                  : CustomScrollView(
                      controller: name == 'Home' ? scroll : null,
                      slivers: [
                        GlassSliverListSection(
                          header: const Text('Section'),
                          itemCount: 30,
                          itemBuilder: (context, i) => GlassListRow(
                            title: Text('Row $i'),
                            onPressed: () {},
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
  ],
);

GlassBarItem _barItem(String name) => GlassBarItem(
  key: ValueKey(name),
  icon: const SizedBox.square(dimension: 22),
  semanticLabel: name,
  onPressed: () {},
);

Widget _list() => GlassContentScroll(
  child: ListView(
    children: [
      for (var i = 0; i < 30; i++)
        GlassListRow(title: Text('Row $i'), onPressed: () {}),
    ],
  ),
);

Widget _barPage(String title, {required List<GlassBarEntry> trailing}) =>
    GlassPageScaffold(
      navigationBar: GlassNavigationBar(title: Text(title), trailing: trailing),
      child: _list(),
    );

Widget _splitScene(
  GlassSplitViewController controller, {
  bool stacked = false,
}) => GlassSplitView(
  controller: controller,
  mode: stacked ? GlassSplitViewMode.stacked : null,
  resizable: true,
  primary: _barPage('Mailboxes', trailing: [_barItem('edit')]),
  secondary: _barPage('Inbox', trailing: [_barItem('compose')]),
);

Widget _toolbarPage(List<GlassBarEntry>? items) => GlassPageScaffold(
  toolbar: items == null ? null : GlassToolbar(items: items),
  child: _list(),
);

Widget _withBar(bool bar, Widget content) => bar
    ? GlassSafeAreaBar(
        edge: AxisDirection.up,
        bar: const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Text('Filters'),
        ),
        child: content,
      )
    : content;

/// Three bodies in a row on a blue page: islands in a container, surfaces in
/// a group, or, when [empty], plain boxes in a container with no island.
Widget _islandScene({required bool islands, bool empty = false}) {
  Widget body(int i) => SizedBox(width: 44.0 + i * 20, height: 44);
  final row = Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        if (empty)
          ColoredBox(color: const Color(0xFFFFCC00), child: body(i))
        else if (islands)
          GlassIsland(id: i, child: body(i))
        else
          GlassSurface(child: body(i)),
      ],
    ],
  );
  return WidgetsApp(
    color: const Color(0xFF000000),
    builder: (context, _) => GlassScope(
      renderer: const LiquidGlassRenderer(),
      child: ColoredBox(
        color: const Color(0xFF3366CC),
        child: Center(
          child: islands || empty
              ? GlassContainer(spacing: 12, child: row)
              : GlassGroup(merge: const GlassMerge.spacing(12), child: row),
        ),
      ),
    ),
  );
}

/// A toolbar's two capsules 12 points apart: items 0 and 1 in one, 2 in the
/// other, each item an island of its capsule's union.
class const _Capsules() extends StatefulWidget {
  @override
  State<_Capsules> createState() => _CapsulesState();
}

class _CapsulesState() extends State<_Capsules> {
  var _ids = const [0, 1, 2];

  void show(List<int> ids) => withGlassContainerAnimation(
    () => setState(() => _ids = ids),
    change: const GlassContainerChange(
      variant: GlassContainerVariant.toolbar,
      matches: false,
    ),
  );

  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF000000),
    builder: (context, _) => GlassScope(
      renderer: const LiquidGlassRenderer(),
      child: ColoredBox(
        color: const Color(0xFF3366CC),
        child: Center(
          child: GlassContainer(
            variant: GlassContainerVariant.toolbar,
            spacing: 12,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final id in _ids) ...[
                  if (id % 3 == 2) const SizedBox(width: 12),
                  GlassIsland(
                    key: ValueKey(id),
                    id: id,
                    union: (id ~/ 3, id % 3 == 2),
                    child: const SizedBox(width: 44, height: 44),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class const _Islands({
  // Whether islands 0 and 1 are one union.
  final bool united = false,
  final bool reduceMotion = false,
}) extends StatefulWidget {
  @override
  State<_Islands> createState() => _IslandsState();
}

class _IslandsState() extends State<_Islands> {
  var _ids = [0, 1, 2];

  void show(List<int> ids) => setState(() => _ids = ids);

  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF000000),
    builder: (context, _) => MotionTraitsOverride(
      reduceMotion: widget.reduceMotion,
      child: GlassScope(
        renderer: const LiquidGlassRenderer(),
        child: ColoredBox(
          color: const Color(0xFF3366CC),
          child: Center(
            child: GlassContainer(
              spacing: 12,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final id in _ids) ...[
                    // An island far from the others has no neighbour to grow
                    // out of, and materializes.
                    SizedBox(width: id == 9 ? 120 : 8),
                    GlassIsland(
                      key: ValueKey(id),
                      id: id,
                      union: widget.united && id < 2 ? 'pair' : null,
                      child: const SizedBox(width: 56, height: 44),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class const _BarIsland() extends StatefulWidget {
  @override
  State<_BarIsland> createState() => _BarIslandState();
}

class _BarIslandState() extends State<_BarIsland> {
  bool _inBar = false;

  void move({required bool inBar}) => setState(() => _inBar = inBar);

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Notes'),
      trailing: [
        if (_inBar)
          GlassBarItem(
            key: const ValueKey(#compose),
            icon: const SizedBox.square(dimension: 20),
            semanticLabel: 'Compose',
            onPressed: () {},
          ),
      ],
    ),
    child: Stack(
      children: [
        if (!_inBar)
          Positioned(
            left: 40,
            top: 300,
            width: 120,
            height: 60,
            child: Builder(
              builder: (context) => GlassIsland(
                id: #compose,
                namespace: GlassNavigationBar.maybeNamespaceOf(context),
                child: const SizedBox.expand(),
              ),
            ),
          ),
      ],
    ),
  );
}
