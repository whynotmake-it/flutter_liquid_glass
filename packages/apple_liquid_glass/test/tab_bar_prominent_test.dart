import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'motion_laws/support/onset.dart' show criticalStep;

class const _Bar(final List<int> picks) extends StatefulWidget {
  @override
  State<_Bar> createState() => _BarState();
}

class _BarState() extends State<_Bar> {
  int selected = 0;

  @override
  Widget build(BuildContext context) => GlassTabBar(
    destinations: [
      for (final (i, name) in ['One', 'Two', 'Add', 'Four'].indexed)
        GlassTabDestination(
          icon: SizedBox.square(key: Key('glyph $i'), dimension: 24),
          label: Text(name),
          prominent: i == 2,
        ),
    ],
    selectedIndex: selected,
    onDestinationSelected: (index) => setState(() {
      widget.picks.add(index);
      selected = index;
    }),
  );
}

Widget _app(Widget child) => MediaQuery(
  data: const MediaQueryData(),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 21),
          child: SizedBox(width: 360, child: child),
        ),
      ),
    ),
  ),
);

double _lens(WidgetTester tester) => tester
    .widgetList<GlassSurface>(find.byType(GlassSurface))
    .where((surface) => surface.role == GlassRole.lens)
    .single
    .frame!
    .value
    .opacity;

class const _Toggle({
  required final List<String> names,

  /// Whether the Add tab is there only while prominent.
  final bool addsTab = false,
}) extends StatefulWidget {
  @override
  State<_Toggle> createState() => _ToggleState();
}

class _ToggleState() extends State<_Toggle> {
  bool prominent = false;

  void toggle({required bool on}) => setState(() => prominent = on);

  @override
  Widget build(BuildContext context) => GlassTabBar(
    destinations: [
      for (final name in widget.names)
        if (prominent || name != 'Add' || !widget.addsTab)
          GlassTabDestination(
            id: name,
            icon: RepaintBoundary(
              child: SizedBox.square(key: Key('glyph $name'), dimension: 24),
            ),
            label: Text(name),
            prominent: prominent && name == 'Add',
          ),
    ],
    selectedIndex: 0,
    onDestinationSelected: (_) {},
  );
}

// Where a glyph is drawn and how opaque: its layer's offsets and
// translations in the view, and the opacities above it.
(double, double) _glyph(WidgetTester tester, Finder glyph) {
  final boundary = tester.renderObject<RenderBox>(
    find.ancestor(of: glyph, matching: find.byType(RepaintBoundary)).first,
  );
  Layer? layer = boundary.debugLayer;
  var x = 0.0;
  var opacity = 1.0;
  while (layer != null) {
    switch (layer) {
      case MotionTransitionLayer(:final total, :final alpha):
        x += total.getTranslation().x;
        opacity *= (alpha ?? 255) / 255;
      case TransformLayer(:final offset, :final transform?):
        x += offset.dx + transform.getTranslation().x;
      case OpacityLayer(:final offset, :final alpha?):
        x += offset.dx;
        opacity *= alpha / 255;
      case OffsetLayer(:final offset):
        x += offset.dx;
      default:
    }
    layer = layer.parent;
  }
  return (x + boundary.size.width / 2, opacity);
}

Finder _circleGlyph() => find.descendant(
  of: find.byType(RawGlassButton),
  matching: find.byKey(const Key('glyph Add')),
);

Finder _tabGlyph(String name) => find
    .descendant(
      of: find.byType(RawGlassSelector),
      matching: find.byKey(Key('glyph $name')),
    )
    .first;

