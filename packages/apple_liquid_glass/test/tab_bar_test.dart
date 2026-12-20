import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'presentations/support.dart' show focusedLabel;

// The room an iPhone 16 Pro gives its bar: 402 points less 21 at each side.
const double _phoneRoom = 360;

Widget _app(
  Widget child, {
  GlassRenderer renderer = const FlatGlassRenderer(),
  GlassThemeData theme = const GlassThemeData(),
  TextDirection direction = TextDirection.ltr,
  double room = _phoneRoom,
}) => MediaQuery(
  data: const MediaQueryData(),
  child: Directionality(
    textDirection: direction,
    child: GlassScope(
      renderer: renderer,
      theme: theme,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: room),
          child: child,
        ),
      ),
    ),
  ),
);

Widget _keys(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, _) => _app(child, direction: direction),
    );

List<GlassTabDestination> _tabs(int count) => [
  for (var i = 0; i < count; i++)
    GlassTabDestination(
      icon: const SizedBox.square(dimension: 24),
      label: Text('Tab $i'),
    ),
];

class const _Controlled({
  final int count = 4,
  final ValueChanged<int>? onSelected,
  final GlassTabBarStyle? style,
}) extends StatefulWidget {
  @override
  State<_Controlled> createState() => _ControlledState();
}

class _ControlledState() extends State<_Controlled> {
  int index = 0;

  @override
  Widget build(BuildContext context) => GlassTabBar(
    destinations: _tabs(widget.count),
    selectedIndex: index,
    style: widget.style,
    onDestinationSelected: (next) {
      widget.onSelected?.call(next);
      setState(() => index = next);
    },
  );
}

class _Probe() {
  int builds = 0;
  GlassSelectorDetails? details;

  Widget build(BuildContext context, GlassSelectorDetails details) {
    builds++;
    this.details = details;
    return details.items();
  }

  GlassFrame get lens => details!.lens.value;
}

Offset _at(WidgetTester tester, int tab) =>
    tester.getCenter(find.text('Tab $tab'));

