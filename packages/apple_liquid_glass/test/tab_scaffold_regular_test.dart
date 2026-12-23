import 'dart:math' as math;
import 'dart:ui' show Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/sidebar_glyph.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/tab_bar.dart';

// The tab sidebar passport: an 11 inch iPad Pro on iOS 27.2, its window's
// safe area 32 at the top and 20 at the bottom.
const _iPadPro13Portrait = Size(1032, 1376);
const _iPadPro11Landscape = Size(1210, 834);
const _top = 32.0;
const _bottom = 20.0;

final _padding = <String, EdgeInsets>{};
final _beside = <String, bool>{};
final _layouts = <String, GlassTabLayout?>{};

// The tab sidebar over the content in portrait and beside it from 1024
// wide in landscape, hiding into its button: where the automatic layout
// keeps the bottom bar in portrait, the layout these tests read the
// sidebar over the content in.
final _overInPortrait = GlassTabLayoutPolicy.custom((environment, size) {
  if (environment.formFactor == GlassFormFactor.phone ||
      !environment.isRegularWidth) {
    return const GlassTabLayout.bottom();
  }
  return GlassTabLayout.sidebar(
    beside: size.width >= 1024 && size.width >= size.height,
    list: size.width >= 728
        ? GlassSplitViewMode.beside
        : GlassSplitViewMode.secondaryOnly,
  );
});