void main() {
  testWidgets('a prominent tab stands in a 62 point circle at the trailing '
      'side beside a 290 point bar; selected, its glyph takes the tint and '
      "the bar's lens fades over 0.25 s (iOS 27.2 simulator)", (tester) async {
    final picks = <int>[];
    await tester.pumpWidget(_app(_Bar(picks)));
    await tester.pump();
    final circle = tester.getRect(find.byType(RawGlassButton));
    expect(circle.size, const Size(62, 62));
    expect(circle.left, moreOrLessEquals(319));
    expect(
      tester.getSize(find.byType(RawGlassSelector)).width,
      moreOrLessEquals(290),
    );
    expect(find.text('Add'), findsNothing, reason: 'the circle has no title');
    expect(
      tester
          .widget<GlassSurface>(
            find.descendant(
              of: find.byType(RawGlassButton),
              matching: find.byType(GlassSurface),
            ),
          )
          .role,
      GlassRole.bar,
      reason: 'the glass of the search circle',
    );
    expect(_lens(tester), 1);

    await tester.tap(find.byType(RawGlassButton));
    await tester.pump();
    await tester.pumpMotionFrames(8);
    expect(picks, [2]);
    expect(_lens(tester), inExclusiveRange(0.2, 0.8));
    await tester.settleMotion();
    expect(_lens(tester), 0);
    final glyph = find.descendant(
      of: find.byType(RawGlassButton),
      matching: find.byKey(const Key('glyph 2')),
    );
    expect(
      IconTheme.of(tester.element(glyph)).color,
      isSameColorAs(const Color(0xFF0088FF)),
    );

    await tester.tap(find.text('Four').first);
    await tester.settleMotion();
    expect(picks, [2, 3]);
    expect(_lens(tester), 1);
  });
  testWidgets('a disabled prominent tab draws as an enabled one and takes '
      "no tap; its badge stands 2 below the circle's top and 7 inside its "
      "glyph's trailing edge and reads as the circle's value", (tester) async {
    final picks = <int>[];
    Widget bar({required bool enabled}) => GlassTabBar(
      destinations: [
        for (final (i, name) in ['One', 'Two', 'Add'].indexed)
          GlassTabDestination(
            icon: SizedBox.square(key: Key('glyph $i'), dimension: 24),
            label: Text(name),
            prominent: i == 2,
            enabled: i != 2 || enabled,
            badge: i == 2 ? const GlassBadge.count(3) : null,
          ),
      ],
      selectedIndex: 0,
      onDestinationSelected: picks.add,
    );
    final glyph = find.descendant(
      of: find.byType(RawGlassButton),
      matching: find.byKey(const Key('glyph 2')),
    );
    await tester.pumpWidget(_app(bar(enabled: true)));
    await tester.pump();
    final enabledColor = IconTheme.of(tester.element(glyph)).color;

    await tester.pumpWidget(_app(bar(enabled: false)));
    await tester.pump();
    expect(IconTheme.of(tester.element(glyph)).color, enabledColor);
    await tester.tap(find.byType(RawGlassButton));
    await tester.pump();
    expect(picks, isEmpty);

    final circle = tester.getRect(find.byType(RawGlassButton));
    final badge = tester.getRect(find.byType(GlassBadge));
    expect(badge.top, moreOrLessEquals(circle.top + 2));
    expect(
      badge.left,
      moreOrLessEquals(tester.getRect(glyph).right - 7),
    );
    expect(
      tester.getSemantics(find.byType(RawGlassButton)),
      matchesSemantics(
        label: 'Add',
        value: '3',
        isButton: true,
        hasSelectedState: true,
        hasEnabledState: true,
      ),
    );

    await tester.pumpWidget(
      _app(
        GlassTabBar(
          destinations: [
            for (final (i, name) in ['One', 'Two', 'Add'].indexed)
              GlassTabDestination(
                icon: SizedBox.square(key: Key('glyph $i'), dimension: 24),
                label: Text(name),
                prominent: i == 2,
              ),
          ],
          selectedIndex: 2,
          onDestinationSelected: picks.add,
        ),
      ),
    );
    await tester.pump();
    expect(
      tester.getSemantics(find.byType(RawGlassButton)),
      matchesSemantics(
        label: 'Add',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
  });

  testWidgets('Tab reaches the circle after the bar, which selects on '
      'Return; with the circle selected, Tab back enters the bar at the tab '
      'focused last', (tester) async {
    final picks = <int>[];
    await tester.pumpWidget(
      Shortcuts(
        shortcuts: WidgetsApp.defaultShortcuts,
        child: Actions(
          actions: WidgetsApp.defaultActions,
          child: FocusScope(autofocus: true, child: _app(_Bar(picks))),
        ),
      ),
    );
    await tester.pump();
    bool on<T extends Widget>() =>
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<T>() !=
        null;

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(on<RawGlassSelector>(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(picks, [1], reason: 'a tab bar selects as focus moves');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(on<RawGlassSelector>(), isFalse);
    expect(
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<RawGlassButton>(),
      isNotNull,
      reason: 'the circle is its own stop',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.settleMotion();
    expect(picks, [1, 2]);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(on<RawGlassSelector>(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.settleMotion();
    expect(picks, [1, 2, 1], reason: 'the tab focused last, not the first');
  });

  testWidgets('under a bottom accessory two tabs span the 290 point bar '
      'beside the prominent circle (iOS 27.2 simulator)', (tester) async {
    await tester.pumpWidget(
      _app(
        GlassTabBar(
          destinations: [
            for (final (i, name) in ['One', 'Two', 'Add'].indexed)
              GlassTabDestination(
                icon: SizedBox.square(key: Key('glyph $i'), dimension: 24),
                label: Text(name),
                prominent: i == 2,
              ),
          ],
          selectedIndex: 0,
          bottomAccessory: const Text('Now Playing'),
          onDestinationSelected: (_) {},
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Now Playing'), findsOneWidget);
    expect(find.byType(RawGlassButton), findsOneWidget);
    expect(
      tester.getSize(find.byType(RawGlassSelector)).width,
      moreOrLessEquals(290),
    );
  });

  testWidgets('a prominent tab set inside an animation brings its circle in '
      'from half its width toward the trailing side, fading in, on a '
      'critically damped 0.3 s spring while the bar shrinks to 290, and '
      'takes it out as the mirror (iOS 27.2 simulator: x 350 to 319); the '
      'bar keeps its state', (tester) async {
    await tester.pumpWidget(
      _app(const _Toggle(names: ['One', 'Two', 'Add', 'Four'])),
    );
    await tester.pump();
    final toggle = tester.state<_ToggleState>(find.byType(_Toggle));
    final selector = tester.state(find.byType(RawGlassSelector));
    expect(find.byType(RawGlassButton), findsNothing);
    final four = _glyph(tester, _tabGlyph('Four')).$1;

    withSpring(const Spring.response(0.8), () => toggle.toggle(on: true));
    await tester.pump();
    expect(tester.state(find.byType(RawGlassSelector)), same(selector));
    await tester.pumpMotionFrames(6);
    final shown = criticalStep(0.3, 0.096);
    final (x, opacity) = _glyph(tester, _circleGlyph());
    expect(opacity, closeTo(shown, 0.12));
    expect(x - 350, closeTo(31 * (1 - shown), 4));
    expect(_glyph(tester, _tabGlyph('Four')).$1, lessThan(four - 1));
    await tester.settleMotion();
    final (restX, restOpacity) = _glyph(tester, _circleGlyph());
    expect(restX, moreOrLessEquals(350));
    expect(restOpacity, 1);
    expect(
      tester.getSize(find.byType(RawGlassSelector)).width,
      moreOrLessEquals(290),
    );

    withSpring(const Spring.response(0.8), () => toggle.toggle(on: false));
    await tester.pump();
    await tester.pumpMotionFrames(6);
    final (outX, outOpacity) = _glyph(tester, _circleGlyph());
    expect(outOpacity, closeTo(1 - shown, 0.12));
    expect(outX - 350, closeTo(31 * shown, 4));
    await tester.settleMotion();
    expect(find.byType(RawGlassButton), findsNothing);
    expect(tester.state(find.byType(RawGlassSelector)), same(selector));
    expect(
      tester.getSize(find.byType(RawGlassSelector)).width,
      moreOrLessEquals(360),
    );
    expect(_glyph(tester, _tabGlyph('Four')).$1, moreOrLessEquals(four));
  });

  testWidgets('on liquid glass the circle comes and goes with the bar '
      'moving between drawn alone and drawn in a group with it', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassScope(
            renderer: LiquidGlassRenderer(),
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: EdgeInsets.only(left: 21),
                child: SizedBox(
                  width: 360,
                  child: RepaintBoundary(
                    child: _Toggle(names: ['One', 'Two', 'Add', 'Four']),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final toggle = tester.state<_ToggleState>(find.byType(_Toggle));
    final selector = tester.state(find.byType(RawGlassSelector));
    for (final on in [true, false, true]) {
      withSpring(const Spring.response(0.8), () => toggle.toggle(on: on));
      await tester.pumpMotionFrames(6);
      expect(tester.takeException(), isNull);
      await tester.settleMotion();
      expect(tester.takeException(), isNull);
      expect(find.byType(RawGlassButton), on ? findsOneWidget : findsNothing);
      expect(tester.state(find.byType(RawGlassSelector)), same(selector));
    }
    expect(
      tester.getSize(find.byType(RawGlassSelector)).width,
      moreOrLessEquals(290),
    );
  });

  testWidgets('a bar moved beside a new circle keeps its tabs where they '
      'were drawn and slides them to their new places; outside an '
      'animation its tabs jump while the circle still slides', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const _Toggle(names: ['One', 'Two', 'Add'], addsTab: true)),
    );
    await tester.pump();
    final toggle = tester.state<_ToggleState>(find.byType(_Toggle));
    final one = _glyph(tester, _tabGlyph('One')).$1;

    withSpring(const Spring.response(0.8), () => toggle.toggle(on: true));
    await tester.pump();
    expect(_glyph(tester, _tabGlyph('One')).$1, moreOrLessEquals(one));
    await tester.settleMotion();
    final moved = _glyph(tester, _tabGlyph('One')).$1;
    expect(moved, lessThan(one - 10));

    toggle.toggle(on: false);
    await tester.pump();
    expect(_glyph(tester, _tabGlyph('One')).$1, moreOrLessEquals(one));
    await tester.settleMotion();
    expect(find.byType(RawGlassButton), findsNothing);
    toggle.toggle(on: true);
    await tester.pump();
    expect(_glyph(tester, _tabGlyph('One')).$1, moreOrLessEquals(moved));
    await tester.pumpMotionFrames(6);
    expect(
      _glyph(tester, _circleGlyph()).$2,
      closeTo(criticalStep(0.3, 0.096), 0.12),
    );
  });

  testWidgets('a prominent tab minimizes with its bar and places a bottom '
      'accessory inline between the two 48 point circles, and dragging from '
      'the minimized circle expands and scrubs tabs', (tester) async {
    GlassTestWindows.iPhone.apply(tester);

    final controller = GlassTabController();
    addTearDown(controller.dispose);

    Widget scrollingPage() => GlassPageScaffold(
      child: GlassContentScroll(
        child: ListView(
          children: [
            for (var r = 0; r < 60; r++) SizedBox(key: ValueKey(r), height: 50),
          ],
        ),
      ),
    );

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: GlassTestWindows.iPhone.size,
          devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
          padding: GlassTestWindows.iPhone.padding,
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            child: GlassTabScaffold(
              controller: controller,
              minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown,
              bottomAccessory: Builder(
                builder: (context) => Text(
                  GlassTabBar.accessoryPlacementOf(context).name,
                  key: const Key('accessory-placement'),
                ),
              ),
              tabs: [
                for (final (i, name) in ['One', 'Two', 'Three', 'Add'].indexed)
                  GlassTab(
                    id: name,
                    icon: SizedBox.square(key: Key('glyph $i'), dimension: 24),
                    label: Text(name),
                    prominent: i == 3,
                    builder: (_) => scrollingPage(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // Expanded: 62x62 prominent circle at x=319, expanded accessory above.
    final expandedCircle = tester.getRect(find.byType(RawGlassButton));
    expect(expandedCircle.size, const Size(62, 62));
    expect(expandedCircle.left, moreOrLessEquals(319));
    expect(find.text('expanded'), findsOneWidget);

    // Scroll down to minimize.
    final scroll = await tester.startGesture(const Offset(201, 400));
    for (var i = 0; i < 20; i++) {
      await scroll.moveBy(const Offset(0, -7));
      await tester.pump(glassPumpStep);
    }
    await tester.pump(const Duration(milliseconds: 200));
    await scroll.up();
    await tester.settleMotion();

    // Minimized: prominent circle shrinks to 48x48 at x=326 (21+360-7-48).
    final minimizedCircle = tester.getRect(find.byType(RawGlassButton));
    expect(minimizedCircle.size.width, moreOrLessEquals(48, epsilon: 0.5));
    expect(minimizedCircle.size.height, moreOrLessEquals(48, epsilon: 0.5));
    expect(minimizedCircle.left, moreOrLessEquals(326, epsilon: 0.5));
    expect(find.text('inline'), findsOneWidget);

    // Inline accessory sits 14 pt between the two 48 pt circles ([90..312]).
    final accessorySurface = tester
        .widgetList<GlassSurface>(find.byType(GlassSurface))
        .firstWhere(
          (s) =>
              s.role == GlassRole.bar &&
              s.frame?.value.rect != null &&
              s.frame!.value.rect!.height == 48 &&
              s.frame!.value.rect!.width > 100,
        );
    final inlineRect = accessorySurface.frame!.value.rect!;
    expect(inlineRect.width, moreOrLessEquals(222, epsilon: 1));
    expect(inlineRect.height, moreOrLessEquals(48, epsilon: 0.5));

    // Drag from the minimized leading circle (center ~ 52, 822) onto tab 1.
    final scrub = await tester.startGesture(
      Offset(52, minimizedCircle.center.dy),
    );
    await tester.pumpMotionFrames(4);
    await scrub.moveTo(Offset(170, minimizedCircle.center.dy));
    await tester.pumpMotionFrames(10);
    await scrub.up();
    await tester.settleMotion();

    expect(controller.selectedTab, 'Two');
    expect(find.text('expanded'), findsOneWidget);
    final restoredCircle = tester.getRect(find.byType(RawGlassButton));
    expect(restoredCircle.size.width, moreOrLessEquals(62, epsilon: 0.5));
    expect(restoredCircle.left, moreOrLessEquals(319, epsilon: 0.5));
  });

  testWidgets('scrolling while the prominent tab is selected minimizes both '
      'circles and scrubbing from the leading circle selects a bar tab', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);

    final controller = GlassTabController(initialTab: 'Add');
    addTearDown(controller.dispose);

    Widget scrollingPage() => GlassPageScaffold(
      child: GlassContentScroll(
        child: ListView(
          children: [
            for (var r = 0; r < 60; r++) SizedBox(key: ValueKey(r), height: 50),
          ],
        ),
      ),
    );

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: GlassTestWindows.iPhone.size,
          devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
          padding: GlassTestWindows.iPhone.padding,
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            child: GlassTabScaffold(
              controller: controller,
              minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown,
              tabs: [
                for (final (i, name) in ['One', 'Two', 'Three', 'Add'].indexed)
                  GlassTab(
                    id: name,
                    icon: SizedBox.square(key: Key('glyph $i'), dimension: 24),
                    label: Text(name),
                    prominent: i == 3,
                    builder: (_) => scrollingPage(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(_lens(tester), 0);

    // Scroll down on the prominent tab page.
    final scroll = await tester.startGesture(const Offset(201, 400));
    for (var i = 0; i < 20; i++) {
      await scroll.moveBy(const Offset(0, -7));
      await tester.pump(glassPumpStep);
    }
    await tester.pump(const Duration(milliseconds: 200));
    await scroll.up();
    await tester.settleMotion();

    final minimizedCircle = tester.getRect(find.byType(RawGlassButton));
    expect(minimizedCircle.size.width, moreOrLessEquals(48, epsilon: 0.5));

    // Scrub from the leading circle onto tab 1: expands bar and selects tab 1.
    final scrub = await tester.startGesture(
      Offset(52, minimizedCircle.center.dy),
    );
    await tester.pumpMotionFrames(4);
    await scrub.moveTo(Offset(170, minimizedCircle.center.dy));
    await tester.pumpMotionFrames(10);
    await scrub.up();
    await tester.settleMotion();

    expect(controller.selectedTab, 'Two');
    expect(_lens(tester), 1);
  });

  testWidgets('trailingBuilder and accessoryBuilder participate in the same '
      'minimize geometry and inline accessory layout', (tester) async {
    GlassTestWindows.iPhone.apply(tester);

    GlassTabBarTrailingDetails? seenTrailing;
    GlassTabBarAccessoryDetails? seenAccessory;

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: GlassTestWindows.iPhone.size,
          devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
          padding: GlassTestWindows.iPhone.padding,
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            child: GlassFloatingTabBar(
              tabBar: GlassTabBar(
                minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown,
                destinations: [
                  for (final name in ['One', 'Two', 'Three'])
                    GlassTabDestination(
                      icon: const SizedBox.square(dimension: 24),
                      label: Text(name),
                    ),
                ],
                selectedIndex: 0,
                onDestinationSelected: (_) {},
                bottomAccessory: const Text('Custom Accessory'),
                accessoryBuilder: (context, details) {
                  seenAccessory = details;
                  return SizedBox.expand(
                    key: const Key('custom-accessory'),
                    child: details.child,
                  );
                },
                trailing: GlassTabBarCustomTrailing((context, details) {
                  seenTrailing = details;
                  return const SizedBox.expand(key: Key('custom-trailing'));
                }),
              ),
              child: GlassPageScaffold(
                child: GlassContentScroll(
                  child: ListView(
                    children: [
                      for (var r = 0; r < 60; r++)
                        SizedBox(key: ValueKey(r), height: 50),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(seenTrailing, isNotNull);
    expect(seenAccessory, isNotNull);
    expect(
      tester.getRect(find.byKey(const Key('custom-trailing'))).size,
      const Size(62, 62),
    );
    expect(seenAccessory!.placement.value, GlassTabAccessoryPlacement.expanded);

    // Scroll down to minimize.
    final scroll = await tester.startGesture(const Offset(201, 400));
    for (var i = 0; i < 20; i++) {
      await scroll.moveBy(const Offset(0, -7));
      await tester.pump(glassPumpStep);
    }
    await tester.pump(const Duration(milliseconds: 200));
    await scroll.up();
    await tester.settleMotion();

    expect(seenTrailing!.minimized.value, moreOrLessEquals(1, epsilon: 0.02));
    final shrunk = tester.getRect(find.byKey(const Key('custom-trailing')));
    expect(shrunk.size.width, moreOrLessEquals(48, epsilon: 0.5));
    expect(shrunk.left, moreOrLessEquals(326, epsilon: 0.5));
    expect(seenAccessory!.placement.value, GlassTabAccessoryPlacement.inline);
    expect(
      seenAccessory!.frame.value.rect!.width,
      moreOrLessEquals(222, epsilon: 1),
    );
  });
}
