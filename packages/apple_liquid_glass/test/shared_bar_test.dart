import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'conformance/harness.dart' show globalRect;
import 'motion/fixtures/work_meter.dart';
import 'support/bar_items.dart';

Widget _app(
  GlobalKey<NavigatorState> navigator,
  Widget home, {
  GlassTestKeyboard? keyboardReader,
}) => WidgetsApp(
  navigatorKey: navigator,
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(padding: const EdgeInsets.only(top: 62, bottom: 34)),
    child: GlassTestScope(
      keyboardReader: keyboardReader,
      child: child!,
    ),
  ),
  home: home,
);

Widget _page(String title, {List<GlassBarEntry> trailing = const []}) =>
    GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: Text(title),
        trailing: trailing,
      ),
      child: const ColoredBox(color: Color(0xFFFFFFFF)),
    );

class const _BarPage(String name) extends Page<void> {
  this : super(name: name);

  @override
  Route<void> createRoute(BuildContext context) => switch (name) {
    'Foreign' => PageRouteBuilder<void>(
      settings: this,
      pageBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFFFFFFF)),
    ),
    final name => GlassPageRoute<void>(
      settings: this,
      builder: (_) => _page(name!, trailing: [barIcon(name)]),
    ),
  };
}

// The view of a navigator's navigation bar; its toolbar has a view of its
// own.
final _navigationBar = find.byWidgetPredicate(
  (widget) => widget is GlassBarView && widget.kind != GlassBarKind.toolbar,
);

// The opacity of each glass body the navigation bar's islands draw now,
// leaving ones included, under the fade of the bar's band.
List<double> _barBodies(WidgetTester tester) {
  final containers = find.descendant(
    of: _navigationBar,
    matching: find.byType(GlassContainer),
  );
  final probes = tester.probeGlassContainers(containers);
  return [
    for (final (i, element) in containers.evaluate().indexed)
      for (final body in probes[i].bodies)
        if (body.frame.rect != Rect.zero) body.opacity * _fadeAbove(element),
  ];
}

// Where each union body of the navigation bar's islands draws now, its
// lift's scale included, in global coordinates.
List<Rect> _barUnions(WidgetTester tester) => [
  for (final probe in tester.probeGlassContainers(
    find.descendant(of: _navigationBar, matching: find.byType(GlassContainer)),
  ))
    for (final body in probe.unions)
      if (body.frame.rect != null && body.isShown) body.scaledRect,
];

double _fadeAbove(Element element) {
  var fade = 1.0;
  element.visitAncestorElements((ancestor) {
    if (ancestor.widget case MotionTransition(:final opacity?)) {
      fade *= opacity.value;
    }
    return ancestor.widget is! GlassBarView;
  });
  return fade;
}