class const _Page(final String name, {final bool hidesTabBar = false})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    _padding[name] = MediaQuery.paddingOf(context);
    _beside[name] = GlassSplitView.besideOf(context);
    _layouts[name] = GlassTabScaffold.maybeLayoutOf(context);
    return GlassPageScaffold(
      hidesTabBar: hidesTabBar,
      navigationBar: GlassNavigationBar(title: Text('$name bar')),
      child: ListView(
        children: [
          Center(
            child: GestureDetector(
              onTap: () => GlassTabStack.of(
                context,
              ).push(GlassPage(child: _Page('$name.next', hidesTabBar: true))),
              child: Text('$name page'),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _pump(
  WidgetTester tester,
  GlassTabController controller,
  Size size, {
  TextDirection direction = TextDirection.ltr,
  GlassSearchController? search,
  Widget? searchField,
  Widget? accessory,
  GlassTabBarAction? action,
  bool list = false,
  NotificationListenerCallback<ScrollNotification>? onScroll,
  int more = 0,
  GlassTestWindow? pose,
  GlassTabLayoutPolicy layout = const GlassTabLayoutPolicy.automatic(),
  Widget? sidebarTopBackground,
  WidgetBuilder? one,
  GlassThemeData theme = const GlassThemeData(),
  GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  Widget Function(Widget child)? wrap,
}) async {
  if (pose != null) {
    pose.apply(tester);
  } else {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    tester.view.padding = const FakeViewPadding(
      top: _top * 2,
      bottom: _bottom * 2,
    );
    addTearDown(tester.view.reset);
  }
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFFFFFFFF),
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, _) => builder(context),
      ),
      home: NotificationListener<ScrollNotification>(
        onNotification: onScroll,
        child: Directionality(
          textDirection: direction,
          child: GlassTestScope(
            theme: theme,
            traits: traits,
            child: (wrap ?? (child) => child)(
              GlassTabScaffold(
                controller: controller,
                layout: layout,
                search: search == null
                    ? null
                    : GlassTabBarSearch(controller: search, field: searchField),
                searchBuilder: search == null
                    ? null
                    : (context) => const _Page('Search'),
                bottomAccessory: accessory,
                action: action,
                sidebarTopBackground: sidebarTopBackground,
                tabs: [
                  GlassTab(
                    id: 'one',
                    icon: const SizedBox.square(dimension: 24),
                    label: const Text('One'),
                    builder: one ?? (context) => const _Page('One'),
                    detailPlaceholderBuilder: list
                        ? (context) => const Text('Nothing open')
                        : null,
                  ),
                  GlassTab(
                    id: 'two',
                    icon: const SizedBox.square(dimension: 24),
                    label: const Text('Two'),
                    builder: (context) => const _Page('Two'),
                  ),
                  for (var i = 0; i < more; i++)
                    GlassTab(
                      id: 'More $i',
                      icon: const SizedBox.square(dimension: 24),
                      label: Text('More $i'),
                      builder: (context) => _Page('More $i'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.settleMotion();
}

Finder _private(String type) =>
    find.byWidgetPredicate((widget) => '${widget.runtimeType}' == type);

Finder get _sidebar => find.byType(GlassTabSidebar);
Finder get _rows => find.byType(GlassTabSidebarRow);

// The buttons read as [label], outermost first: a GlassButton holds a
// RawGlassButton of the same label.
Finder _buttons(String label) => find.byWidgetPredicate(
  (widget) =>
      (widget is RawGlassButton && widget.semanticLabel == label) ||
      (widget is GlassButton && widget.semanticLabel == label),
);

// Where the glass of the sidebar's button and of the sidebar is drawn.
Rect _glass(WidgetTester tester) => tester
    .widget<GlassSurface>(
      find.byWidgetPredicate(
        (widget) =>
            widget is GlassSurface &&
            widget.role == GlassRole.bar &&
            widget.frame != null,
      ),
    )
    .frame!
    .value
    .rect!;

// A clock that notes each read made while the sidebar chrome builds.
base class _BuildSpyClock() extends ManualMotionClock {
  final reads = <String>[];

  @override
  double get now {
    final frames = StackTrace.current.toString().split('\n');
    final build = frames.indexWhere(
      (frame) => frame.contains('_RegularChromeState.build'),
    );
    if (build >= 0) reads.add(frames[build - 1]);
    return super.now;
  }
}

void main() {
  testWidgets('a page reads the layout its scaffold chose for the size', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      layout: _overInPortrait,
    );
    expect(_layouts['One']?.placement, GlassTabPlacement.sidebar);
    expect(_layouts['One']?.sidebarBeside, isTrue);
    await _pump(
      tester,
      controller,
      _iPadPro13Portrait,
      layout: _overInPortrait,
    );
    expect(_layouts['One']?.placement, GlassTabPlacement.sidebar);
    expect(_layouts['One']?.sidebarBeside, isFalse);
    await _pump(tester, controller, const Size(402, 874));
    expect(_layouts['One']?.placement, GlassTabPlacement.bottom);
  });

  testWidgets('on an iPad in portrait the automatic layout keeps the tab bar '
      'at the bottom, laid out wide, where UIKit puts a bar at the top', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro13Portrait);
    expect(find.byType(GlassFloatingTabBar), findsOneWidget);
    expect(_sidebar, findsNothing);
    expect(scaffoldSidebarButton, findsNothing);
    final bar = tester.getRect(find.byType(RawGlassSelector));
    expect(bar.height, 44);
    expect(bar.bottom, _iPadPro13Portrait.height - 20);
    expect(bar.center.dx, moreOrLessEquals(_iPadPro13Portrait.width / 2));
    expect(_padding['One']!.top, _top);
  });

  testWidgets("the sidebar button takes the theme's tab bar style", (
    tester,
  ) async {
    const red = Color(0xFFFF0000);
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro13Portrait,
      layout: _overInPortrait,
      theme: const GlassThemeData(
        styles: [
          GlassTabBarStyle(foregroundColor: WidgetStatePropertyAll(red)),
        ],
      ),
    );
    expect(
      IconTheme.of(tester.element(find.byType(GlassSidebarGlyph).first)).color,
      red,
    );
  });

  testWidgets('the sidebar button shows the sidebar over the content, which '
      'it dims, and a tap on the dimming hides it', (tester) async {
    final semantics = tester.ensureSemantics();
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    var heard = 0;
    controller.addListener(() => heard++);
    await _pump(
      tester,
      controller,
      _iPadPro13Portrait,
      layout: _overInPortrait,
    );
    tester.semantics.tap(find.semantics.byLabel('Show Sidebar').first);
    await tester.settleMotion();
    expect(controller.sidebarShown, isTrue);
    expect(heard, 1);
    expect(scaffoldSidebarButton, findsNothing);
    expect(
      tester.getRect(_sidebar),
      const Rect.fromLTWH(0, 0, 280, 1376),
    );
    expect(
      tester.getRect(_rows.first),
      const Rect.fromLTWH(20, _top + 63, 244, 44),
    );
    expect(tester.getRect(_rows.at(1)).top, _top + 63 + 44);
    expect(
      _padding['One']!.top,
      _top,
      reason: 'a sidebar over the content leaves its safe area alone',
    );
    await tester.tapAt(const Offset(700, 700));
    await tester.settleMotion();
    expect(controller.sidebarShown, isFalse);
    expect(_sidebar, findsNothing);
    expect(scaffoldSidebarButton, findsOneWidget);
    semantics.dispose();
  });

  testWidgets("the sidebar's morph keeps its delayed stage to itself: a "
      'MotionLayout changed with the sidebar starts at once on the '
      "app's spring", (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    final ids = ValueNotifier(['a', 'b']);
    addTearDown(ids.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro13Portrait,
      layout: _overInPortrait,
      one: (context) => ValueListenableBuilder(
        valueListenable: ids,
        builder: (context, ids, _) => Align(
          alignment: Alignment.topLeft,
          child: MotionLayout(
            layoutBuilder: (context, children) => Column(
              mainAxisSize: MainAxisSize.min,
              children: children,
            ),
            children: [
              for (final id in ids)
                SizedBox(key: ValueKey(id), width: 100, height: 40),
            ],
          ),
        ),
      ),
    );
    double top() => tester.getTopLeft(find.byKey(const ValueKey('b'))).dy;
    for (final shown in [true, false]) {
      final from = top();
      withSpring(Spring.smooth, () {
        controller.sidebarShown = shown;
        ids.value = ids.value.reversed.toList();
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 48));
      expect(
        (top() - from).abs(),
        greaterThan(4),
        reason: 'shown: $shown',
      );
      await tester.settleMotion();
    }
  });

  testWidgets("the sidebar's morph takes Reduce Motion from the traits of "
      "its place: an app override, a MotionTraitsOverride or the platform's "
      'report', (tester) async {
    Future<(Rect, Rect)> morph({
      GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
      Widget Function(Widget child)? wrap,
    }) async {
      final controller = GlassTabController();
      addTearDown(controller.dispose);
      await _pump(
        tester,
        controller,
        _iPadPro13Portrait,
        layout: _overInPortrait,
        traits: traits,
        wrap: wrap,
      );
      controller.sidebarShown = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final early = _glass(tester);
      await tester.settleMotion();
      final settled = _glass(tester);
      await tester.pumpWidget(const SizedBox());
      return (early, settled);
    }

    bool settles((Rect, Rect) morphed) =>
        (morphed.$1.top - morphed.$2.top).abs() < 0.5 &&
        (morphed.$1.height - morphed.$2.height).abs() < 0.5;

    expect(settles(await morph()), isFalse);
    expect(
      settles(
        await morph(traits: const GlassTraitsOverrideData(reduceMotion: true)),
      ),
      isTrue,
    );
    expect(
      settles(
        await morph(
          wrap: (child) =>
              MotionTraitsOverride(reduceMotion: true, child: child),
        ),
      ),
      isTrue,
    );
    // Where GlassPlatformScope writes the platform's report, macOS's Reduce
    // Motion among it (platform_scope_test).
    expect(
      settles(
        await morph(
          wrap: (child) =>
              MotionPlatformTraits(reduceMotion: true, child: child),
        ),
      ),
      isTrue,
    );
  });

  testWidgets('a row of the sidebar selects its tab, and over the content '
      'leaves the sidebar up', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro13Portrait,
      layout: _overInPortrait,
    );
    controller.sidebarShown = true;
    await tester.settleMotion();
    await tester.tap(find.descendant(of: _sidebar, matching: find.text('Two')));
    await tester.settleMotion();
    expect(controller.selectedTab, 'two');
    expect(find.text('Two page'), findsOneWidget);
    expect(_sidebar, findsOneWidget);
  });

  testWidgets("the band above the sidebar's rows takes every hit its "
      'button leaves, and the app fills it, as a bar does', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    const grip = Key('grip');
    final background = GestureDetector(
      key: grip,
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) {},
      child: const SizedBox.expand(),
    );
    void probe(String name) {
      final band = tester.getRect(find.byKey(grip));
      expect(band.height, greaterThan(_top), reason: name);
      final button = tester.getRect(
        _buttons(
          (controller.sidebarShown ?? true) ? 'Hide Sidebar' : 'Show Sidebar',
        ).first,
      );
      final listener = tester.renderObject(
        find.descendant(of: find.byKey(grip), matching: find.byType(Listener)),
      );
      for (final y in [band.top + 2, band.center.dy, band.bottom - 2]) {
        for (var x = band.left + 8; x < band.right; x += 16) {
          final at = Offset(x, y);
          if (button.contains(at)) continue;
          final hit = tester.hitTestOnBinding(at);
          expect(
            hit.path.map((entry) => entry.target),
            contains(listener),
            reason: '$name at $at',
          );
        }
      }
    }

    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      more: 20,
      sidebarTopBackground: background,
    );
    probe('beside');
    await tester.drag(find.text('More 5'), const Offset(0, -300));
    await tester.settleMotion();
    final band = tester.getRect(find.byKey(grip));
    final under = tester.getRect(_rows.at(3));
    expect(under.top, lessThan(band.bottom - 10), reason: 'a row under it');
    await tester.tapAt(Offset(under.center.dx, band.bottom - 5));
    await tester.settleMotion();
    expect(
      controller.selectedTab,
      isNull,
      reason: 'the row under the band is not hit',
    );

    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      direction: TextDirection.rtl,
      sidebarTopBackground: background,
    );
    probe('beside, right to left');

    await _pump(
      tester,
      controller,
      _iPadPro13Portrait,
      layout: _overInPortrait,
      sidebarTopBackground: background,
    );
    await tester.tap(scaffoldSidebarButton);
    await tester.settleMotion();
    probe('over the content');
  });

  testWidgets('a sidebar that loses tabs asks no frame of a row gone', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11Landscape, more: 6);
    await _pump(tester, controller, _iPadPro11Landscape);
    expect(tester.takeException(), isNull);
    expect(_rows, findsNWidgets(2));
  });

  testWidgets('from 1100 wide the sidebar stands beside the content, whose '
      'safe area and bars start past it', (tester) async {
    final semantics = tester.ensureSemantics();
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11Landscape);
    expect(scaffoldSidebarButton, findsNothing);
    expect(find.semantics.byLabel('Hide Sidebar'), findsOneWidget);
    expect(tester.getRect(_sidebar), const Rect.fromLTWH(0, 0, 280, 834));
    expect(_padding['One']!.left, 280);
    expect(_padding['One']!.top, _top);
    expect(
      tester.getCenter(find.text('One bar')).dx,
      moreOrLessEquals(280 + (1210 - 280) / 2, epsilon: 1),
      reason: 'the title centers on the content beside the sidebar',
    );

    tester.semantics.tap(find.semantics.byLabel('Hide Sidebar'));
    await tester.settleMotion();
    expect(controller.sidebarShown, isFalse);
    expect(_sidebar, findsNothing);
    expect(scaffoldSidebarButton, findsOneWidget);
    expect(_padding['One']!.left, 0);
    expect(_padding['One']!.top, _top);
    semantics.dispose();
  });

  testWidgets('the search page beside the sidebar starts past it', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await _pump(tester, controller, _iPadPro11Landscape, search: search);
    search.openView();
    await tester.settleMotion();
    expect(_padding['Search']!.left, 280);
  });

  testWidgets('a change between over and beside forgets what the hand '
      'chose, as UIKit shows the sidebar on a rotation to landscape', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      layout: _overInPortrait,
    );
    controller.sidebarShown = false;
    await tester.settleMotion();
    expect(_sidebar, findsNothing);
    await _pump(
      tester,
      controller,
      _iPadPro13Portrait,
      layout: _overInPortrait,
    );
    expect(controller.sidebarShown, isNull);
    expect(_sidebar, findsNothing);
    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      layout: _overInPortrait,
    );
    expect(_sidebar, findsOneWidget);
  });

  testWidgets('a phone in landscape, an iPhone Duo open flat and iPad '
      'windows too narrow for a sidebar beside the content keep the bar at '
      'the bottom', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    for (final pose in [
      GlassTestWindows.iPhoneLandscape,
      GlassTestWindows.duoInnerClassic,
      GlassTestWindows.iPadWindowShortRegular,
      GlassTestWindows.iPadWindowCompactWidest,
    ]) {
      await _pump(tester, controller, pose.size, pose: pose);
      expect(find.byType(GlassFloatingTabBar), findsOneWidget, reason: '$pose');
      expect(_sidebar, findsNothing, reason: '$pose');
    }
  });

  testWidgets("a row of the sidebar selects its tab, the search's row opens "
      "the search, and a tab's row closes it", (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await _pump(tester, controller, _iPadPro11Landscape, search: search);
    await tester.tap(find.descendant(of: _sidebar, matching: find.text('Two')));
    await tester.settleMotion();
    expect(controller.selectedTab, 'two');
    expect(find.text('Two page'), findsOneWidget);
    await tester.tap(
      find.descendant(of: _sidebar, matching: find.text('Search')),
    );
    await tester.settleMotion();
    expect(search.isOpen, isTrue);
    expect(find.text('Search page'), findsOneWidget);
    expect(find.text('Two page'), findsNothing);
    expect(
      find.byType(GlassSearchField),
      findsOneWidget,
      reason: "the search page's bar holds the field",
    );
    await tester.enterText(find.byType(EditableText), 'two');
    await tester.settleMotion();
    expect(search.text, 'two');
    await tester.tap(find.descendant(of: _sidebar, matching: find.text('One')));
    await tester.settleMotion();
    expect(search.isOpen, isFalse);
    expect(controller.selectedTab, 'one');
    expect(find.text('One page'), findsOneWidget);
  });

  testWidgets("the search page's bar holds the app's search field", (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    final node = FocusNode(debugLabel: 'app field');
    addTearDown(node.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      search: search,
      searchField: GlassSearchField(
        controller: search,
        focusNode: node,
        placeholder: 'Find plants',
      ),
    );
    await tester.tap(
      find.descendant(of: _sidebar, matching: find.text('Search')),
    );
    await tester.settleMotion();
    expect(find.text('Find plants'), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode,
      same(node),
    );
    await tester.enterText(find.byType(EditableText), 'fern');
    expect(search.text, 'fern');
  });

  group("the search page's stacked field", () {
    Finder close() => find.bySemanticsLabel('Close');
    final field = find.byType(GlassSearchField);
    Rect fieldRect(WidgetTester tester) => tester.getRect(field);
    bool focused(WidgetTester tester) => tester
        .widget<EditableText>(find.byType(EditableText))
        .focusNode
        .hasFocus;

    Future<Rect> openPage(
      WidgetTester tester,
      GlassTabController controller,
      GlassSearchController search,
    ) async {
      await _pump(tester, controller, _iPadPro11Landscape, search: search);
      await tester.tap(
        find.descendant(of: _sidebar, matching: find.text('Search')),
      );
      await tester.settleMotion();
      expect(search.isOpen, isTrue);
      expect(find.text('Search page'), findsOneWidget);
      return fieldRect(tester);
    }

    testWidgets('rests as the page opens and presents on a tap', (
      tester,
    ) async {
      final controller = GlassTabController();
      addTearDown(controller.dispose);
      final search = GlassSearchController();
      addTearDown(search.dispose);
      final rest = await openPage(tester, controller, search);
      expect(close().hitTestable(), findsNothing);
      expect(focused(tester), isFalse);
      await tester.tap(field);
      await tester.settleMotion();
      expect(focused(tester), isTrue);
      expect(close().hitTestable(), findsOneWidget);
      expect(fieldRect(tester).top, lessThan(rest.top));
    });

    testWidgets('its close button and Escape end the search and keep the '
        'page', (tester) async {
      final controller = GlassTabController();
      addTearDown(controller.dispose);
      final search = GlassSearchController();
      addTearDown(search.dispose);
      final rest = await openPage(tester, controller, search);
      for (final viaEscape in [false, true]) {
        await tester.tap(field);
        await tester.settleMotion();
        expect(close().hitTestable(), findsOneWidget, reason: '$viaEscape');
        await tester.enterText(find.byType(EditableText), 'two');
        await tester.settleMotion();
        if (viaEscape) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        } else {
          await tester.tap(close().hitTestable());
        }
        await tester.settleMotion();
        expect(search.isOpen, isTrue, reason: '$viaEscape');
        expect(find.text('Search page'), findsOneWidget, reason: '$viaEscape');
        expect(search.text, isEmpty, reason: '$viaEscape');
        expect(fieldRect(tester), rest, reason: '$viaEscape');
        expect(close().hitTestable(), findsNothing, reason: '$viaEscape');
      }
    });

    testWidgets('left presented for another row, rests when the page opens '
        'again', (tester) async {
      final controller = GlassTabController();
      addTearDown(controller.dispose);
      final search = GlassSearchController();
      addTearDown(search.dispose);
      final rest = await openPage(tester, controller, search);
      await tester.tap(field);
      await tester.settleMotion();
      expect(close().hitTestable(), findsOneWidget);
      await tester.tap(
        find.descendant(of: _sidebar, matching: find.text('One')),
      );
      await tester.settleMotion();
      expect(search.isOpen, isFalse);
      await tester.tap(
        find.descendant(of: _sidebar, matching: find.text('Search')),
      );
      await tester.pump();
      for (var i = 0; i < 60; i++) {
        expect(fieldRect(tester), rest, reason: '$i');
        await tester.pump(glassPumpStep);
      }
      expect(search.isOpen, isTrue);
      expect(close().hitTestable(), findsNothing);
      expect(focused(tester), isFalse);
    });
  });

  testWidgets('the tab chosen is flagged selected in the bar and in the '
      'sidebar', (tester) async {
    final semantics = tester.ensureSemantics();
    final controller = GlassTabController(initialTab: 'two');
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro13Portrait);
    bool selected(String label) =>
        find.semantics
            .byLabel(label)
            .evaluate()
            .single
            .flagsCollection
            .isSelected ==
        Tristate.isTrue;
    expect(find.byType(GlassFloatingTabBar), findsOneWidget);
    expect(selected('Two'), isTrue);
    expect(selected('One'), isFalse);
    await _pump(tester, controller, _iPadPro11Landscape);
    expect(_sidebar, findsOneWidget);
    expect(selected('Two'), isTrue);
    expect(selected('One'), isFalse);
    semantics.dispose();
  });

  testWidgets('the selected row is a gray pill while the list tab shows its '
      'list column, and a tint pill otherwise', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(tester, controller, _iPadPro11Landscape, list: true);
    Color? pill(String label) {
      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.ancestor(of: find.text(label), matching: _rows),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      return (box.decoration as ShapeDecoration).color;
    }

    expect(pill('One'), const Color(0x14747480));
    expect(pill('Two'), isNull);
    await tester.tap(find.descendant(of: _sidebar, matching: find.text('Two')));
    await tester.settleMotion();
    expect(pill('Two')?.toARGB32(), GlassColors.systemBlue.color.toARGB32());
    expect(pill('One'), isNull);
  });

  testWidgets("a page open beside a list tab's list knows it stands "
      'beside it, and not while the list is hidden', (tester) async {
    for (final list in [
      GlassSplitViewMode.beside,
      GlassSplitViewMode.secondaryOnly,
    ]) {
      final controller = GlassTabController();
      addTearDown(controller.dispose);
      await _pump(
        tester,
        controller,
        _iPadPro11Landscape,
        list: true,
        layout: GlassTabLayoutPolicy.custom(
          (environment, size) =>
              GlassTabLayout.sidebar(beside: true, list: list),
        ),
      );
      GlassTabStack.of(
        tester.element(find.text('One page', skipOffstage: false)),
      ).push(const GlassPage(child: _Page('One.next')));
      await tester.settleMotion();
      expect(
        _beside['One.next'],
        list == GlassSplitViewMode.beside,
        reason: '$list',
      );
    }
  });

  testWidgets('right to left, the sidebar stands at the right', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      direction: TextDirection.rtl,
    );
    expect(
      tester.getRect(_sidebar),
      const Rect.fromLTWH(1210 - 280, 0, 280, 834),
    );
    expect(
      tester.getRect(_rows.first),
      const Rect.fromLTWH(1210 - 20 - 244, _top + 63, 244, 44),
    );
    expect(_padding['One']!.right, 280);
    expect(_padding['One']!.left, 0);
  });

  testWidgets('the accessory stands 20 above the bottom in the middle of the '
      'content', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      accessory: const SizedBox(width: 147, height: 20, child: Text('Now')),
    );
    final accessory = tester.getRect(
      find.ancestor(
        of: find.text('Now'),
        matching: _private('_RegularAccessory'),
      ),
    );
    expect(accessory.height, 64);
    expect(accessory.width, 187);
    expect(accessory.bottom, 834 - 20);
    expect(accessory.center.dx, 280 + (1210 - 280) / 2);
    expect(_padding['One']!.bottom, 84);
  });

  testWidgets('a sidebar over the content leaves the accessory undimmed, in '
      'the middle of what the sidebar leaves of the content', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    var taps = 0;
    // The tab bar minimize passport's 11 inch iPad Pro in portrait.
    await _pump(
      tester,
      controller,
      const Size(834, 1210),
      layout: _overInPortrait,
      accessory: GestureDetector(
        onTap: () => taps++,
        child: const SizedBox(width: 147, height: 20, child: Text('Now')),
      ),
    );
    controller.sidebarShown = true;
    await tester.settleMotion();
    expect(tester.getRect(_sidebar), const Rect.fromLTWH(0, 0, 280, 1210));
    final accessory = tester.getRect(
      find.ancestor(
        of: find.text('Now'),
        matching: _private('_RegularAccessory'),
      ),
    );
    expect(accessory.size, const Size(187, 64));
    expect(accessory.top, 1210 - _bottom - 64);
    expect(accessory.center.dx, 280 + (834 - 280) / 2);

    await tester.tap(find.text('Now'));
    await tester.settleMotion();
    expect(taps, 1);
    expect(controller.sidebarShown, isTrue);
  });

  testWidgets("the sidebar's button stands 10 from the sidebar's trailing "
      'side beside the content and 16 over it', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    Rect button() => tester.getRect(_buttons('Hide Sidebar').first);
    await _pump(tester, controller, _iPadPro11Landscape);
    expect(button(), const Rect.fromLTWH(226, _top, 44, 44));

    await _pump(
      tester,
      controller,
      _iPadPro13Portrait,
      layout: _overInPortrait,
    );
    controller.sidebarShown = true;
    await tester.settleMotion();
    expect(button(), const Rect.fromLTWH(220, _top, 44, 44));
  });

  testWidgets('the accessory stands clear of a band where the system takes '
      'touches first', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    tester.view.systemGestureInsets = const FakeViewPadding(bottom: 48 * 2);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48 * 2);
    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      accessory: const SizedBox(width: 147, height: 20, child: Text('Now')),
    );
    final accessory = tester.getRect(
      find.ancestor(
        of: find.text('Now'),
        matching: _private('_RegularAccessory'),
      ),
    );
    expect(accessory.bottom, 834 - 48);
    expect(_padding['One']!.bottom, 48 + 64);
  });

  testWidgets('the action is a row at the end of the sidebar', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    var pressed = 0;
    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      action: GlassTabBarAction(
        icon: const SizedBox.square(dimension: 20),
        semanticLabel: 'Compose',
        onPressed: () => pressed++,
      ),
    );
    expect(_buttons('Compose'), findsOneWidget);
    expect(
      find.descendant(of: _sidebar, matching: _buttons('Compose')),
      findsOneWidget,
      reason: 'the action is a row of the sidebar, not a circle',
    );
    final row = find.ancestor(of: find.text('Compose'), matching: _rows);
    expect(tester.getRect(row).top, _top + 63 + 2 * 44);
    await tester.tap(row);
    expect(pressed, 1);
  });

  testWidgets('a scroll of a sidebar of many tabs is not a scroll of the '
      'content', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    final scrolled = <ScrollNotification>[];
    await _pump(
      tester,
      controller,
      _iPadPro11Landscape,
      onScroll: (notification) {
        scrolled.add(notification);
        return false;
      },
      more: 20,
    );
    scrolled.clear();
    await tester.drag(_sidebar, const Offset(0, -200));
    await tester.settleMotion();
    expect(scrolled, isEmpty);
    await tester.drag(find.text('One page'), const Offset(0, 200));
    await tester.settleMotion();
    expect(scrolled, isNotEmpty, reason: 'the content scroll goes up');
  });

  testWidgets('the sidebar chrome retargets no motion while it builds', (
    tester,
  ) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    final clock = _BuildSpyClock();
    tester.view.physicalSize = _iPadPro13Portrait * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MotionClockScope(
        clock: clock,
        child: WidgetsApp(
          color: const Color(0xFFFFFFFF),
          pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, _, _) => builder(context),
          ),
          home: Directionality(
            textDirection: TextDirection.ltr,
            child: GlassTestScope(
              child: GlassTabScaffold(
                controller: controller,
                layout: _overInPortrait,
                tabs: [
                  for (final name in ['One', 'Two'])
                    GlassTab(
                      id: name,
                      icon: const SizedBox.square(dimension: 24),
                      label: Text(name),
                      builder: (context) => _Page(name),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runMotionClock(clock, const Duration(seconds: 1));
    clock.reads.clear();
    controller.sidebarShown = true;
    await tester.runMotionClock(clock, const Duration(seconds: 1));
    controller.sidebarShown = false;
    await tester.runMotionClock(clock, const Duration(seconds: 1));
    expect(_glass(tester), tester.getRect(scaffoldSidebarButton));
    expect(clock.reads, isEmpty);
  });

  testWidgets("the glass of the sidebar's button morphs into the sidebar, "
      'across first and down 0.105 s later, and back, up first and across '
      '0.13 s later', (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro13Portrait,
      layout: _overInPortrait,
    );
    final bar = tester.getRect(scaffoldSidebarButton);
    expect(_glass(tester), bar);
    const sidebar = Rect.fromLTWH(0, 0, 280, 1376);

    controller.sidebarShown = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    var now = _glass(tester);
    expect(now.left, lessThan(bar.left));
    expect(now.width, isNot(bar.width));
    expect(now.top, bar.top, reason: 'down waits 0.105 s');
    expect(now.height, bar.height);
    expect(
      scaffoldSidebarButton,
      findsOneWidget,
      reason: 'both stand while it moves',
    );
    expect(_sidebar, findsOneWidget);

    await tester.pump(const Duration(milliseconds: 140));
    now = _glass(tester);
    expect(now.top, inExclusiveRange(sidebar.top, bar.top));
    expect(now.height, inExclusiveRange(bar.height, sidebar.height));
    await tester.settleMotion();
    expect(_glass(tester), sidebar);
    expect(scaffoldSidebarButton, findsNothing);

    controller.sidebarShown = false;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    now = _glass(tester);
    expect(now.height, lessThan(sidebar.height));
    expect(now.left, sidebar.left, reason: 'across waits 0.13 s');
    expect(now.width, sidebar.width);
    await tester.pump(const Duration(milliseconds: 140));
    now = _glass(tester);
    expect(now.left, inExclusiveRange(sidebar.left, bar.left));
    await tester.settleMotion();
    expect(_glass(tester), bar);
    expect(_sidebar, findsNothing);
  });

  testWidgets('a hide before the sidebar starts down drops the down stage: '
      "the glass goes back across at the button's height", (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      controller,
      _iPadPro13Portrait,
      layout: _overInPortrait,
    );
    final bar = tester.getRect(scaffoldSidebarButton);
    controller.sidebarShown = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    controller.sidebarShown = false;
    await tester.pump();
    var tallest = 0.0;
    for (var i = 0; i < 90; i++) {
      await tester.pump(glassPumpStep);
      tallest = math.max(tallest, _glass(tester).height);
    }
    expect(tallest, bar.height);
    expect(_glass(tester), bar);
    expect(_sidebar, findsNothing);
    expect(scaffoldSidebarButton, findsOneWidget);
  });

  testWidgets("the search page keeps the bottom bar's field alone, and a "
      "change of chrome keeps the page's state", (tester) async {
    final controller = GlassTabController();
    addTearDown(controller.dispose);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await _pump(tester, controller, const Size(874, 402), search: search);
    search.openView();
    await tester.settleMotion();
    expect(find.text('Search page'), findsOneWidget);
    expect(find.byType(GlassSearchField), findsOneWidget);

    final page = find.ancestor(
      of: find.text('Search page'),
      matching: find.byType(Scrollable),
    );
    final state = tester.state(page.first);
    await _pump(tester, controller, _iPadPro13Portrait, search: search);
    expect(find.byType(GlassSearchField), findsOneWidget);
    expect(tester.state(page.first), same(state));
    await _pump(tester, controller, const Size(402, 874), search: search);
    expect(tester.state(page.first), same(state));
  });
}
