@Tags(['golden'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/tab_bar.dart';
import 'golden_grid.dart';

const _names = ['Home', 'Library', 'Radio', 'Browse', 'Profile'];
const _shapes = [
  _Shape.circle,
  _Shape.square,
  _Shape.triangle,
  _Shape.diamond,
  _Shape.ring,
];
const _playing = 'Now Playing';

/// The phone a bar cell stands for: an iPhone 16 Pro's width, the bar 21
/// points from its sides and bottom.
const _barCell = Size(402, 110);

/// A bar cell with room above the bar for an accessory, and for a drag that
/// starts clear of the bar group's reach.
const _tallBarCell = Size(402, 200);

const _sidebarCell = Size(300, 340);

enum _Input() {
  none,
  press,
  focus,
  scroll,
}

/// One bar of a grid: [count] tabs with [selected] selected, what it adds,
/// and the input that brings it to its state.
final class const _Bar(
  final String name, {
  final int count = 5,
  final int selected = 2,
  final int? badge,
  final bool search = false,
  final bool prominent = false,
  final bool accessory = false,
  final _Input input = _Input.none,
});

const _threeFirst = _Bar('3 tabs, first', count: 3, selected: 0);
const _threeMiddle = _Bar('3 tabs, middle', count: 3, selected: 1);
const _fiveFirst = _Bar('5 tabs, first', selected: 0);
const _fiveMiddle = _Bar('5 tabs, middle');
const _badge = _Bar('badge', badge: 3);
const _pressed = _Bar('pressed', input: _Input.press);
const _focused = _Bar('focused', input: _Input.focus);
const _search = _Bar('search tab', count: 3, selected: 0, search: true);
const _prominent = _Bar(
  'prominent tab',
  count: 4,
  selected: 0,
  prominent: true,
);
const _accessory = _Bar('accessory', accessory: true);
const _minimized = _Bar('minimized', accessory: true, input: _Input.scroll);

List<GlassTabDestination> _tabs(_Bar bar) => [
  for (var i = 0; i < bar.count; i++)
    GlassTabDestination(
      icon: _Glyph(_shapes[i]),
      label: Text(_names[i]),
      badge: i == bar.badge ? const GlassBadge.count(3) : null,
      prominent: bar.prominent && i == bar.count - 1,
    ),
];

Widget _scrollPage() => GlassContentScroll(
  child: ListView(
    children: [for (var i = 0; i < 60; i++) const SizedBox(height: 50)],
  ),
);

GoldenCell _barGoldenCell(
  WidgetTester tester,
  _Bar bar, {
  required Size size,
  Brightness brightness = Brightness.light,
  GlassRenderer renderer = const LiquidGlassRenderer(),
  GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  TextDirection textDirection = TextDirection.ltr,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  final states = WidgetStatesController();
  addTearDown(states.dispose);
  final search = GlassSearchController();
  addTearDown(search.dispose);
  return GoldenCell(
    brightness: brightness,
    renderer: renderer,
    traits: traits,
    textDirection: textDirection,
    textScaler: textScaler,
    child: SizedBox.fromSize(
      size: size,
      child: GlassFloatingTabBar(
        tabBar: GlassTabBar(
          destinations: _tabs(bar),
          selectedIndex: bar.selected,
          onDestinationSelected: (_) {},
          statesController: states,
          autofocus: bar.input == _Input.focus,
          minimizeBehavior: bar.accessory
              ? GlassTabBarMinimizeBehavior.onScrollDown
              : GlassTabBarMinimizeBehavior.automatic,
          bottomAccessory: bar.accessory
              ? const Center(child: Text(_playing))
              : null,
          trailing: bar.search ? GlassTabBarSearch(controller: search) : null,
        ),
        child: bar.accessory ? _scrollPage() : const SizedBox.expand(),
      ),
    ),
    act: switch (bar.input) {
      _Input.press => (tester) => _holdLens(tester, _names[bar.selected]),
      _Input.focus => showKeyboardFocus,
      _Input.scroll => _scrollAway,
      _Input.none => null,
    },
    verify: () {
      _verifyBar(tester, bar, states);
      final context = tester.element(find.byType(GlassTabBar));
      final read = GlassTraits.of(context);
      expect(read.brightness, brightness);
      expect(read.highContrast, traits.highContrast ?? false);
      expect(read.reduceTransparency, traits.reduceTransparency ?? false);
      expect(Directionality.of(context), textDirection);
      expect(
        MediaQuery.textScalerOf(tester.element(find.byType(GlassTestScope))),
        textScaler,
      );
      expect(GlassRendererScope.of(context), renderer);
    },
  );
}

/// A finger held on the selected tab long enough for its lens to lift.
Future<AsyncCallback?> _holdLens(WidgetTester tester, String title) async {
  final finger = await tester.startGesture(
    tester.getCenter(find.text(title).first),
  );
  await tester.pumpMotionFrames(30);
  return finger.up;
}

/// A user's scroll of the page up by 120 points from the cell's top, clear
/// of the bar group, held still before the lift so it flings nothing.
Future<AsyncCallback?> _scrollAway(WidgetTester tester) async {
  final finger = await tester.startGesture(const Offset(201, 8));
  for (var i = 0; i < 20; i++) {
    await finger.moveBy(const Offset(0, -6));
    await tester.pump(glassPumpStep);
  }
  await tester.pump(const Duration(milliseconds: 200));
  await finger.up();
  return null;
}

bool _minimizedNow(WidgetTester tester) => tester
    .widgetList<MotionScope>(find.byType(MotionScope))
    .map((scope) => scope.motion)
    .whereType<TabBarMinimizeMotion>()
    .single
    .minimized;

void _verifyBar(WidgetTester tester, _Bar bar, WidgetStatesController states) {
  final lens = tester
      .widget<GlassSelectorLens>(find.byType(GlassSelectorLens).first)
      .details;
  switch (bar.input) {
    case _Input.none:
      expect(states.value, isEmpty);
      expect(lens.selectedIndex, bar.selected);
      expect(lens.lens.value.lift, 0);
      expect(tabBarBody(tester).height, 62);
    case _Input.press:
      expect(states.value, {WidgetState.pressed});
      expect(lens.selectedIndex, bar.selected);
      expect(lens.lens.value.lift, greaterThan(0.9));
    case _Input.focus:
      expect(states.value, {WidgetState.focused});
      expect(lens.selectedIndex, bar.selected);
      expect(lens.lens.value.lift, 0);
      expect(tabBarBody(tester).height, 62);
    case _Input.scroll:
      expect(_minimizedNow(tester), isTrue);
      expect(tabBarBody(tester).width, closeTo(48, 0.5));
  }
  expect(
    find.byType(GlassBadge),
    bar.badge == null ? findsNothing : findsWidgets,
  );
  if (bar.search) {
    expect(find.bySemanticsLabel('Search'), findsOneWidget);
    expect(find.byType(GlassSearchField), findsNothing);
  }
  expect(
    find.descendant(
      of: find.byType(GlassTabBar),
      matching: find.byType(RawGlassButton),
    ),
    bar.prominent || bar.search ? findsOneWidget : findsNothing,
  );
  if (bar.accessory) {
    expect(
      GlassTabBar.accessoryPlacementOf(tester.element(find.text(_playing))),
      bar.input == _Input.scroll
          ? GlassTabAccessoryPlacement.inline
          : GlassTabAccessoryPlacement.expanded,
    );
    expect(_minimizedNow(tester), bar.input == _Input.scroll);
  }
}

/// One sidebar of the sidebar grid: the full sidebar or its [rail], its
/// selection [quiet], a finger held on an unselected row while [pressed].
final class const _Side(
  final String name, {
  final bool rail = false,
  final bool quiet = false,
  final bool pressed = false,
});

const _sides = [
  _Side('sidebar'),
  _Side('row pressed', pressed: true),
  _Side('quiet selection', quiet: true),
  _Side('rail', rail: true),
];

GoldenCell _sidebarGoldenCell(
  WidgetTester tester,
  _Side side, {
  required Brightness brightness,
}) => GoldenCell(
  brightness: brightness,
  child: SizedBox(
    width: side.rail ? GlassTabLayout.defaultRailWidth : 280,
    height: 320,
    child: GlassTabSidebar(
      destinations: [
        for (var i = 0; i < _names.length; i++)
          GlassTabDestination(
            icon: _Glyph(_shapes[i]),
            label: Text(_names[i]),
            badge: i == 2 ? const GlassBadge.count(3) : null,
            atSidebarEnd: i == _names.length - 1,
          ),
      ],
      selectedIndex: 0,
      onDestinationSelected: (_) {},
      quietSelection: side.quiet,
      onToggle: () {},
    ),
  ),
  act: side.pressed
      ? (tester) => holdDown(tester, find.text(_names[1]).first)
      : null,
  verify: () {
    final rows = [
      for (final row in tester.widgetList<GlassTabSidebarRow>(
        find.byType(GlassTabSidebarRow),
      ))
        row.details,
    ];
    final home = rows.singleWhere((row) => row.index == 0);
    expect(home.selected, isTrue);
    expect(home.quietSelection, side.quiet);
    expect(home.open, side.rail ? 0 : 1);
    final library = rows.singleWhere((row) => row.index == 1);
    expect(library.selected, isFalse);
    expect(
      library.states.value,
      side.pressed ? contains(WidgetState.pressed) : isEmpty,
    );
    expect(
      GlassTraits.of(tester.element(find.byType(GlassTabSidebar))).brightness,
      brightness,
    );
  },
);

/// A grid of [bars] in light and dark on liquid glass, in cells of [cell].
Future<void> _liquidGrid(
  WidgetTester tester,
  String path,
  List<_Bar> bars,
  Size cell,
) {
  const brightnesses = [Brightness.light, Brightness.dark];
  return expectGoldenGrid(
    tester,
    path,
    cellSize: cell,
    columns: [for (final brightness in brightnesses) brightness.name],
    rows: {
      for (final bar in bars)
        bar.name: [
          for (final brightness in brightnesses)
            _barGoldenCell(tester, bar, size: cell, brightness: brightness),
        ],
    },
  );
}

void main() {
  setUpAll(loadGoldenFont);

  testWidgets(
    'bars of three and five tabs, the first or the middle one selected, in '
    'light and dark, on liquid glass',
    (tester) => _liquidGrid(
      tester,
      'goldens/glass_tab_bar_states.png',
      [_threeFirst, _threeMiddle, _fiveFirst, _fiveMiddle],
      _barCell,
    ),
    skip: skipGlassGoldens,
  );

  testWidgets(
    'a badge, a finger held on the selected tab and the keyboard focus in '
    'light and dark, on liquid glass',
    (tester) => _liquidGrid(
      tester,
      'goldens/glass_tab_bar_marks.png',
      [_badge, _pressed, _focused],
      _barCell,
    ),
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the search tab, a prominent tab, the accessory and the bar scrolled '
    'into its circle in light and dark, on liquid glass',
    (tester) => _liquidGrid(
      tester,
      'goldens/glass_tab_bar_forms.png',
      [_search, _prominent, _accessory, _minimized],
      _tallBarCell,
    ),
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the tab sidebar, a pressed row, the quiet selection and the rail in '
    'light and dark, on liquid glass',
    (tester) async {
      const brightnesses = [Brightness.light, Brightness.dark];
      await expectGoldenGrid(
        tester,
        'goldens/glass_tab_bar_sidebar.png',
        cellSize: _sidebarCell,
        columns: [for (final brightness in brightnesses) brightness.name],
        rows: {
          for (final side in _sides)
            side.name: [
              for (final brightness in brightnesses)
                _sidebarGoldenCell(tester, side, brightness: brightness),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'a bar with a badge and a bar with the search tab under Increase '
    'Contrast, Reduce Transparency, right to left and AX3 text',
    (tester) async {
      const traits = [
        (
          'contrast light',
          Brightness.light,
          GlassTraitsOverrideData(highContrast: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'contrast dark',
          Brightness.dark,
          GlassTraitsOverrideData(highContrast: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'no transparency light',
          Brightness.light,
          GlassTraitsOverrideData(reduceTransparency: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'no transparency dark',
          Brightness.dark,
          GlassTraitsOverrideData(reduceTransparency: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'right to left',
          Brightness.light,
          GlassTraitsOverrideData(),
          TextDirection.rtl,
          TextScaler.noScaling,
        ),
        (
          'AX3',
          Brightness.light,
          GlassTraitsOverrideData(),
          TextDirection.ltr,
          goldenAX3,
        ),
      ];
      const bars = [_badge, _search];
      await expectGoldenGrid(
        tester,
        'goldens/glass_tab_bar_traits.png',
        cellSize: _barCell,
        columns: [for (final bar in bars) bar.name],
        rows: {
          for (final (label, brightness, overrides, direction, scaler)
              in traits)
            label: [
              for (final bar in bars)
                _barGoldenCell(
                  tester,
                  bar,
                  size: _barCell,
                  brightness: brightness,
                  traits: overrides,
                  textDirection: direction,
                  textScaler: scaler,
                ),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'a bar at rest and pressed and the search tab on fake and flat glass',
    (tester) async {
      const renderers = [
        ('fake light', FakeGlassRenderer(), Brightness.light),
        ('fake dark', FakeGlassRenderer(), Brightness.dark),
        ('flat light', FlatGlassRenderer(), Brightness.light),
        ('flat dark', FlatGlassRenderer(), Brightness.dark),
      ];
      const bars = [_fiveMiddle, _pressed, _search];
      await expectGoldenGrid(
        tester,
        'goldens/glass_tab_bar_renderers.png',
        cellSize: _barCell,
        columns: [for (final bar in bars) bar.name],
        rows: {
          for (final (label, renderer, brightness) in renderers)
            label: [
              for (final bar in bars)
                _barGoldenCell(
                  tester,
                  bar,
                  size: _barCell,
                  brightness: brightness,
                  renderer: renderer,
                ),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );
}

enum _Shape() {
  circle,
  square,
  triangle,
  diamond,
  ring,
}

/// A tab's glyph drawn in the color and at the size the bar's icon theme
/// gives it, as flutter_tester has no symbol font.
class const _Glyph(final _Shape shape) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final icon = IconTheme.of(context);
    return SizedBox.square(
      dimension: icon.size ?? 24,
      child: CustomPaint(
        painter: _GlyphPainter(shape, icon.color ?? const Color(0xFF000000)),
      ),
    );
  }
}

class const _GlyphPainter(final _Shape shape, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final box = (Offset.zero & size).deflate(size.width / 8);
    switch (shape) {
      case _Shape.circle:
        canvas.drawOval(box, paint);
      case _Shape.square:
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, Radius.circular(box.width / 5)),
          paint,
        );
      case _Shape.triangle:
        canvas.drawPath(
          Path()
            ..moveTo(box.center.dx, box.top)
            ..lineTo(box.right, box.bottom)
            ..lineTo(box.left, box.bottom)
            ..close(),
          paint,
        );
      case _Shape.diamond:
        canvas.drawPath(
          Path()
            ..moveTo(box.center.dx, box.top)
            ..lineTo(box.right, box.center.dy)
            ..lineTo(box.center.dx, box.bottom)
            ..lineTo(box.left, box.center.dy)
            ..close(),
          paint,
        );
      case _Shape.ring:
        canvas.drawOval(
          box.deflate(1.5),
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      shape != oldDelegate.shape || color != oldDelegate.color;
}