void main() {
  testWidgets("a navigator's toolbar stays at the bottom under the keyboard "
      "as the platform announces it and once it rests, as UIKit's does "
      '(toolbar passport, which height when)', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final reader = GlassTestKeyboard();
    await tester.pumpWidget(
      _app(
        GlobalKey<NavigatorState>(),
        GlassPageScaffold(
          toolbar: GlassToolbar(items: [barIcon('edit')]),
          child: const ColoredBox(color: Color(0xFFFFFFFF)),
        ),
        keyboardReader: reader,
      ),
    );
    await tester.settleMotion();
    double item() => tester.getCenter(find.byKey(const Key('edit'))).dy;
    expect(item(), 874 - 28 - 24);
    reader.announce(
      const GlassKeyboard(
        phase: GlassKeyboardPhase.showing,
        restHeight: 336,
        duration: Duration(milliseconds: 250),
      ),
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 40 * 3);
    await tester.pump();
    expect(item(), 874 - 28 - 24);
    tester.view.viewInsets = const FakeViewPadding(bottom: 336 * 3);
    await tester.settleMotion();
    expect(item(), 874 - 28 - 24);
  });

  testWidgets('a navigator that starts with two glass pages shows the top '
      "page's bar with a back button to the one below", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, child) => GlassTestScope(
          child: Navigator(
            onGenerateInitialRoutes: (navigator, name) => [
              GlassPageRoute<void>(builder: (_) => _page('Home')),
              GlassPageRoute<void>(
                builder: (_) => _page('Next', trailing: [barIcon('share')]),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.bySemanticsLabel('Home'), findsOneWidget);
    expect(tester.getCenter(find.byKey(const Key('share'))).dx, 364);
    semantics.dispose();
  });

  testWidgets('a large title in the bar of a page with a back button '
      'starts past the button', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, child) => GlassTestScope(
          child: Navigator(
            onGenerateInitialRoutes: (navigator, name) => [
              GlassPageRoute<void>(builder: (_) => _page('Home')),
              GlassPageRoute<void>(
                builder: (_) => const GlassPageScaffold(
                  navigationBar: GlassNavigationBar(
                    largeTitle: Text('Library'),
                    largeTitleInBar: true,
                  ),
                  child: ColoredBox(color: Color(0xFFFFFFFF)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final back = tester.getRect(find.bySemanticsLabel('Home'));
    final title = tester.getRect(find.text('Library'));
    expect(title.left, greaterThan(back.right));
    semantics.dispose();
  });

  testWidgets('leading items replace the back button, or follow it in a '
      'capsule of their own with leadingSupplementsBackButton', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    Future<void> show({required bool supplements}) async {
      await tester.pumpWidget(
        WidgetsApp(
          key: ValueKey(supplements),
          color: const Color(0xFF000000),
          builder: (context, child) => GlassTestScope(
            child: Navigator(
              onGenerateInitialRoutes: (navigator, name) => [
                GlassPageRoute<void>(builder: (_) => _page('Home')),
                GlassPageRoute<void>(
                  builder: (_) => GlassPageScaffold(
                    navigationBar: GlassNavigationBar(
                      title: const Text('Next'),
                      leading: [barIcon('edit')],
                      leadingSupplementsBackButton: supplements,
                    ),
                    child: const ColoredBox(color: Color(0xFFFFFFFF)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.settleMotion();
    }

    await show(supplements: false);
    expect(find.bySemanticsLabel('Home'), findsNothing);
    final alone = tester.getCenter(find.byKey(const Key('edit'))).dx;

    await show(supplements: true);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Home')),
      isSemantics(isButton: true),
    );
    final back = tester.getSemantics(find.bySemanticsLabel('Home')).rect;
    final edit = tester.getCenter(find.byKey(const Key('edit'))).dx;
    expect(edit, greaterThan(alone + back.width));
    semantics.dispose();
  });

  testWidgets("a page-based navigator shows the top page's bar with a back "
      'button to the page under it, from its first pages and after pages it '
      'adds or removes in one update', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    final names = ValueNotifier<List<String>>(['Home', 'Inbox']);
    addTearDown(names.dispose);
    void expectBackTo(String below) => expect(
      tester.getSemantics(find.bySemanticsLabel(below)),
      isSemantics(isButton: true),
    );
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, child) => GlassTestScope(
          child: ValueListenableBuilder<List<String>>(
            valueListenable: names,
            builder: (context, shown, _) => Navigator(
              pages: [for (final name in shown) _NamedPage(name)],
              onDidRemovePage: (page) =>
                  names.value = [...names.value]..remove(page.name),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expectBackTo('Home');

    names.value = ['Home', 'Inbox', 'Thread', 'Reply'];
    await tester.settleMotion();
    expect(find.bySemanticsLabel('Reply'), findsOneWidget);
    expectBackTo('Thread');

    names.value = ['Home', 'Inbox'];
    await tester.settleMotion();
    expect(find.bySemanticsLabel('Inbox'), findsOneWidget);
    expectBackTo('Home');
    semantics.dispose();
  });

  testWidgets('pages share one bar: its capsules stay while the page '
      'slides, and the pushed page gets a back button named after the page '
      'below', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(navigator, _page('Home', trailing: [barIcon('plus')])),
    );
    await tester.pump();
    expect(_navigationBar, findsOneWidget);
    expect(tester.getCenter(find.byKey(const Key('plus'))).dx, 364);

    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => _page('Next', trailing: [barIcon('share')]),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpMotionFrames(4);
    expect(_navigationBar, findsOneWidget);
    expect(
      tester.getCenter(find.text('Next')).dx,
      greaterThan(201),
      reason: 'the page is still sliding in',
    );
    await tester.settleMotion();
    expect(_navigationBar, findsOneWidget);
    expect(tester.getCenter(find.byKey(const Key('share'))).dx, 364);
    expect(find.byKey(const Key('plus')), findsNothing);
    final back = find.bySemanticsLabel('Home');
    expect(back, findsOneWidget);
    final backRect = globalRect(tester, tester.getSemantics(back));
    expect(backRect.left, closeTo(16, 0.01));

    await tester.tapAt(backRect.center);
    await tester.settleMotion();
    expect(find.text('Next'), findsNothing);
    expect(tester.getCenter(find.byKey(const Key('plus'))).dx, 364);
    expect(
      find.bySemanticsLabel('Home'),
      findsOneWidget,
      reason: 'the title alone: the back button left',
    );
  });

  testWidgets('a pop in the same frame as the push waits for it: the page '
      'and the bar come in in full, then go back from rest, as iOS queues '
      'them', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(navigator, _page('Home', trailing: [barIcon('plus')])),
    );
    await tester.pump();
    String? result;
    unawaited(
      navigator.currentState!
          .push(
            GlassPageRoute<String>(
              builder: (_) => KeyedSubtree(
                key: const Key('next'),
                child: _page('Next', trailing: [barIcon('share')]),
              ),
            ),
          )
          .then((value) => result = value),
    );
    navigator.currentState!.pop('done');
    await tester.pump();
    final next = find.byKey(const Key('next'));
    // The bar where the page stands nearest full screen.
    var nearest = double.infinity;
    Rect? share;
    Rect? plus;
    var frames = 0;
    for (; frames < 150 && next.evaluate().isNotEmpty; frames++) {
      await tester.pump(glassPumpStep);
      if (next.evaluate().isEmpty) break;
      final left = tester.getRect(next).left;
      if (left.abs() < nearest) {
        nearest = left.abs();
        share = tester.getRect(find.byKey(const Key('share')));
        plus = tester.getRect(find.byKey(const Key('plus')));
      }
    }
    expect(nearest, lessThan(0.5), reason: 'the push ran in full');
    expect(share!.center.dx, moreOrLessEquals(364, epsilon: 0.5));
    expect(share.width, moreOrLessEquals(22, epsilon: 0.5));
    expect(plus!.width, lessThan(5), reason: 'the bar left the page below');
    expect(frames, greaterThan(40), reason: 'the pop ran after the push');
    await tester.settleMotion();
    expect(next, findsNothing);
    expect(tester.getSize(find.byKey(const Key('plus'))).width, 22);
    expect(result, 'done');
  });

  testWidgets('a page pushed while the page below goes back takes the back '
      'button that was leaving, in one place, named after the page below', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator, _page('Home')));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('First')),
      ),
    );
    await tester.settleMotion();
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('Second')),
      ),
    );
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(tester.takeException(), isNull);
    await tester.settleMotion();
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
    final back = find.bySemanticsLabel('Home');
    expect(back, findsOneWidget);
    expect(
      globalRect(tester, tester.getSemantics(back)).left,
      closeTo(16, 0.01),
    );
    expect(
      _barBodies(tester),
      [1.0],
      reason: 'one glass body, as a push from rest leaves the bar',
    );
    expect(_barUnions(tester), [const Rect.fromLTRB(16, 62, 60, 106)]);
  });

  testWidgets('a page without a bar slides the whole bar a width aside with '
      'it, out on its push and in on its pop; a page with one over it brings '
      'its bar in from the other side', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(navigator, _page('Home', trailing: [barIcon('plus')])),
    );
    await tester.pump();
    double x(String key) => tester.getCenter(find.byKey(Key(key))).dx;
    double page(String text) => tester.getCenter(find.text(text)).dx;

    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => const ColoredBox(
            color: Color(0xFFFFFFFF),
            child: Center(child: Text('Bare')),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpMotionFrames(4);
    // The page's progress is 1 - (x - 201) / 402; the bar stands that many
    // widths to the left.
    expect(page('Bare'), inExclusiveRange(201, 603));
    expect(x('plus'), closeTo(364 - (603 - page('Bare')), 0.5));
    await tester.settleMotion();
    expect(find.byKey(const Key('plus')), findsNothing);

    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => _page('Next', trailing: [barIcon('share')]),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpMotionFrames(4);
    expect(page('Next'), inExclusiveRange(201, 603));
    expect(x('share'), closeTo(364 + page('Next') - 201, 0.5));
    await tester.settleMotion();
    expect(x('share'), 364);

    navigator.currentState!.pop();
    await tester.settleMotion();
    expect(find.byKey(const Key('share')), findsNothing);
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pumpMotionFrames(4);
    expect(page('Bare'), inExclusiveRange(201, 603));
    expect(x('plus'), closeTo(364 - (603 - page('Bare')), 0.5));
    await tester.settleMotion();
    expect(x('plus'), 364);
  });

  for (final (mode, given, shown) in [
    (GlassBackButtonDisplayMode.title, null, null),
    (GlassBackButtonDisplayMode.title, 'Root', 'Root'),
    (GlassBackButtonDisplayMode.generic, null, null),
    (GlassBackButtonDisplayMode.minimal, 'Root', null),
  ]) {
    testWidgets('a ${mode.name} back button with ${given ?? 'no'} previous '
        'page title shows ${shown ?? 'the chevron alone'}', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final semantics = tester.ensureSemantics();
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_app(navigator, _page('Home')));
      await tester.pump();
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(
            builder: (_) => GlassPageScaffold(
              navigationBar: GlassNavigationBar(
                title: const Text('Next'),
                previousPageTitle: given,
                backButtonDisplayMode: mode,
                trailing: [barIcon('share')],
              ),
              child: const ColoredBox(color: Color(0xFFFFFFFF)),
            ),
          ),
        ),
      );
      await tester.settleMotion();
      final bar = _navigationBar;
      for (final text in ['Home', 'Back', 'Root']) {
        expect(
          find.descendant(of: bar, matching: find.text(text)),
          text == shown ? findsOneWidget : findsNothing,
        );
      }
      final name = switch (mode) {
        GlassBackButtonDisplayMode.title => given ?? 'Home',
        _ => 'Back',
      };
      final back = tester
          .getSemantics(find.bySemanticsLabel(name).last)
          .getSemanticsData();
      expect(back.flagsCollection.isButton, isTrue);
      if (shown == null) {
        final rect = globalRect(
          tester,
          tester.getSemantics(find.bySemanticsLabel(name).last),
        );
        expect(rect.left, closeTo(16, 0.01));
        expect(rect.width, lessThanOrEqualTo(44));
      }
      semantics.dispose();
    });
  }

  testWidgets('a back title wider than 250 points leaves the chevron alone', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator, _page('Home')));
    for (final (given, shows) in [
      ('Back', true),
      (List.filled(40, 'W').join(), false),
    ]) {
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(
            builder: (_) => GlassPageScaffold(
              navigationBar: GlassNavigationBar(
                title: const Text('Next'),
                previousPageTitle: given,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.settleMotion();
      expect(
        find.descendant(of: _navigationBar, matching: find.text(given)),
        shows ? findsOneWidget : findsNothing,
      );
      navigator.currentState!.pop();
      await tester.settleMotion();
    }
  });

  testWidgets('a back title fits in the style it is drawn in', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      GlassTheme(
        data: const GlassThemeData(
          styles: [
            GlassNavigationBarStyle(
              itemStyle: GlassBarItemStyle(textStyle: TextStyle(fontSize: 40)),
            ),
          ],
        ),
        child: _app(navigator, _page('Home')),
      ),
    );
    final given = List.filled(12, 'W').join();
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: const Text('Next'),
              previousPageTitle: given,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(
      find.descendant(of: _navigationBar, matching: find.text(given)),
      findsNothing,
    );
  });

  testWidgets("a back button's title is drawn in the theme's font, as the "
      "bar's title is", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      WidgetsApp(
        navigatorKey: navigator,
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) => GlassTestScope(
          theme: const GlassThemeData(fontFamily: 'Mono'),
          child: child!,
        ),
        home: _page('Home'),
      ),
    );
    await tester.pump();
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => const GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: Text('Next'),
              previousPageTitle: 'Root',
            ),
            child: ColoredBox(color: Color(0xFFFFFFFF)),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    String? familyOf(String text) => tester
        .renderObject<RenderParagraph>(find.text(text).last)
        .text
        .style
        ?.fontFamily;
    expect(familyOf('Next'), 'Mono');
    expect(familyOf('Root'), 'Mono');
  });

  testWidgets("a route's title names its page to assistive technology and "
      'names the back button of the page above when its bar shows no text '
      'title', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator, _page('Home')));
    await tester.pump();
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          title: 'Library',
          builder: (_) => const GlassPageScaffold(
            navigationBar: GlassNavigationBar(title: Icon(IconData(0xe000))),
            child: ColoredBox(color: Color(0xFFFFFFFF)),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final route = tester.getSemantics(
      find.bySemanticsLabel('Library').first,
    );
    expect(route.flagsCollection.scopesRoute, isTrue);
    expect(route.flagsCollection.namesRoute, isTrue);

    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('Book')),
      ),
    );
    await tester.settleMotion();
    expect(find.bySemanticsLabel('Library'), findsWidgets);
    final back = tester
        .getSemantics(find.bySemanticsLabel('Library').last)
        .getSemanticsData();
    expect(back.flagsCollection.isButton, isTrue);
    semantics.dispose();
  });

  testWidgets('a dialog pushed over a page covers its bar', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    var taps = 0;
    await tester.pumpWidget(
      _app(
        navigator,
        _page('Home', trailing: [barIcon('plus', onPressed: () => taps++)]),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('plus')));
    expect(taps, 1);
    unawaited(
      navigator.currentState!.push(
        RawDialogRoute<void>(
          pageBuilder: (context, _, _) => const SizedBox.expand(
            child: ColoredBox(color: Color(0x80000000)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byKey(const Key('plus'))));
    expect(taps, 1);
  });

  testWidgets('an item whose label changes leaves and the new one arrives in '
      'the same capsule', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final editing = ValueNotifier(false);
    addTearDown(editing.dispose);
    await tester.pumpWidget(
      _app(
        navigator,
        ValueListenableBuilder(
          valueListenable: editing,
          builder: (context, value, _) => _page(
            'Notes',
            trailing: [
              GlassBarItem(
                label: Text(value ? 'Done' : 'Edit'),
                onPressed: () => editing.value = !editing.value,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Edit'), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget, reason: 'it is leaving');
    await tester.settleMotion();
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('an icon both pages have stays through a push, and one the '
      'next page lacks leaves', (tester) async {
    const share = IconData(0xe001);
    const plus = IconData(0xe002);
    const heart = IconData(0xe003);
    GlassBarItem item(IconData icon) =>
        GlassBarItem(icon: Icon(icon), onPressed: () {});
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(navigator, _page('Home', trailing: [item(plus), item(share)])),
    );
    await tester.pump();
    final shareAt = tester.getCenter(find.byIcon(share));

    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => _page('Next', trailing: [item(heart), item(share)]),
        ),
      ),
    );
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.pump(glassPumpStep);
      expect(find.byIcon(share), findsOneWidget, reason: 'frame $i');
      expect(tester.getCenter(find.byIcon(share)), shareAt);
    }
    expect(find.byIcon(plus), findsOneWidget, reason: 'it is leaving');
    expect(find.byIcon(heart), findsOneWidget, reason: 'it is arriving');
    await tester.settleMotion();
    expect(find.byIcon(plus), findsNothing);
    expect(find.byIcon(share), findsOneWidget);
  });

  testWidgets('a push that cross-fades changes the whole bar in place, a '
      'sliding one grows the new trailing capsule out of the one that stays', (
    tester,
  ) async {
    // The bodies the bar draws apart from its fused capsules mid-push: the
    // groups that come and go in place.
    Future<int> apartMidPush({required bool crossFades}) async {
      GlassTestWindows.iPhone.apply(tester);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MotionTraitsOverride(
          reduceMotion: true,
          prefersCrossFade: crossFades,
          child: _app(navigator, _page('Home', trailing: [barIcon('plus')])),
        ),
      );
      await tester.pump();
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(
            builder: (_) =>
                _page('Next', trailing: [barIcon('heart'), barIcon('share')]),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpMotionFrames(4);
      final shown = _barBodies(tester).where((opacity) => opacity > 0).length;
      await tester.settleMotion();
      await tester.pumpWidget(const SizedBox());
      return shown;
    }

    final sliding = await apartMidPush(crossFades: false);
    expect(await apartMidPush(crossFades: true), greaterThan(sliding));
  });

  group('an item matches the next page', () {
    // How many widgets [finder] finds a few frames into a push from a page
    // with [from] to a page with [to].
    Future<int> midPush(
      WidgetTester tester,
      List<GlassBarEntry> from,
      List<GlassBarEntry> to,
      Finder finder,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_app(navigator, _page('Home', trailing: from)));
      await tester.pump();
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(builder: (_) => _page('Next', trailing: to)),
        ),
      );
      await tester.pump();
      await tester.pumpMotionFrames(4);
      final found = finder.evaluate().length;
      await tester.settleMotion();
      return found;
    }

    GlassBarItem titled(String text) =>
        GlassBarItem(label: Text(text), onPressed: () {});

    testWidgets('by its title', (tester) async {
      final found = await midPush(
        tester,
        [titled('Edit')],
        [titled('Edit')],
        find.text('Edit'),
      );
      expect(found, 1);
    });

    testWidgets('by its key, whatever it shows', (tester) async {
      const key = ValueKey('action');
      final found = await midPush(
        tester,
        [barIcon('a').withKey(key)],
        [barIcon('a').withKey(key)],
        find.byKey(const Key('a')),
      );
      expect(found, 1);
    });

    testWidgets('not when it is known only by its place', (tester) async {
      final found = await midPush(
        tester,
        [barIcon('a')],
        [barIcon('a')],
        find.byKey(const Key('a')),
      );
      expect(found, 2, reason: 'one leaves, the other arrives');
    });

    testWidgets('not when it is a custom item', (tester) async {
      GlassBarItem custom() => const GlassBarItem.custom(
        child: SizedBox(key: Key('custom'), width: 60, height: 22),
      );
      final found = await midPush(
        tester,
        [custom()],
        [custom()],
        find.byKey(const Key('custom')),
      );
      expect(found, 2, reason: 'one leaves, the other arrives');
    });

    testWidgets('by its order among items of its identity', (tester) async {
      final found = await midPush(
        tester,
        [titled('Add'), titled('Add')],
        [titled('Add')],
        find.text('Add'),
      );
      expect(found, 2, reason: 'the first stays, the second leaves');
    });
  });

  testWidgets('a navigation bar outside a glass page route draws its own '
      'capsules', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(402, 874),
          padding: EdgeInsets.only(top: 62),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            child: _page('Alone', trailing: [barIcon('plus')]),
          ),
        ),
      ),
    );
    await tester.pump();
    final plus = tester.getCenter(find.byKey(const Key('plus')));
    expect(plus.dx, 364);
    expect(plus.dy, 62 + 22);
  });

  testWidgets('a swipe leans the capsules the page below has and pops on a '
      'fling', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(navigator, _page('Home', trailing: [barIcon('plus')])),
    );
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => _page('Next', trailing: [barIcon('a'), barIcon('b')]),
        ),
      ),
    );
    await tester.settleMotion();
    final rest = tester.getCenter(find.byKey(const Key('a')));
    final gesture = await tester.createGesture();
    await gesture.down(const Offset(10, 400));
    for (var i = 0; i < 10; i++) {
      await tester.pump(glassPumpStep);
      await gesture.moveBy(const Offset(15, 0));
    }
    await tester.pump(glassPumpStep);
    expect(
      tester.getCenter(find.byKey(const Key('a'))).dx,
      isNot(rest.dx),
      reason: "the trailing capsule leans toward Home's",
    );
    await gesture.up();
    await tester.settleMotion();
    expect(find.text('Next'), findsNothing);
    expect(tester.getCenter(find.byKey(const Key('plus'))).dx, 364);
  });

  testWidgets("a swipe leans the glass of a capsule with its items, in the "
      'frame the finger moves, builds and lays out none of it, and the glass '
      'goes on from the lean as the finger lifts', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(navigator, _page('Home', trailing: [barIcon('plus')])),
    );
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => _page('Next', trailing: [barIcon('a'), barIcon('b')]),
        ),
      ),
    );
    await tester.settleMotion();
    // The trailing capsule: the union body that holds both items.
    Rect capsule() => _barUnions(tester).singleWhere(
      (rect) => rect.contains(tester.getCenter(find.byKey(const Key('a')))),
    );
    double items() =>
        (tester.getCenter(find.byKey(const Key('a'))).dx +
            tester.getCenter(find.byKey(const Key('b'))).dx) /
        2;
    final rest = capsule();
    final offset = rest.center.dx - items();
    final gesture = await tester.createGesture();
    await gesture.down(const Offset(10, 400));
    // The elements of the bar's glass, from under the scope of its motion
    // down: none builds again in a frame of the drag.
    final container = tester.element(
      find.descendant(
        of: _navigationBar,
        matching: find.byType(GlassContainer),
      ),
    );
    final glass = <Element>{container};
    container.visitAncestorElements((ancestor) {
      if (ancestor.widget is MotionScope) return false;
      glass.add(ancestor);
      return true;
    });
    void below(Element element) {
      glass.add(element);
      element.visitChildElements(below);
    }

    container.visitChildElements(below);
    final meter = WorkMeter()..start();
    for (var i = 0; i < 12; i++) {
      await gesture.moveBy(const Offset(15, 0));
      await tester.pump(glassPumpStep);
      expect(meter.rebuilt.where(glass.contains), isEmpty, reason: 'frame $i');
      expect(
        capsule().center.dx - items(),
        moreOrLessEquals(offset, epsilon: 0.01),
        reason: 'frame $i: the glass leans with its items',
      );
    }
    meter.stop();
    double fromLean(Rect leaned) => _barUnions(
      tester,
    ).map((rect) => (rect.center - leaned.center).distance).reduce(math.min);
    // A finger that turns back short of half the way across and lifts:
    // the page stays, and the glass slides home from where it leaned.
    for (var i = 0; i < 4; i++) {
      await gesture.moveBy(const Offset(-2, 0));
      await tester.pump(glassPumpStep);
    }
    final leaned = capsule();
    expect(leaned.center.dx, isNot(moreOrLessEquals(rest.center.dx)));
    await gesture.up();
    await tester.pump(glassPumpStep);
    expect(fromLean(leaned), lessThan(2), reason: 'the glass slides home');
    await tester.settleMotion();
    expect(find.text('Next'), findsOneWidget);
    expect(capsule().center.dx, moreOrLessEquals(rest.center.dx, epsilon: 0.5));
    // A fling pops: the change the lift commits starts from the lean.
    final fling = await tester.createGesture();
    await fling.down(const Offset(10, 400));
    for (var i = 0; i < 12; i++) {
      await fling.moveBy(const Offset(15, 0));
      await tester.pump(glassPumpStep);
    }
    final flung = capsule();
    await fling.up();
    await tester.pump(glassPumpStep);
    expect(fromLean(flung), lessThan(2), reason: 'the pop starts at the lean');
    await tester.settleMotion();
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('a zoomed page dragged short of dismissing returns, and the '
      "bar's glass slides home from where it leaned", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        navigator,
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Home'),
            trailing: [
              GlassBarItem(
                icon: const SizedBox.square(key: Key('plus'), dimension: 22),
                semanticLabel: 'plus',
                zoomSource: link,
                onPressed: () {},
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          source: link,
          builder: (_) => _page('Next', trailing: [barIcon('a'), barIcon('b')]),
        ),
      ),
    );
    await tester.settleMotion();
    Rect capsule() => _barUnions(tester).singleWhere(
      (rect) => rect.contains(tester.getCenter(find.byKey(const Key('a')))),
    );
    final rest = capsule();
    final gesture = await tester.startGesture(const Offset(200, 400));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, 8));
      await tester.pump(glassPumpStep);
    }
    await tester.pump(const Duration(milliseconds: 300));
    final leaned = capsule();
    expect((leaned.center - rest.center).distance, greaterThan(0.5));
    await gesture.up();
    await tester.pump(glassPumpStep);
    expect(
      (capsule().center - leaned.center).distance,
      lessThan(0.2),
      reason: 'the glass slides home rather than jumping there',
    );
    await tester.settleMotion();
    expect(find.text('Next'), findsOneWidget);
    expect(capsule().center.dx, moreOrLessEquals(rest.center.dx, epsilon: 0.1));
  });

  testWidgets("a press on one item lifts its capsule's glass and carries "
      'every item of the capsule with the glass', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(navigator, _page('Home', trailing: [barIcon('a'), barIcon('b')])),
    );
    await tester.settleMotion();
    Rect union() => _barUnions(tester).singleWhere(
      (rect) => rect.contains(tester.getCenter(find.byKey(const Key('b')))),
    );
    Offset placeOf(String item, Rect body) {
      final center = tester.getCenter(find.byKey(Key(item)));
      return Offset(
        (center.dx - body.left) / body.width,
        (center.dy - body.top) / body.height,
      );
    }

    final rest = union();
    final places = {
      for (final item in ['a', 'b']) item: placeOf(item, rest),
    };
    final restB = tester.getCenter(find.byKey(const Key('b')));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('a'))),
    );
    await tester.pumpMotionFrames(5);
    final lifted = union();
    expect(lifted.width, greaterThan(rest.width + 1));
    for (final MapEntry(key: item, value: place) in places.entries) {
      final now = placeOf(item, lifted);
      expect(now.dx, moreOrLessEquals(place.dx, epsilon: 0.01), reason: item);
      expect(now.dy, moreOrLessEquals(place.dy, epsilon: 0.01), reason: item);
    }
    expect(
      tester.getCenter(find.byKey(const Key('b'))),
      isNot(restB),
      reason: 'the item not pressed rides the lift too',
    );
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets("an open menu hides its capsule's glass in the frame the menu "
      'first shows', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(
        navigator,
        _page(
          'Home',
          trailing: [
            barIcon('plus'),
            const GlassBarItem(
              icon: SizedBox.square(key: Key('more'), dimension: 22),
              semanticLabel: 'More',
              menuChildren: [GlassMenuItem(title: 'First')],
            ),
          ],
        ),
      ),
    );
    await tester.settleMotion();
    final more = tester.getCenter(find.byKey(const Key('more')));
    bool drawn() => _barUnions(tester).any((rect) => rect.contains(more));
    expect(drawn(), isTrue);
    await tester.tap(find.byKey(const Key('more')));
    var frames = 0;
    while (true) {
      await tester.pump(glassPumpStep);
      final shows = find.text('First').evaluate().isNotEmpty;
      expect(
        drawn(),
        !shows,
        reason:
            'frame $frames: the glass shows exactly while the menu does not',
      );
      if (shows) break;
      expect(++frames, lessThan(20), reason: 'the menu never showed');
    }
    await tester.settleMotion();
    expect(drawn(), isFalse);
  });

  testWidgets('a navigation bar on a glass page route draws its capsules at '
      "its own style's metrics, and its title centres on them", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator, _page('Home')));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: const Text('Next'),
              trailing: [barIcon('a'), barIcon('b')],
              style: const GlassNavigationBarStyle(
                metrics: GlassBarMetrics.tallNavigation,
              ),
            ),
            child: const ColoredBox(color: Color(0xFFFFFFFF)),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final capsule = _barUnions(tester).singleWhere(
      (rect) => rect.contains(tester.getCenter(find.byKey(const Key('a')))),
    );
    expect(
      capsule.height,
      moreOrLessEquals(
        GlassBarMetrics.tallNavigation.capsuleHeight,
        epsilon: 0.01,
      ),
    );
    expect(
      tester.getCenter(find.text('Next')).dy,
      moreOrLessEquals(capsule.center.dy, epsilon: 0.5),
    );
  });

  testWidgets("a push shows the items in the look of the page's bar it "
      'leaves until it starts, and in the look of the next one after', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    const red = Color(0xFFFF0000);
    const blue = Color(0xFF0000FF);
    Widget page(String title, String item, Color color) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: Text(title),
        trailing: [barIcon(item)],
        style: GlassNavigationBarStyle(
          itemStyle: GlassBarItemStyle(
            foregroundColor: WidgetStatePropertyAll(color),
          ),
        ),
      ),
      child: const ColoredBox(color: Color(0xFFFFFFFF)),
    );
    Color? glyph(String item) =>
        IconTheme.of(tester.element(find.byKey(Key(item)))).color;
    await tester.pumpWidget(_app(navigator, page('Home', 'a', red)));
    await tester.settleMotion();
    expect(glyph('a'), red);
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => page('Next', 'b', blue)),
      ),
    );
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(glyph('b'), blue);
    await tester.settleMotion();
    expect(glyph('b'), blue);
    navigator.currentState!.pop();
    await tester.settleMotion();
    expect(glyph('a'), red);
  });

  testWidgets("a toolbar pads its page by its own style's metrics, and its "
      "capsules and their band stand at them, as at the window's", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    double? padding;
    Widget page(GlassToolbarStyle? style) => GlassPageScaffold(
      navigationBar: const GlassNavigationBar(title: Text('Home')),
      toolbar: GlassToolbar(items: [barIcon('edit')], style: style),
      child: Builder(
        builder: (context) {
          padding = MediaQuery.paddingOf(context).bottom;
          return const ColoredBox(color: Color(0xFFFFFFFF));
        },
      ),
    );
    // The height of each capsule the toolbar draws, and of its band.
    void expectCapsules(double height, String reason) {
      final containers = find.byType(GlassContainer);
      final probes = tester.probeGlassContainers(containers);
      final drawn = [
        for (final (i, element) in containers.evaluate().indexed)
          for (final body in probes[i].unions)
            if (body.frame.rect != null && body.isShown)
              (
                body.rect.height,
                (element.renderObject! as RenderBox).size.height,
              ),
      ];
      expect(drawn, isNotEmpty, reason: reason);
      for (final (capsule, band) in drawn) {
        expect(
          capsule,
          moreOrLessEquals(height, epsilon: 0.01),
          reason: reason,
        );
        expect(band, moreOrLessEquals(height, epsilon: 0.01), reason: reason);
      }
    }

    await tester.pumpWidget(_app(navigator, page(null)));
    await tester.settleMotion();
    final plain = padding!;
    expectCapsules(GlassBarMetrics.toolbar.capsuleHeight, 'portrait');
    GlassTestWindows.iPhoneLandscape.apply(tester);
    await tester.settleMotion();
    expectCapsules(GlassBarMetrics.compactToolbar.capsuleHeight, 'landscape');
    GlassTestWindows.iPhone.apply(tester);
    await tester.settleMotion();
    await tester.pumpWidget(
      _app(
        navigator,
        page(const GlassToolbarStyle(metrics: GlassBarMetrics.compactToolbar)),
      ),
    );
    await tester.settleMotion();
    expect(
      plain - padding!,
      moreOrLessEquals(
        GlassBarMetrics.toolbar.capsuleHeight -
            GlassBarMetrics.compactToolbar.capsuleHeight,
        epsilon: 0.01,
      ),
    );
    expectCapsules(GlassBarMetrics.compactToolbar.capsuleHeight, 'own style');
  });

  testWidgets('a page put in place of the top one morphs the bar from it, '
      'without an empty frame', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(navigator, _page('Home', trailing: [barIcon('plus')])),
    );
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => _page('A', trailing: [barIcon('a')]),
        ),
      ),
    );
    await tester.settleMotion();
    unawaited(
      navigator.currentState!.pushReplacement(
        GlassPageRoute<void>(
          builder: (_) => _page('B', trailing: [barIcon('b')]),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(
      find.byKey(const Key('a')).evaluate().isNotEmpty ||
          find.byKey(const Key('b')).evaluate().isNotEmpty,
      isTrue,
    );
    await tester.settleMotion();
    expect(find.byKey(const Key('a')), findsNothing);
    expect(tester.getCenter(find.byKey(const Key('b'))).dx, 364);
    expect(find.bySemanticsLabel('Home'), findsOneWidget, reason: 'back');
  });

  testWidgets('a page that is not glass covers the bar, and the glass page '
      'under it shows its bar again when it goes', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(navigator, _page('Home', trailing: [barIcon('plus')])),
    );
    await tester.pump();
    unawaited(
      navigator.currentState!.push(
        PageRouteBuilder<void>(
          pageBuilder: (context, _, _) => const ColoredBox(
            color: Color(0xFFFFFFFF),
            child: Center(child: Text('Foreign')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('plus')), findsNothing);
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => _page('C', trailing: [barIcon('c')]),
        ),
      ),
    );
    await tester.settleMotion();
    expect(tester.getCenter(find.byKey(const Key('c'))).dx, 364);
    expect(find.bySemanticsLabel('Foreign'), findsNothing);
    navigator.currentState!.pop();
    await tester.settleMotion();
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    await tester.settleMotion();
    expect(tester.getCenter(find.byKey(const Key('plus'))).dx, 364);
  });

  testWidgets('a pop the page vetoes mid-swipe keeps the bar', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(navigator, _page('Home', trailing: [barIcon('plus')])),
    );
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => PopScope(
            canPop: false,
            child: _page('Next', trailing: [barIcon('a')]),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final gesture = await tester.createGesture();
    await gesture.down(const Offset(10, 400));
    for (var i = 0; i < 10; i++) {
      await tester.pump(glassPumpStep);
      await gesture.moveBy(const Offset(25, 0));
    }
    await gesture.up();
    await tester.settleMotion();
    expect(find.text('Next'), findsOneWidget);
    expect(tester.getCenter(find.byKey(const Key('a'))).dx, 364);
    expect(find.bySemanticsLabel('Home'), findsOneWidget, reason: 'back');
  });

  testWidgets('each navigator has a bar of its own', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(
        navigator,
        Row(
          children: [
            for (final name in ['left', 'right'])
              Expanded(
                child: Navigator(
                  onGenerateRoute: (settings) => GlassPageRoute<void>(
                    settings: settings,
                    builder: (_) => _page(name, trailing: [barIcon(name)]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(_navigationBar, findsNWidgets(3));
    expect(find.byKey(const Key('left')), findsOneWidget);
    expect(find.byKey(const Key('right')), findsOneWidget);
  });

  testWidgets("pages share one toolbar: its capsules stay and change into "
      "the next page's, and leave for a page without one", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    Widget page(String title, List<GlassBarEntry>? toolbar) =>
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(title: Text(title)),
          toolbar: toolbar == null ? null : GlassToolbar(items: toolbar),
          child: const ColoredBox(color: Color(0xFFFFFFFF)),
        );
    await tester.pumpWidget(
      _app(
        navigator,
        page('Home', [const GlassBarSpacer.flexible(), barIcon('compose')]),
      ),
    );
    await tester.pump();
    expect(
      tester.getCenter(find.byKey(const Key('compose'))),
      const Offset(350, 874 - 28 - 24),
    );
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => page('Next', [
            barIcon('trash'),
            const GlassBarSpacer.flexible(),
            barIcon('reply'),
          ]),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.byKey(const Key('compose')), findsNothing);
    expect(tester.getCenter(find.byKey(const Key('trash'))).dx, 52);
    expect(tester.getCenter(find.byKey(const Key('reply'))).dx, 350);
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => page('Bare', null)),
      ),
    );
    await tester.settleMotion();
    expect(find.byKey(const Key('trash')), findsNothing);
    expect(find.byKey(const Key('reply')), findsNothing);
    navigator.currentState!.pop();
    await tester.settleMotion();
    navigator.currentState!.pop();
    await tester.settleMotion();
    expect(tester.getCenter(find.byKey(const Key('compose'))).dx, 350);
  });

  testWidgets('a toolbar hidden on a push dematerializes each capsule where '
      'it stands, swelling and fading; the pop that brings it back shows its '
      'capsules at once at full size (iOS 27.2 simulator)', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    Widget page(String title, List<GlassBarEntry>? toolbar) =>
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(title: Text(title)),
          toolbar: toolbar == null ? null : GlassToolbar(items: toolbar),
          child: const ColoredBox(color: Color(0xFFFFFFFF)),
        );
    await tester.pumpWidget(
      _app(
        navigator,
        page('Home', [
          barIcon('trash'),
          const GlassBarSpacer.flexible(),
          barIcon('compose'),
        ]),
      ),
    );
    await tester.pump();
    final toolbar = find.byWidgetPredicate(
      (widget) => widget is GlassBarView && widget.kind == GlassBarKind.toolbar,
    );
    // The capsules the toolbar's container draws, each the union of its
    // items' islands.
    List<GlassFrame> capsules() {
      final probe = tester.probeGlassContainer(
        find.descendant(of: toolbar, matching: find.byType(GlassContainer)),
      );
      expect(probe.islands, isEmpty, reason: 'every capsule is a union');
      return [
        for (final body in [...probe.unions, ...probe.leaving])
          if (body.isShown) body.frame,
      ];
    }

    final resting = [for (final frame in capsules()) frame.rect!];
    expect(resting, hasLength(2));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => page('Bare', null)),
      ),
    );
    await tester.pump();
    await tester.pumpMotionFrames(8);
    final leaving = capsules();
    expect(leaving, hasLength(resting.length));
    for (final frame in leaving) {
      expect(frame.opacity, lessThan(1));
      final at = resting.firstWhere(
        (rect) => (rect.center - frame.rect!.center).distance < 1,
      );
      expect(frame.rect!.width * frame.scaleX, greaterThan(at.width));
    }
    await tester.settleMotion();
    expect(capsules(), isEmpty);

    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(glassPumpStep);
    final back = capsules();
    expect([for (final frame in back) frame.rect], resting);
    for (final frame in back) {
      expect((frame.opacity, frame.scaleX, frame.scaleY), (1, 1, 1));
    }
  });

  testWidgets('a presented stacked search fades the shared capsules, glass '
      'and glyphs, where they stand, and they come back with its end', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final search = TextEditingController();
    addTearDown(search.dispose);
    await tester.pumpWidget(
      _app(
        navigator,
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            largeTitle: const Text('Notes'),
            trailing: [barIcon('plus')],
            searchField: GlassSearchField(
              key: const Key('field'),
              controller: search,
            ),
          ),
          child: const ColoredBox(color: Color(0xFFFFFFFF)),
        ),
      ),
    );
    await tester.pump();
    final plus = find.byKey(const Key('plus'));
    double glyphs() => tester
        .widget<MotionTransition>(
          find.ancestor(of: plus, matching: find.byType(MotionTransition)).last,
        )
        .opacity!
        .value;
    double glass() => _barBodies(tester).reduce(math.max);
    expect(tester.getCenter(plus).dy, 62 + 22);
    expect(glyphs(), 1);
    expect(glass(), 1);
    await tester.tap(find.byKey(const Key('field')));
    await tester.settleMotion();
    expect(tester.getCenter(plus).dy, 62 + 22);
    expect(glyphs(), lessThan(0.001));
    expect(glass(), lessThan(0.001));
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.settleMotion();
    expect(tester.getCenter(plus).dy, 62 + 22);
    expect(glyphs(), greaterThan(0.999));
    expect(glass(), greaterThan(0.999));
  });

  testWidgets('a prominent trailing item tints its own capsule', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(
        navigator,
        _page(
          'Home',
          trailing: [
            barIcon('share'),
            GlassBarItem.prominent(
              icon: const SizedBox(key: Key('done'), width: 22, height: 22),
              semanticLabel: 'done',
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    await tester.settleMotion();
    final tinted = [
      for (final surface in tester.widgetList<GlassSurface>(
        find.byType(GlassSurface),
      ))
        if (surface.frame?.value case GlassFrame(
          :final rect?,
          tint: _?,
        ))
          rect,
    ];
    expect(tinted, hasLength(1));
    final done = tester.getCenter(find.byKey(const Key('done'))).dx;
    final share = tester.getCenter(find.byKey(const Key('share'))).dx;
    expect(tinted.single.left < done && done < tinted.single.right, isTrue);
    expect(tinted.single.left < share && share < tinted.single.right, isFalse);
  });

  testWidgets('a glass page popped from over a dialog gives the bar back to '
      'the glass page under the dialog', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _app(navigator, _page('Home', trailing: [barIcon('plus')])),
    );
    await tester.pump();
    unawaited(
      navigator.currentState!.push(
        RawDialogRoute<void>(
          pageBuilder: (_, _, _) => const Center(child: Text('Dialog')),
        ),
      ),
    );
    await tester.settleMotion();
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => _page('C', trailing: [barIcon('c')]),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.byKey(const Key('plus')), findsNothing);
    navigator.currentState!.pop();
    await tester.settleMotion();
    expect(find.text('Dialog'), findsOneWidget);
    expect(find.byKey(const Key('c')), findsNothing);
    expect(tester.getCenter(find.byKey(const Key('plus'))).dx, 364);
  });

  testWidgets('a glass page left alone as the pages over it go in one update '
      'shows its bar, a page that is not glass among them', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final names = ValueNotifier(['Home', 'Foreign', 'C']);
    addTearDown(names.dispose);
    await tester.pumpWidget(
      _app(
        GlobalKey<NavigatorState>(),
        ValueListenableBuilder(
          valueListenable: names,
          builder: (context, names, _) => Navigator(
            onDidRemovePage: (_) {},
            pages: [for (final name in names) _BarPage(name)],
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(tester.getCenter(find.byKey(const Key('C'))).dx, 364);
    names.value = ['Home'];
    await tester.settleMotion();
    expect(find.byKey(const Key('C')), findsNothing);
    expect(tester.getCenter(find.byKey(const Key('Home'))).dx, 364);
  });

  testWidgets('a custom item that changes its width changes its capsule', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final width = ValueNotifier<double>(40);
    addTearDown(width.dispose);
    await tester.pumpWidget(
      _app(
        GlobalKey<NavigatorState>(),
        _page(
          'Home',
          trailing: [
            GlassBarItem.custom(
              child: ValueListenableBuilder(
                valueListenable: width,
                builder: (context, width, _) =>
                    SizedBox(key: const Key('item'), width: width, height: 22),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.settleMotion();
    final rest = _barUnions(tester).single;
    for (final next in [160.0, 40.0]) {
      width.value = next;
      await tester.pump(glassPumpStep);
      final item = tester.getRect(find.byKey(const Key('item')));
      final glass = _barUnions(tester).single;
      expect(item.width, next);
      expect(glass.width, rest.width + next - 40, reason: 'at $next');
      expect(glass.center.dx, item.center.dx);
      expect(glass.right, rest.right);
      await tester.settleMotion();
      expect(_barUnions(tester).single, glass);
    }
  });

  testWidgets('an item that changes its width during a change of the bar '
      'leaves the change on its way', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final width = ValueNotifier<double>(0);
    addTearDown(width.dispose);
    final navigator = GlobalKey<NavigatorState>();
    Widget page({required bool changed}) => _app(
      navigator,
      _page(
        'Home',
        trailing: [
          GlassBarItem.custom(
            key: const ValueKey('late'),
            child: ValueListenableBuilder(
              valueListenable: width,
              builder: (context, width, _) =>
                  SizedBox(width: width, height: 22),
            ),
          ),
          if (changed)
            for (var i = 0; i < 3; i++)
              GlassBarItem(
                key: ValueKey(i),
                icon: const SizedBox.square(dimension: 22),
                onPressed: () {},
              ),
        ],
      ),
    );
    await tester.pumpWidget(page(changed: false));
    await tester.settleMotion();
    await tester.pumpWidget(page(changed: true));
    for (var i = 0; i < 4; i++) {
      await tester.pump(glassPumpStep);
    }
    final before = _barUnions(tester).single.width;
    width.value = 24;
    await tester.pump(glassPumpStep);
    final after = _barUnions(tester).single.width;
    await tester.settleMotion();
    final rest = _barUnions(tester).single.width;
    expect(rest - before, greaterThan(20));
    expect(after - before, lessThan((rest - before) / 2));
  });
}

extension on GlassBarItem {
  GlassBarItem withKey(LocalKey key) => switch (this) {
    GlassBarButton(:final icon, :final label, :final onPressed) => GlassBarItem(
      key: key,
      icon: icon,
      label: label,
      onPressed: onPressed,
    ),
    _ => this,
  };
}

class const _NamedPage._({required super.key, required super.name})
    extends Page<void> {
  factory _NamedPage(String name) =>
      _NamedPage._(key: ValueKey(name), name: name);

  @override
  Route<void> createRoute(BuildContext context) =>
      GlassPageRoute<void>(settings: this, builder: (_) => _page(name!));
}
