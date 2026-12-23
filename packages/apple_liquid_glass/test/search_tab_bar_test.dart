import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/tab_bar.dart';

class const _Shell(
  final GlassSearchController search, {
  final int tabs = 2,
  final bool minimizes = false,
  final bool accessory = false,
  final Widget? field,
  final WidgetStatesController? states,
  final FocusNode? focus,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    search: GlassTabBarSearch(
      controller: search,
      field: field,
      statesController: states,
      focusNode: focus,
    ),
    minimizeBehavior: minimizes
        ? GlassTabBarMinimizeBehavior.onScrollDown
        : GlassTabBarMinimizeBehavior.automatic,
    bottomAccessory: accessory
        ? const SizedBox.expand(key: Key('accessory'), child: _Placement())
        : null,
    tabs: [
      for (final (i, name) in [
        'Home',
        'Library',
        'Radio',
        'New',
      ].take(tabs).indexed)
        GlassTab(
          id: name,
          icon: const SizedBox.square(dimension: 24),
          label: Text(name),
          builder: (context) => minimizes
              ? GlassPageScaffold(
                  child: GlassContentScroll(
                    child: ListView(
                      children: [
                        Text('Page $i'),
                        for (var r = 0; r < 60; r++) const SizedBox(height: 50),
                      ],
                    ),
                  ),
                )
              : Center(child: Text('Page $i')),
        ),
    ],
    searchBuilder: (context) => const Center(child: Text('Results')),
  );
}

Widget _app(
  GlassSearchController search, {
  double keyboard = 0,
  int tabs = 2,
  TextDirection direction = TextDirection.ltr,
  bool landscape = false,
  bool minimizes = false,
  bool accessory = false,
  double textScale = 1,
  GlassTestKeyboard? keyboardReader,
  Widget? field,
  WidgetStatesController? states,
  FocusNode? focus,
}) => MediaQuery(
  data: MediaQueryData(
    size: landscape ? const Size(874, 402) : const Size(402, 874),
    devicePixelRatio: 3,
    textScaler: TextScaler.linear(textScale),
    padding: landscape
        ? const EdgeInsets.only(left: 62, right: 62, bottom: 20)
        : const EdgeInsets.only(top: 62, bottom: 34),
    viewInsets: EdgeInsets.only(bottom: keyboard),
  ),
  child: Directionality(
    textDirection: direction,
    child: GlassTestScope(
      keyboardReader: keyboardReader,
      child: _Shell(
        search,
        tabs: tabs,
        minimizes: minimizes,
        accessory: accessory,
        field: field,
        states: states,
        focus: focus,
      ),
    ),
  ),
);

class const _Placement() extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Text(GlassTabBar.accessoryPlacementOf(context).name);
}

Rect _field(WidgetTester tester) =>
    tester.getRect(find.byType(GlassSearchField));

// The app's keys: Tab and Shift-Tab move the focus.
Widget _keys(Widget child) => Shortcuts(
  shortcuts: WidgetsApp.defaultShortcuts,
  child: Actions(actions: WidgetsApp.defaultActions, child: child),
);

// Whether the focus is in the tab bar.
bool _inBar() =>
    FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<GlassTabBar>() !=
    null;

// The node of the field's text, its own or the app's.
FocusNode _fieldFocus(WidgetTester tester) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.byType(GlassSearchField),
        matching: find.byType(EditableText),
      ),
    )
    .focusNode;