// A tab scaffold whose bar minimizes on a scroll down, on an iPhone 16 Pro
// or, [landscape], an iPhone 18 Pro on its side; each glyph and title is a
// repaint boundary, so its layer tells where it was painted.
Widget _minimizing(
  WidgetTester tester, {
  bool landscape = false,
  TextDirection direction = TextDirection.ltr,
  Widget? badge,
  Widget? accessory,
  GlassThemeData theme = const GlassThemeData(),
}) {
  final size = landscape ? const Size(874, 402) : const Size(402, 874);
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      devicePixelRatio: 3,
      padding: landscape
          ? const EdgeInsets.only(left: 62, right: 62, bottom: 20)
          : const EdgeInsets.only(top: 62, bottom: 34),
    ),
    child: Directionality(
      textDirection: direction,
      child: GlassTestScope(
        theme: theme,
        child: GlassTabScaffold(
          minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown,
          bottomAccessory: accessory,
          tabs: [
            for (final (i, name) in ['One', 'Two', 'Three'].indexed)
              GlassTab(
                id: name,
                icon: RepaintBoundary(
                  key: Key('glyph $i'),
                  child: SizedBox.square(dimension: landscape ? 20 : 24),
                ),
                label: RepaintBoundary(key: Key('title $i'), child: Text(name)),
                badge: i == 0 ? badge : null,
                builder: (context) => GlassPageScaffold(
                  child: GlassContentScroll(
                    child: ListView(
                      children: [
                        for (var r = 0; r < 60; r++) const SizedBox(height: 50),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

// Drags the content up by [distance] in twenty moves, pumping [step] at a
// time for [each] after every move, and [after] each step.
Future<void> _scrollDown(
  WidgetTester tester, {
  required Offset from,
  double distance = 200,
  Duration step = glassPumpStep,
  int each = 1,
  void Function()? after,
}) async {
  final gesture = await tester.startGesture(from);
  for (var i = 0; i < 20; i++) {
    await gesture.moveBy(Offset(0, -distance / 20));
    for (var j = 0; j < each; j++) {
      await tester.pump(step);
      after?.call();
    }
  }
  await gesture.up();
  for (var i = 0; i < 120; i++) {
    await tester.pump(step);
    after?.call();
  }
}

// The layer of the repaint boundary keyed [key] in the selected look's copy
// of the first tab, which travels to the minimized circle.
OffsetLayer _copyLayer(WidgetTester tester, Key key) {
  final copy = find.byWidgetPredicate(
    (widget) => switch (widget.key) {
      ValueKey(value: (1, _)) => true,
      _ => false,
    },
    skipOffstage: false,
  );
  return tester
          .renderObject<RenderBox>(
            find
                .descendant(
                  of: copy,
                  matching: find.byKey(key, skipOffstage: false),
                  skipOffstage: false,
                )
                .first,
          )
          .debugLayer!
      as OffsetLayer;
}

void main() {
  testWidgets('the bar is 62 tall and as wide as its tabs', (tester) async {
    final probe = _Probe();
    await tester.pumpWidget(
      _app(
        GlassTabBar(
          destinations: _tabs(4),
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          style: GlassTabBarStyle(builder: probe.build),
        ),
      ),
    );
    expect(tester.getSize(find.byType(RawGlassSelector)), const Size(360, 62));
    expect(
      probe.lens.rect,
      Rect.fromCenter(
        center: const Offset(51.5, 31),
        width: 95,
        height: 54,
      ),
    );
    await tester.pumpWidget(
      _app(
        GlassTabBar(
          destinations: [
            for (var i = 0; i < 5; i++)
              GlassTabDestination(
                icon: const SizedBox.square(dimension: 24),
                label: Text('$i'),
              ),
          ],
          selectedIndex: 0,
          onDestinationSelected: (_) {},
        ),
      ),
    );
    expect(tester.getSize(find.byType(RawGlassSelector)), const Size(360, 62));
    await tester.pumpWidget(_app(const _Controlled(count: 5)));
    expect(tester.getSize(find.byType(RawGlassSelector)), const Size(360, 62));
  });

  testWidgets('long titles leave a bar of four tabs as it is and end in an '
      'ellipsis', (tester) async {
    await tester.pumpWidget(
      _app(
        GlassTabBar(
          destinations: [
            for (var i = 0; i < 4; i++)
              GlassTabDestination(
                icon: const SizedBox.square(key: Key('icon'), dimension: 24),
                label: Text('A very long title $i'),
              ),
          ],
          selectedIndex: 0,
          onDestinationSelected: (_) {},
        ),
      ),
    );
    expect(tester.getSize(find.byType(RawGlassSelector)), const Size(360, 62));
    expect(tester.takeException(), isNull);
    final title = find.text('A very long title 1').first;
    expect(tester.getSize(title).height, lessThan(30));
    expect(
      tester
          .widget<RichText>(
            find.descendant(of: title, matching: find.byType(RichText)),
          )
          .overflow,
      TextOverflow.ellipsis,
    );
  });

  testWidgets('a title too wide for its room draws its glyphs closer, by the '
      'least of up to 1.2 points that fits, or by 1.2 with an ellipsis; one '
      'that fits stands as it is', (tester) async {
    const titles = ['Fits', 'Searches', 'Settings and more', 'Library', 'Me'];
    await tester.pumpWidget(
      _app(
        GlassTabBar(
          destinations: [
            for (final title in titles)
              GlassTabDestination(
                icon: const SizedBox.square(dimension: 24),
                label: Text(title),
              ),
          ],
          selectedIndex: 0,
          onDestinationSelected: (_) {},
        ),
      ),
    );
    RenderParagraph paragraph(String title) => tester.renderObject(
      find.descendant(of: find.text(title), matching: find.byType(RichText)),
    );
    // Every title has the same style; 'Fits' stands untightened.
    double tightening(String title) =>
        (paragraph('Fits').text.style!.letterSpacing ?? 0) -
        (paragraph(title).text.style!.letterSpacing ?? 0);

    expect(tightening('Fits'), 0);
    expect(tightening('Library'), 0);
    expect(paragraph('Fits').didExceedMaxLines, isFalse);
    // Its room is its button less 21.72; widths round up to the pixel.
    final ratio = tester.view.devicePixelRatio;
    double pixels(double width) => (width * ratio).ceilToDouble() / ratio;
    final searches = paragraph('Searches');
    final room = searches.constraints.maxWidth;
    final squeezed = tightening('Searches');
    expect(squeezed, inExclusiveRange(0, 1.2));
    expect(searches.didExceedMaxLines, isFalse);
    const glyphs = 8;
    final natural = searches.size.width + squeezed * glyphs;
    expect(natural, greaterThan(room));
    // The search stops within 1.2 / 64 of the least tightening that fits.
    expect(
      pixels(natural - (squeezed - 1.2 / 64) * glyphs),
      greaterThan(room),
    );
    expect(
      pixels(natural - (squeezed + 1.2 / 64) * glyphs),
      lessThanOrEqualTo(room),
    );
    expect(tightening('Settings and more'), moreOrLessEquals(1.2));
    expect(paragraph('Settings and more').didExceedMaxLines, isTrue);
  });

  testWidgets('a bar of two or three tabs hugs its widest title, up to what '
      'it is given', (tester) async {
    Widget two(String title) => SizedBox(
      width: 360,
      child: Center(
        child: GlassTabBar(
          destinations: [
            GlassTabDestination(
              icon: const SizedBox.square(dimension: 24),
              label: Text(title),
            ),
            const GlassTabDestination(
              icon: SizedBox.square(dimension: 24),
              label: Text('B'),
            ),
          ],
          selectedIndex: 0,
          onDestinationSelected: (_) {},
        ),
      ),
    );
    await tester.pumpWidget(_app(two('A')));
    expect(tester.getSize(find.byType(RawGlassSelector)), const Size(188, 62));
    await tester.pumpWidget(_app(two('A title of some length')));
    final wide = tester.getSize(find.byType(RawGlassSelector));
    expect(wide.width, greaterThan(188));
    expect(wide.height, 62);
    await tester.pumpWidget(_app(two('A title of some length ' * 20)));
    expect(tester.getSize(find.byType(RawGlassSelector)), const Size(360, 62));
  });

  testWidgets('a bar given a tight box wider than it asks stands at its '
      'middle, as wide as it asks', (tester) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        _app(
          SizedBox(
            key: const Key('box'),
            width: 553,
            height: 62,
            child: GlassTabBar(
              destinations: _tabs(3),
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ),
          direction: direction,
          room: 553,
        ),
      );
      final box = tester.getRect(find.byKey(const Key('box')));
      final bar = tester.getRect(find.byType(RawGlassSelector));
      expect(box.width, 553);
      expect(bar.width, lessThan(553));
      expect(bar.center, box.center);
      final tabs = [
        for (var i = 0; i < 3; i++) tester.getCenter(find.text('Tab $i').first),
      ];
      expect(tabs.first.dx, greaterThan(bar.left));
      expect(tabs.last.dx, lessThan(bar.right));
    }
  });

  testWidgets('an action circle is a glass button: Enter presses it from '
      'the keyboard and a disabled one takes no tap', (tester) async {
    var pressed = 0;
    Widget bar({required bool enabled}) => _keys(
      SizedBox(
        width: 360,
        child: GlassTabBar(
          destinations: _tabs(2),
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          trailing: GlassTabBarAction(
            icon: const SizedBox.square(key: Key('action'), dimension: 24),
            semanticLabel: 'New',
            onPressed: enabled ? () => pressed++ : null,
          ),
        ),
      ),
    );
    await tester.pumpWidget(bar(enabled: true));
    final semantics = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.bySemanticsLabel('New')),
      matchesSemantics(
        label: 'New',
        isButton: true,
        isEnabled: true,
        hasEnabledState: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    semantics.dispose();
    final focus = Focus.of(tester.element(find.byKey(const Key('action'))));
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(pressed, 1);
    await tester.pumpWidget(bar(enabled: false));
    await tester.tap(find.byKey(const Key('action')), warnIfMissed: false);
    await tester.pump();
    expect(pressed, 1);
  });

  testWidgets('the glyph stands at 24 and a title grows upward from 51', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        GlassTabBar(
          destinations: [
            for (final (i, size) in [11.0, 20.0, 11.0, 11.0].indexed)
              GlassTabDestination(
                icon: SizedBox.square(key: ValueKey(i), dimension: 24),
                label: Text('T$i', style: TextStyle(fontSize: size)),
              ),
          ],
          selectedIndex: 3,
          onDestinationSelected: (_) {},
        ),
      ),
    );
    final bar = tester.getTopLeft(find.byType(RawGlassSelector)).dy;
    for (var i = 0; i < 3; i++) {
      final glyph = find.byKey(ValueKey(i)).first;
      expect(tester.getCenter(glyph).dy - bar, closeTo(24, 0.01));
      expect(
        tester.getBottomLeft(find.text('T$i').first).dy - bar,
        closeTo(51, 0.01),
      );
    }
  });

  testWidgets('a taller metrics record places the title by its own '
      'titleBottom as it places the glyph by its glyphCenter', (tester) async {
    final custom = GlassTabBarMetrics.compact.copyWith(
      height: 70,
      glyphCenter: 28,
      titleBottom: 55,
    );
    await tester.pumpWidget(
      _app(
        GlassTabBar(
          destinations: [
            for (var i = 0; i < 3; i++)
              GlassTabDestination(
                icon: SizedBox.square(key: ValueKey(i), dimension: 24),
                label: Text('T$i'),
              ),
          ],
          selectedIndex: 2,
          onDestinationSelected: (_) {},
          style: GlassTabBar.styleFrom(metrics: custom),
        ),
      ),
    );
    final bar = tester.getRect(find.byType(RawGlassSelector));
    expect(bar.height, 70);
    for (var i = 0; i < 2; i++) {
      expect(
        tester.getCenter(find.byKey(ValueKey(i)).first).dy - bar.top,
        closeTo(28, 0.01),
      );
      expect(
        tester.getBottomLeft(find.text('T$i').first).dy - bar.top,
        closeTo(55, 0.01),
      );
    }
  });

  testWidgets('a tap selects; a tap on the selected tab reselects it', (
    tester,
  ) async {
    final selected = <int>[];
    await tester.pumpWidget(_app(_Controlled(onSelected: selected.add)));
    await tester.tapAt(_at(tester, 2));
    await tester.settleMotion();
    expect(selected, [2]);
    await tester.tapAt(_at(tester, 2));
    await tester.settleMotion();
    expect(selected, [2, 2]);
  });

  testWidgets('a drag lifts the lens, swells the bar and lights it, without '
      'building the look', (tester) async {
    final probe = _Probe();
    final selected = <int>[];
    await tester.pumpWidget(
      _app(
        _Controlled(
          onSelected: selected.add,
          style: GlassTabBarStyle(builder: probe.build),
        ),
      ),
    );
    final resting = tester.getRect(find.text('Tab 3')).width;
    final gesture = await tester.startGesture(_at(tester, 0));
    await tester.pump(glassPumpStep);
    final built = probe.builds;
    for (var i = 0; i < 30; i++) {
      await gesture.moveBy(const Offset(6, 0));
      await tester.pump(glassPumpStep);
    }
    expect(probe.lens.lift, greaterThan(0.9));
    expect(probe.details!.body.value.glow, isNotNull);
    final swell = tester.getRect(find.text('Tab 3')).width / resting;
    expect(swell, greaterThan(1.001));
    expect(probe.builds - built, lessThanOrEqualTo(1));
    await gesture.up();
    await tester.settleMotion();
    expect(selected, [2]);
    expect(probe.lens.lift, 0);
  });

  testWidgets('the swelling bar shows its drift times its scale', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const _Controlled()));
    final gesture = await tester.startGesture(_at(tester, 0));
    await tester.pump(glassPumpStep);
    for (var i = 0; i < 30; i++) {
      await gesture.moveBy(const Offset(6, 0));
      await tester.pump(glassPumpStep);
    }
    final bar = find.byWidgetPredicate(
      (w) =>
          w is MotionTransition &&
          w.offset != null &&
          w.scaleX != null &&
          w.scaleY != null,
    );
    final transition = tester.widget<MotionTransition>(bar);
    final width = tester.getSize(bar).width;
    final sx = transition.scaleX!.value;
    final sy = transition.scaleY!.value;
    final drift = width * (sx - sy) / 2;
    expect(sx, isNot(1));
    expect(drift.abs(), greaterThan(0.1));
    expect(transition.offset!.value.dx, closeTo(drift * sx, 1e-6));
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets("each tab's node is a tab and nothing else, covering its 95 x "
      "62 button 4 in from the bar's edge; one copy of each title is found", (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(const _Controlled()));
    expect(find.text('Tab 1'), findsOneWidget);
    expect(
      find.semantics.byLabel('Tab 0').evaluate().single,
      matchesSemantics(
        label: 'Tab 0',
        role: SemanticsRole.tab,
        hasSelectedState: true,
        isSelected: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
        textDirection: TextDirection.ltr,
        rect: const Rect.fromLTRB(0, 0, 95, 62),
      ),
    );
    // The zones take their box sizes in the frame after they appear.
    await tester.pump();
    expect(
      tester
          .getRect(find.bySemanticsLabel('Tab 0'))
          .shift(-tester.getTopLeft(find.byType(GlassTabBar))),
      const Rect.fromLTRB(4, 0, 99, 62),
    );
    expect(
      find.semantics.byLabel('Tab 1').evaluate().single,
      matchesSemantics(
        label: 'Tab 1',
        role: SemanticsRole.tab,
        hasSelectedState: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
        textDirection: TextDirection.ltr,
      ),
    );
    semantics.dispose();
  });

  testWidgets('Enter and Space reselect the focused tab, and an arrow past '
      'the first tab of a right-to-left bar selects nothing', (tester) async {
    final semantics = tester.ensureSemantics();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final selected = <int>[];
    var index = 0;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _keys(
          GlassTabBar(
            destinations: _tabs(3),
            selectedIndex: index,
            focusNode: focus,
            onDestinationSelected: (next) {
              selected.add(next);
              setState(() => index = next);
            },
          ),
          direction: TextDirection.rtl,
        ),
      ),
    );
    expect(_at(tester, 0).dx, greaterThan(_at(tester, 2).dx));
    focus.requestFocus();
    await tester.pump();
    expect(focusedLabel(tester), 'Tab 0');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(selected, [0]);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(selected, [0, 0]);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.settleMotion();
    expect(selected, [0, 0]);
    expect(focusedLabel(tester), 'Tab 0');
    semantics.dispose();
  });

  testWidgets('the selected tabs take the primary color; the theme styles '
      'the lens', (tester) async {
    Color colorOf(String text, {required bool lens}) {
      final elements = find.text(text, skipOffstage: false).evaluate().toList();
      final paragraph = elements[lens ? 1 : 0].renderObject! as RenderParagraph;
      return paragraph.text.style!.color!;
    }

    await tester.pumpWidget(
      _app(
        const _Controlled(),
        theme: GlassThemeData(
          primaryColor: const Color(0xFF123456),
          styles: [
            GlassTabBar.styleFrom(
              thumbColor: const Color(0xFF654321),
            ),
          ],
        ),
      ),
    );
    expect(
      colorOf('Tab 0', lens: true),
      isSameColorAs(const Color(0xFF123456)),
    );
    expect(
      colorOf('Tab 0', lens: false),
      isSameColorAs(const Color(0xFF0D0D0D)),
    );
    final surfaces = tester.widgetList<GlassSurface>(
      find.byType(GlassSurface),
    );
    expect(surfaces.last.glass.tint, isSameColorAs(const Color(0xFF654321)));
  });

  testWidgets('under Increase Contrast the selected tabs take the tint of '
      'that contrast, and the others keep the label color', (tester) async {
    Color colorOf(String text, {required bool lens}) {
      final elements = find.text(text, skipOffstage: false).evaluate().toList();
      final paragraph = elements[lens ? 1 : 0].renderObject! as RenderParagraph;
      return paragraph.text.style!.color!;
    }

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(highContrast: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            child: Center(
              child: SizedBox(width: _phoneRoom, child: _Controlled()),
            ),
          ),
        ),
      ),
    );
    expect(
      colorOf('Tab 0', lens: true),
      isSameColorAs(const Color(0xFF1E6EF4)),
    );
    expect(
      colorOf('Tab 0', lens: false),
      isSameColorAs(const Color(0xFF0D0D0D)),
    );
  });

  testWidgets('a disabled tab draws as an enabled one and takes no tap', (
    tester,
  ) async {
    final selected = <int>[];
    await tester.pumpWidget(
      _app(
        GlassTabBar(
          destinations: [
            ..._tabs(2),
            const GlassTabDestination(
              icon: SizedBox.square(dimension: 24),
              label: Text('Off'),
              enabled: false,
            ),
          ],
          selectedIndex: 0,
          onDestinationSelected: selected.add,
        ),
      ),
    );
    expect(
      find.ancestor(of: find.text('Off'), matching: find.byType(Opacity)),
      findsNothing,
    );
    await tester.tap(find.text('Off'));
    await tester.settleMotion();
    expect(selected, isEmpty);
  });

  testWidgets('a badge sits at the top trailing corner of the glyph, 2 '
      "points below the tab button's top (iOS 27.2 simulator)", (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        GlassTabBar(
          destinations: const [
            GlassTabDestination(
              icon: SizedBox.square(dimension: 30),
              label: Text('Mail'),
              badge: SizedBox(key: Key('badge'), width: 18, height: 18),
            ),
            GlassTabDestination(
              icon: SizedBox.square(dimension: 24),
              label: Text('Other'),
            ),
          ],
          selectedIndex: 1,
          onDestinationSelected: (_) {},
        ),
      ),
    );
    final badge = tester.getTopLeft(find.byKey(const Key('badge')));
    final title = tester.getCenter(find.text('Mail'));
    final bar = tester.getRect(find.byType(GlassTabBar));
    expect(badge.dx, closeTo(title.dx - 15 + 25, 0.5));
    expect(badge.dy, closeTo(bar.top + 4 + 2, 0.01));
  });

  testWidgets('the text size and Bold Text leave the titles as they are '
      '(iOS 27.2 simulator)', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          textScaler: TextScaler.linear(3),
          boldText: true,
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            child: Center(
              child: SizedBox(
                width: _phoneRoom,
                child: GlassTabBar(
                  destinations: _tabs(4),
                  selectedIndex: 0,
                  onDestinationSelected: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final title = tester.renderObject<RenderParagraph>(
      find
          .descendant(
            of: find.text('Tab 1').first,
            matching: find.byType(RichText),
          )
          .first,
    );
    expect(title.textScaler, TextScaler.noScaling);
    expect(title.text.style?.fontSize, 10);
    expect(title.text.style?.fontWeight, FontWeight.w500);
    expect(tester.getSize(find.byType(RawGlassSelector)).height, 62);
  });

  group('wide', () {
    // An iPhone 18 Pro in landscape: 874 wide, short, 62 of safe area and 38
    // of the wide bar's inset at each side.
    Widget wide(Widget bar, {TextDirection direction = TextDirection.ltr}) =>
        MediaQuery(
          data: const MediaQueryData(size: Size(874, 402)),
          child: GlassEnvironmentOverride(
            horizontalSizeClass: GlassSizeClass.compact,
            verticalSizeClass: GlassSizeClass.compact,
            child: Directionality(
              textDirection: direction,
              child: GlassTestScope(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 874 - 2 * 62 - 2 * 38,
                    ),
                    child: bar,
                  ),
                ),
              ),
            ),
          ),
        );

    List<GlassTabDestination> tabs({Widget? badge}) => [
      for (var i = 0; i < 4; i++)
        GlassTabDestination(
          icon: SizedBox.square(key: Key('glyph $i'), dimension: 20),
          label: Text('Tab $i'),
          badge: i == 1 ? badge : null,
        ),
    ];

    testWidgets("the titles keep 12 points under an app's caption style", (
      tester,
    ) async {
      await tester.pumpWidget(
        wide(
          GlassTheme(
            data: const GlassThemeData(
              textTheme: GlassTextTheme(caption1: TextStyle(fontSize: 20)),
            ),
            child: GlassTabBar(
              destinations: tabs(),
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );
      for (final tab in ['Tab 0', 'Tab 2']) {
        final text = tester.widget<RichText>(
          find
              .descendant(
                of: find.text(tab).first,
                matching: find.byType(RichText),
              )
              .first,
        );
        expect(text.text.style?.fontSize, 12, reason: tab);
      }
    });

    testWidgets('the bar is 44 tall and as wide as its tabs, the lens 36, '
        'each title 12 points beside its glyph at the middle of its '
        'button', (tester) async {
      final probe = _Probe();
      await tester.pumpWidget(
        wide(
          GlassTabBar(
            destinations: tabs(),
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            style: GlassTabBarStyle(builder: probe.build),
          ),
        ),
      );
      final bar = tester.getRect(find.byType(RawGlassSelector));
      expect(bar.height, 44);
      expect(probe.lens.rect!.height, 36);
      final title = tester.getRect(find.text('Tab 2').first);
      final glyph = tester.getRect(find.byKey(const Key('glyph 2')).first);
      expect(glyph.center.dy, closeTo(bar.center.dy, 0.01));
      expect(title.center.dy, closeTo(bar.center.dy, 0.01));
      expect(title.left - glyph.right, closeTo(8, 0.01));
      final text = tester.widget<RichText>(
        find
            .descendant(
              of: find.text('Tab 2').first,
              matching: find.byType(RichText),
            )
            .first,
      );
      expect(text.text.style?.fontSize, 12);
      expect(text.text.style?.fontWeight, FontWeight.w400);
      final natural = glyph.width + 8 + title.width;
      expect(
        bar.width,
        closeTo(4 * (natural + 12) + 3 * 4 + 8, 0.5),
        reason: 'buttons 12 wider than their content, 4 apart, 4 inside',
      );
    });

    testWidgets('a badge stands on the title, its leading edge 6 before the '
        "title's trailing edge, its top on the button's", (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          wide(
            GlassTabBar(
              destinations: tabs(
                badge: const SizedBox(key: Key('badge'), width: 18, height: 18),
              ),
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
            direction: direction,
          ),
        );
        final bar = tester.getRect(find.byType(RawGlassSelector));
        final badge = tester.getRect(find.byKey(const Key('badge')).first);
        final title = tester.getRect(find.text('Tab 1').first);
        expect(badge.top, closeTo(bar.top + 4, 0.01));
        if (direction == TextDirection.ltr) {
          expect(badge.left, closeTo(title.right - 6, 0.01));
        } else {
          expect(badge.right, closeTo(title.left + 6, 0.01));
        }
      }
    });

    testWidgets("the selected tab's badge travels from the title's end to "
        "the minimized circle, 7 inside the glyph's trailing edge and 2 "
        "below the circle's top", (tester) async {
      for (final direction in TextDirection.values) {
        final ltr = direction == TextDirection.ltr;
        await tester.pumpWidget(
          _minimizing(
            tester,
            landscape: true,
            direction: direction,
            badge: const RepaintBoundary(
              key: Key('badge'),
              child: SizedBox.square(dimension: 18),
            ),
          ),
        );
        await tester.pump();
        Offset fromGlyph(Key key) =>
            _copyLayer(tester, key).offset -
            _copyLayer(tester, const Key('glyph 0')).offset;
        final title = fromGlyph(const Key('title 0'));
        final titleWidth = tester
            .getSize(find.byKey(const Key('title 0')).first)
            .width;
        expect(
          fromGlyph(const Key('badge')).dx,
          closeTo(ltr ? title.dx + titleWidth - 6 : title.dx + 6 - 18, 0.01),
          reason: '$direction',
        );
        expect(
          fromGlyph(const Key('badge')).dy,
          closeTo(4 - (22 - 10), 0.01),
          reason: '$direction',
        );
        await _scrollDown(tester, from: const Offset(437, 200));
        expect(
          fromGlyph(const Key('badge')).dx,
          closeTo(ltr ? 20 - 7 : 7 - 18, 0.01),
          reason: '$direction',
        );
        expect(
          fromGlyph(const Key('badge')).dy,
          closeTo((22 - 22 + 2) - (22 - 10), 0.01),
          reason: '$direction',
        );
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('minimizing', () {
    testWidgets('a fading title keeps one opacity layer from paint to paint', (
      tester,
    ) async {
      await tester.pumpWidget(_minimizing(tester));
      await tester.pump();
      final seen = <OffsetLayer, List<(OpacityLayer, int?)>>{};
      void look() {
        final title = _copyLayer(tester, const Key('title 0'));
        if (title.parent case final OpacityLayer fade) {
          (seen[title] ??= []).add((fade, fade.alpha));
        }
      }

      await _scrollDown(
        tester,
        from: const Offset(201, 400),
        step: const Duration(milliseconds: 2),
        each: 8,
        after: look,
      );
      final paints = seen.values.single;
      expect(
        paints.map((paint) => paint.$2).toSet().length,
        greaterThan(1),
        reason: 'the title faded over more than one paint',
      );
      expect(paints.map((paint) => paint.$1).toSet(), hasLength(1));
    });

    testWidgets("the bottom accessory's content stands inside its glass by "
        "the metrics' accessoryPadding", (tester) async {
      Future<Rect> content(GlassThemeData theme) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _minimizing(
            tester,
            theme: theme,
            accessory: const SizedBox.expand(key: Key('accessory')),
          ),
        );
        await tester.pump();
        return tester.getRect(find.byKey(const Key('accessory')));
      }

      final standard = await content(const GlassThemeData());
      final padded = await content(
        GlassThemeData(
          styles: [
            GlassTabBarStyle(
              metrics: GlassTabBarMetrics.compact.copyWith(
                accessoryPadding: const EdgeInsetsDirectional.fromSTEB(
                  24,
                  4,
                  12,
                  6,
                ),
              ),
            ),
          ],
        ),
      );
      expect(
        padded,
        Rect.fromLTRB(
          standard.left - 16 + 24,
          standard.top - 8 + 4,
          standard.right + 16 - 12,
          standard.bottom + 8 - 6,
        ),
      );
    });
  });

  testWidgets("a bar keeps its selector's state as its accessory, its "
      'minimize behavior and its trailing come and go', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    Widget? accessory;
    var behavior = GlassTabBarMinimizeBehavior.automatic;
    GlassTabBarTrailing? trailing;
    late StateSetter rebuild;
    await tester.pumpWidget(
      _keys(
        StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return GlassTabBar(
              destinations: _tabs(3),
              selectedIndex: 2,
              onDestinationSelected: (_) {},
              focusNode: focus,
              bottomAccessory: accessory,
              minimizeBehavior: behavior,
              trailing: trailing,
            );
          },
        ),
      ),
    );
    await tester.settleMotion();
    focus.requestFocus();
    await tester.pump();
    State<StatefulWidget> selector() => tester.state(
      find.byWidgetPredicate((widget) => widget is RawGlassSelector),
    );
    final first = selector();
    expect(focus.hasFocus, isTrue);
    GlassSelectorCollapse? collapse() => tester
        .widget<RawGlassSelector>(
          find.byWidgetPredicate((widget) => widget is RawGlassSelector),
        )
        .collapse;
    expect(collapse(), isNull);
    GlassSelectorCollapse? minimizing;
    for (final (name, change, host) in [
      ('accessory', () => accessory = const Text('Playing'), 'minimizing'),
      ('no accessory', () => accessory = null, 'alone'),
      (
        'minimizes',
        () => behavior = GlassTabBarMinimizeBehavior.onScrollDown,
        'minimizing',
      ),
      (
        'search',
        () => trailing = GlassTabBarSearch(controller: search),
        'search',
      ),
      (
        'action',
        () => trailing = GlassTabBarAction(
          icon: const SizedBox.square(dimension: 24),
          semanticLabel: 'Compose',
          onPressed: () {},
        ),
        'minimizing',
      ),
      (
        'custom',
        () => trailing = GlassTabBarCustomTrailing(
          (context, details) => const SizedBox.square(dimension: 40),
        ),
        'minimizing',
      ),
      ('no trailing', () => trailing = null, 'minimizing'),
      (
        'alone',
        () => behavior = GlassTabBarMinimizeBehavior.automatic,
        'alone',
      ),
    ]) {
      rebuild(change);
      await tester.pump();
      expect(selector(), same(first), reason: name);
      expect(focus.hasFocus, isTrue, reason: name);
      switch (host) {
        case 'alone':
          expect(collapse(), isNull, reason: name);
          minimizing = null;
        case 'minimizing':
          expect(collapse(), isNotNull, reason: name);
          minimizing ??= collapse();
          expect(collapse(), same(minimizing), reason: name);
        default:
          expect(collapse(), isNotNull, reason: name);
          expect(collapse(), isNot(same(minimizing)), reason: name);
      }
      await tester.settleMotion();
      expect(selector(), same(first), reason: name);
      expect(focus.hasFocus, isTrue, reason: name);
    }
  });

  testWidgets('a bar with an action minimizes and carries an accessory, as '
      'a bar with any trailing does', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _keys(
        GlassTabBar(
          destinations: _tabs(3),
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown,
          bottomAccessory: const Text('Playing'),
          trailing: GlassTabBarAction(
            icon: const SizedBox.square(dimension: 24),
            semanticLabel: 'Compose',
            onPressed: () {},
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.text('Playing'), findsOneWidget);
    expect(find.bySemanticsLabel('Compose'), findsOneWidget);
    expect(
      GlassTabBar.accessoryPlacementOf(tester.element(find.text('Playing'))),
      GlassTabAccessoryPlacement.expanded,
    );
  });

  testWidgets("the action's circle takes the action's focus node and writes "
      'its states controller', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final focus = FocusNode(debugLabel: 'Compose');
    addTearDown(focus.dispose);
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    await tester.pumpWidget(
      _keys(
        GlassTabBar(
          destinations: _tabs(3),
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          trailing: GlassTabBarAction(
            icon: const SizedBox.square(dimension: 24),
            semanticLabel: 'Compose',
            onPressed: () {},
            statesController: states,
            focusNode: focus,
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(states.value, isEmpty);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(201, 100));
    await mouse.moveTo(tester.getCenter(find.bySemanticsLabel('Compose')));
    await tester.pump();
    expect(states.value, {WidgetState.hovered});
    await mouse.moveTo(const Offset(201, 100));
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
}
