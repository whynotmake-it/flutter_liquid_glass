@Tags(['golden'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_grid.dart';

enum _Variant() {
  large,
  inline,
}

enum _State() {
  rest,
  scrolled,
  pressed,
}

const _cellSize = Size(402, 264);

const _scrolledOffset = 160.0;

const _bands = [
  Color(0x80FF3B30),
  Color(0x80FFCC00),
  Color(0x8034C759),
  Color(0x80007AFF),
];

void _none() {}

String _pressedLabel(_Variant variant) => switch (variant) {
  _Variant.large => 'Select',
  _Variant.inline => 'Done',
};

GoldenCell _cell(
  _Variant variant,
  _State state, {
  Brightness brightness = Brightness.light,
  GlassRenderer renderer = const LiquidGlassRenderer(),
  GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  TextDirection textDirection = TextDirection.ltr,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  final scroll = ScrollController();
  final states = WidgetStatesController();
  addTearDown(scroll.dispose);
  addTearDown(states.dispose);
  return GoldenCell(
    brightness: brightness,
    renderer: renderer,
    traits: traits,
    textDirection: textDirection,
    textScaler: textScaler,
    child: _Stack(_Page(variant, scroll: scroll, states: states)),
    act: switch (state) {
      _State.rest => null,
      _State.scrolled => (tester) async {
        scroll.jumpTo(_scrolledOffset);
        await tester.pump();
        return null;
      },
      _State.pressed => (tester) async {
        scroll.jumpTo(_scrolledOffset);
        await tester.pump();
        await tester.settleMotion();
        return holdDown(tester, find.text(_pressedLabel(variant)));
      },
    },
    verify: () {
      final under = state != _State.rest;
      expect(scroll.offset, under ? _scrolledOffset : 0);
      expect(_topEdgePresence(), under ? 1 : 0);
      expect(
        states.value,
        state == _State.pressed ? {WidgetState.pressed} : isEmpty,
      );
    },
  );
}

double _topEdgePresence() => find
    .byType(ScrollEdgeBand)
    .evaluate()
    .map((element) => (element.widget as ScrollEdgeBand).details)
    .firstWhere((details) => details.edge == AxisDirection.up)
    .presence
    .value;

void main() {
  setUpAll(loadGoldenFont);

  testWidgets(
    'a large title bar and an inline title bar, each with a back button and '
    'trailing items, at rest, scrolled under and pressed, in light and dark',
    (tester) async {
      const rows = [
        (_Variant.large, Brightness.light),
        (_Variant.large, Brightness.dark),
        (_Variant.inline, Brightness.light),
        (_Variant.inline, Brightness.dark),
      ];
      await expectGoldenGrid(
        tester,
        'goldens/glass_navigation_bar_states.png',
        cellSize: _cellSize,
        columns: [for (final state in _State.values) state.name],
        rows: {
          for (final (variant, brightness) in rows)
            '${variant.name} ${brightness.name}': [
              for (final state in _State.values)
                _cell(variant, state, brightness: brightness),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the bars under Increase Contrast, Reduce Transparency, right to left '
    'and AX3 text',
    (tester) async {
      const rows = [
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
      const columns = [
        ('large rest', _Variant.large, _State.rest),
        ('inline scrolled', _Variant.inline, _State.scrolled),
      ];
      await expectGoldenGrid(
        tester,
        'goldens/glass_navigation_bar_traits.png',
        cellSize: _cellSize,
        columns: [for (final (label, _, _) in columns) label],
        rows: {
          for (final (label, brightness, traits, direction, scaler) in rows)
            label: [
              for (final (_, variant, state) in columns)
                _cell(
                  variant,
                  state,
                  brightness: brightness,
                  traits: traits,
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
    'the bars at rest, scrolled under and pressed on fake and flat glass',
    (tester) async {
      const rows = [
        ('fake', FakeGlassRenderer(), Brightness.light),
        ('fake', FakeGlassRenderer(), Brightness.dark),
        ('flat', FlatGlassRenderer(), Brightness.light),
        ('flat', FlatGlassRenderer(), Brightness.dark),
      ];
      const columns = [
        ('large rest', _Variant.large, _State.rest),
        ('inline scrolled', _Variant.inline, _State.scrolled),
        ('inline pressed', _Variant.inline, _State.pressed),
      ];
      await expectGoldenGrid(
        tester,
        'goldens/glass_navigation_bar_renderers.png',
        cellSize: _cellSize,
        columns: [for (final (label, _, _) in columns) label],
        rows: {
          for (final (name, renderer, brightness) in rows)
            '$name ${brightness.name}': [
              for (final (_, variant, state) in columns)
                _cell(
                  variant,
                  state,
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

/// [page] pushed over a page titled "Library", so its bar shows a back
/// button to it, under an iPhone's status bar.
class const _Stack(final Widget page) extends StatelessWidget {
  static final _statusBar = EdgeInsets.only(
    top: GlassTestWindows.iPhone.padding.top,
  );

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(padding: _statusBar, viewPadding: _statusBar),
    child: SizedBox.fromSize(
      size: _cellSize,
      child: Navigator(
        onGenerateInitialRoutes: (navigator, name) => [
          GlassPageRoute<void>(
            builder: (_) => const GlassPageScaffold(
              navigationBar: GlassNavigationBar(title: Text('Library')),
              child: SizedBox.expand(),
            ),
          ),
          GlassPageRoute<void>(builder: (_) => page),
        ],
      ),
    ),
  );
}

class const _Page(
  final _Variant variant, {
  required final ScrollController scroll,
  required final WidgetStatesController states,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: switch (variant) {
      _Variant.large => GlassNavigationBar(
        largeTitle: const Text('Inbox'),
        trailing: [
          const GlassBarItem(
            icon: GlassSearchIcon(),
            semanticLabel: 'Search',
            onPressed: _none,
          ),
          GlassBarItem(
            label: const Text('Select'),
            onPressed: _none,
            statesController: states,
          ),
        ],
      ),
      _Variant.inline => GlassNavigationBar(
        title: const Text('Settings'),
        previousPageTitle: 'Library',
        trailing: [
          GlassBarItem.prominent(
            label: const Text('Done'),
            onPressed: _none,
            statesController: states,
          ),
        ],
      ),
    },
    child: GlassContentScroll(
      child: ListView(
        controller: scroll,
        children: [for (var i = 0; i < 30; i++) _Band(i)],
      ),
    ),
  );
}

/// A row of content in one of the backdrop's stripe colors, so the glass
/// over it shows what it blurs and bends.
class const _Band(final int index) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _bands[index % _bands.length],
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 20,
          vertical: 11,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: GlassDefaultTextStyle(
            role: GlassTextRole.body,
            style: TextStyle(color: GlassTheme.colorsOf(context).label),
            child: Text('Row $index'),
          ),
        ),
      ),
    ),
  );
}