void main() {
  testWidgets('at rest the bar and the search circle stand 21 points from '
      'the sides and the bottom', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(_app(search));
    final bar = tester.getRect(find.byType(RawGlassSelector));
    expect(bar.left, 21);
    expect(bar.bottom, 874 - 21);
    final circle = tester.getRect(find.bySemanticsLabel('Search'));
    expect(circle, const Rect.fromLTWH(402 - 21 - 62, 874 - 83, 62, 62));
    expect(find.byType(GlassSearchField), findsNothing);
    expect(find.text('Results'), findsNothing);
  });

  testWidgets('a wide bar and its 44 point search circle stand as one group '
      '640 wide at the middle, 20 points above the bottom (iPhone 18 Pro in '
      'landscape, iOS 27.2 simulator)', (tester) async {
    GlassTestWindows.iPhoneLandscape.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(_app(search, tabs: 4, landscape: true));
    final bar = tester.getRect(find.byType(RawGlassSelector));
    expect(bar.left, 117);
    expect(bar.bottom, 402 - 20);
    expect(bar.height, 44);
    expect(
      tester.getRect(find.bySemanticsLabel('Search')),
      const Rect.fromLTWH(713, 338, 44, 44),
    );
  });

  testWidgets('an accessory stands across the group above the bar at rest, '
      'and above the tab circle while searching, 28 from the sides (iOS '
      '27.2 simulator)', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(_app(search, accessory: true));
    await tester.settleMotion();
    final accessory = find.byKey(const Key('accessory'));
    expect(
      tester.getRect(accessory),
      const Rect.fromLTWH(21 + 16, 735 + 8, 360 - 32, 48 - 16),
    );
    search.openView();
    await tester.settleMotion();
    expect(
      tester.getRect(accessory),
      const Rect.fromLTWH(28 + 16, 742 + 8, 346 - 32, 48 - 16),
    );
    expect(find.text('expanded'), findsOneWidget);
    search.closeView();
    await tester.settleMotion();
    expect(
      tester.getRect(accessory),
      const Rect.fromLTWH(21 + 16, 735 + 8, 360 - 32, 48 - 16),
    );
  });

  testWidgets('a search tab bar minimizes to two 48 point circles with the '
      'accessory between them, and a search opened from there leaves the '
      'tab circle in place', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(_app(search, minimizes: true, accessory: true));
    await tester.settleMotion();
    await dragContentUp(tester, 200);
    const tab = Rect.fromLTWH(28, 798, 48, 48);
    expect(tabBarBody(tester), tab);
    expect(
      tester.getRect(find.bySemanticsLabel('Search')),
      const Rect.fromLTWH(326, 798, 48, 48),
    );
    expect(find.text('inline'), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('accessory'))),
      const Rect.fromLTRB(90 + 16, 798 + 8, 312 - 16, 846 - 8),
    );

    await tester.tap(find.bySemanticsLabel('Search'));
    for (var i = 0; i < 30; i++) {
      await tester.pump(glassPumpStep);
      expect(tabBarBody(tester), tab, reason: 'frame $i');
    }
    await tester.settleMotion();
    expect(search.isOpen, isTrue);
    expect(find.text('expanded'), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('accessory'))),
      const Rect.fromLTWH(28 + 16, 742 + 8, 346 - 32, 48 - 16),
    );
  });

  testWidgets("the search circle takes the search's focus node and writes "
      'its states controller', (tester) async {
    final search = GlassSearchController();
    addTearDown(search.dispose);
    final focus = FocusNode(debugLabel: 'Search');
    addTearDown(focus.dispose);
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    await tester.pumpWidget(_app(search, states: states, focus: focus));
    expect(states.value, isEmpty);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.bySemanticsLabel('Search')));
    await tester.pump();
    expect(states.value, {WidgetState.hovered});
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(states.value, isEmpty);

    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    focus.requestFocus();
    await tester.pump();
    expect(focus.hasPrimaryFocus, isTrue);
    expect(states.value, {WidgetState.focused});
  });

  testWidgets('the search circle lifts under a finger as a glass button '
      'does', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(_app(search));
    final gesture = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel('Search')),
    );
    await tester.pumpMotionFrames(5);
    final lifted = tester
        .widgetList<GlassSurface>(
          find.descendant(
            of: find.bySemanticsLabel('Search'),
            matching: find.byType(GlassSurface),
          ),
        )
        .single
        .frame!
        .value;
    expect(lifted.scaleX, greaterThan(1.01));
    await gesture.up();
    await tester.pump();
    expect(search.isOpen, isTrue);
    await tester.settleMotion();
  });

  testWidgets('four tabs narrow to fit beside the search circle', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(_app(search, tabs: 4));
    final bar = tester.getRect(find.byType(RawGlassSelector));
    final circle = tester.getRect(find.bySemanticsLabel('Search'));
    expect(bar.left, 21);
    expect(bar.right, closeTo(circle.left - 8, 0.01));
    expect(
      tester.getRect(find.text('New')).right,
      lessThanOrEqualTo(bar.right),
    );
  });

  for (final direction in TextDirection.values) {
    testWidgets('two tabs keep their own width at the leading side of the '
        'search circle (${direction.name})', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final search = GlassSearchController();
      addTearDown(search.dispose);
      await tester.pumpWidget(_app(search, direction: direction));
      double x(String text) => tester.getCenter(find.text(text)).dx;
      final rtl = direction == TextDirection.rtl;
      final home = x('Home');
      final library = x('Library');
      final item = (library - home).abs() - 32;
      expect(
        rtl ? 402 - 21 - home : home - 21,
        closeTo(24 + item / 2, 0.01),
      );
      expect(2 * 24 + 32 + 2 * item, lessThan(290));
    });
  }

  testWidgets('the circle opens the search: the bar turns into the tab '
      'circle and the field takes the focus and rises over the keyboard', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(_app(search));
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.pump();
    expect(search.isOpen, isTrue);
    expect(find.text('Results'), findsOneWidget);
    expect(find.text('Page 0'), findsNothing);
    await tester.pumpMotionFrames(12);
    final focus = _fieldFocus(tester);
    expect(focus.hasFocus, isTrue);
    await tester.pumpWidget(_app(search, keyboard: 336));
    await tester.settleMotion();
    final field = _field(tester);
    expect(field.left, 8);
    expect(field.bottom, 874 - 336 - 8);
    expect(find.bySemanticsLabel('Close'), findsOneWidget);

    search.text = 'tea';
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pump();
    expect(search.text, isEmpty);
    expect(focus.hasFocus, isFalse);
    await tester.pumpWidget(_app(search));
    await tester.settleMotion();
    expect(
      _field(tester),
      const Rect.fromLTRB(88, 874 - 28 - 48, 374, 874 - 28),
    );
    expect(search.isOpen, isTrue);
  });

  testWidgets('Tab from the field leaves the bar for the search page: the '
      "close button, which the field's blur would take back from, takes no "
      'focus', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(_keys(_app(search)));
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.settleMotion();
    final field = _fieldFocus(tester);
    expect(field.hasPrimaryFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.settleMotion();
    expect(field.hasFocus, isFalse);
    expect(_inBar(), isFalse);
    expect(search.isOpen, isTrue);
    expect(find.text('Results'), findsOneWidget);
  });

  testWidgets("an app's field keeps its own node: it takes the focus 0.16 s "
      'after the tap, shows its placeholder, submits on Return and lets Tab '
      'leave it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    final node = FocusNode(debugLabel: 'app field');
    addTearDown(node.dispose);
    final submitted = <String>[];
    await tester.pumpWidget(
      _keys(
        _app(
          search,
          field: GlassSearchField(
            controller: search,
            focusNode: node,
            placeholder: 'Find plants',
            onSubmitted: submitted.add,
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.pump();
    await tester.pumpMotionFrames(9);
    expect(node.hasFocus, isFalse);
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    expect(node.hasPrimaryFocus, isTrue);
    expect(_fieldFocus(tester), same(node));
    await tester.settleMotion();
    expect(find.text('Find plants'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(node.hasFocus, isFalse);
    expect(_inBar(), isFalse);

    node.requestFocus();
    await tester.pump();
    tester.testTextInput.enterText('fern');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(submitted, ['fern']);
  });

  testWidgets('the field rises to 8 points above where the keyboard comes '
      'to rest as the platform announces it, ahead of the view inset', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final reader = GlassTestKeyboard();
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(_app(search, keyboardReader: reader));
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.pump();
    await tester.pumpMotionFrames(12);
    reader.announce(
      const GlassKeyboard(
        phase: GlassKeyboardPhase.showing,
        restHeight: 336,
        duration: Duration(milliseconds: 250),
      ),
    );
    await tester.pumpWidget(_app(search, keyboard: 40, keyboardReader: reader));
    await tester.settleMotion();
    expect(_field(tester).bottom, 874 - 336 - 8);
  });

  testWidgets('with an early keyboard the field rises with the morph, one '
      'shape from its first frame', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(_app(search));
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.pump();
    await tester.pumpWidget(_app(search, keyboard: 336));
    await tester.pumpMotionFrames(20);
    final body = tester.getRect(
      find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == '_SearchCircle',
      ),
    );
    final field = _field(tester);
    expect(field.bottom, lessThan(874 - 28 - 20), reason: 'already rising');
    expect(body.bottom, lessThan(874 - 28 - 20), reason: 'the body with it');
  });

  testWidgets('the tab circle closes the search and clears the query', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(_app(search));
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.settleMotion();
    FocusManager.instance.primaryFocus?.unfocus();
    search.text = 'tea';
    await tester.settleMotion();
    await tester.tapAt(const Offset(28 + 24, 874 - 28 - 24));
    await tester.pump();
    expect(search.isOpen, isFalse);
    await tester.pump(glassPumpStep);
    expect(search.text, isEmpty);
    await tester.settleMotion();
    expect(find.byType(GlassSearchField), findsNothing);
    expect(find.text('Page 0'), findsOneWidget);
    final bar = tester.getRect(find.byType(RawGlassSelector));
    expect(bar.left, 21);
    await tester.tap(find.text('Library'));
    await tester.settleMotion();
    expect(find.text('Page 1'), findsOneWidget);
  });

  testWidgets("the search circle's field keeps its text between Large and "
      'Extra Extra Large while it has no focus', (tester) async {
    final search = GlassSearchController();
    addTearDown(search.dispose);
    Future<double> sizeAt(double scale) async {
      await tester.pumpWidget(_app(search, textScale: scale));
      await tester.pump();
      return tester.getSize(find.text('Search')).height;
    }

    final large = await sizeAt(1);
    final xxl = await sizeAt(21 / 17);
    expect(xxl, greaterThan(large));
    expect(await sizeAt(14 / 17), large);
    expect(await sizeAt(40 / 17), xxl);
  });

  testWidgets('a finger on the tab circle while searching lifts it and drags '
      'into tab scrubbing just like a minimized bar', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(_app(search, tabs: 3));
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.settleMotion();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.settleMotion();
    expect(search.isOpen, isTrue);

    const circleCenter = Offset(28 + 24, 874 - 28 - 24);
    final restWidth = tabBarBody(tester).width;
    expect(restWidth, closeTo(48, 0.5));

    final gesture = await tester.startGesture(circleCenter);
    await tester.pumpMotionFrames(10);
    // Circle lifts under finger just like minimized-with-accessory.
    expect(tabBarBody(tester).width, greaterThan(restWidth + 2));

    // Drag right past 4 pt hysteresis across to the second tab ("Library").
    await gesture.moveTo(const Offset(180, 874 - 28 - 24));
    await tester.pump(glassPumpStep);
    expect(search.isOpen, isFalse);
    await tester.pumpMotionFrames(6);
    await gesture.up();
    await tester.settleMotion();
    expect(find.text('Page 1'), findsOneWidget);
  });
}
