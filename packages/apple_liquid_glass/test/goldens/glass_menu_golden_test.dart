@Tags(['golden'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_grid.dart';

enum _State() {
  open,
  submenu,
  held,
  popUpClosed,
  popUpOpen,
}

const _labels = {
  _State.open: 'menu open',
  _State.submenu: 'submenu open',
  _State.held: 'item held',
  _State.popUpClosed: 'pop-up closed',
  _State.popUpOpen: 'pop-up open',
};

const _menuCellSize = Size(280, 300);
const _submenuCellSize = Size(280, 380);
const _traitsCellSize = Size(320, 580);
const _popUpCellSize = Size(280, 200);
const _brightnesses = [Brightness.light, Brightness.dark];

List<GlassMenuEntry> _entries(ValueChanged<bool> onShareHighlight) => [
  GlassMenuItem(title: 'Share', onHighlightChanged: onShareHighlight),
  const GlassMenuItem(title: 'Paste', enabled: false),
  const GlassMenuItem(title: 'Show Hidden', state: GlassMenuItemState.on),
  const GlassSubmenu(
    title: 'Sort By',
    children: [
      GlassMenuItem(title: 'Name'),
      GlassMenuItem(title: 'Date', state: GlassMenuItemState.on),
      GlassMenuItem(title: 'Size'),
    ],
  ),
  const GlassMenuSection(
    children: [GlassMenuItem(title: 'Delete', destructive: true)],
  ),
];

const _options = <GlassMenuEntry>[
  GlassPopUpItem<String>(value: 'name', title: 'Name'),
  GlassPopUpItem<String>(value: 'date', title: 'Date'),
  GlassPopUpItem<String>(value: 'size', title: 'Size'),
];

Future<AsyncCallback?> _open(WidgetTester tester, String control) async {
  await tester.tap(find.text(control));
  await tester.settleMotion();
  return null;
}

GoldenCell _cell(
  _State state, {
  required Brightness brightness,
  GlassRenderer renderer = const LiquidGlassRenderer(),
  GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  TextDirection textDirection = TextDirection.ltr,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  final controller = GlassMenuController();
  final highlights = <bool>[];
  final popUp = state == _State.popUpClosed || state == _State.popUpOpen;
  return GoldenCell(
    brightness: brightness,
    renderer: renderer,
    traits: traits,
    textDirection: textDirection,
    textScaler: textScaler,
    child: _Stage(
      popUp
          ? GlassPopUpButton<String>(
              value: 'date',
              controller: controller,
              menuChildren: _options,
              onChanged: (_) {},
            )
          : GlassMenuAnchor(
              controller: controller,
              menuChildren: _entries(highlights.add),
              builder: (context, controller, child) => GlassButton(
                onPressed: controller.open,
                child: const Text('Edit'),
              ),
            ),
    ),
    act: switch (state) {
      _State.popUpClosed => null,
      _State.open => (tester) => _open(tester, 'Edit'),
      _State.popUpOpen => (tester) => _open(tester, 'Date'),
      _State.submenu => (tester) async {
        await _open(tester, 'Edit');
        await tester.tap(find.text('Sort By'));
        return null;
      },
      _State.held => (tester) async {
        await _open(tester, 'Edit');
        return holdDown(tester, find.text('Share'));
      },
    },
    verify: () {
      expect(controller.isOpen, state != _State.popUpClosed);
      switch (state) {
        case _State.open:
          expect(find.text('Delete'), findsOneWidget);
          expect(find.text('Name'), findsNothing);
          expect(highlights, isEmpty);
        case _State.submenu:
          expect(find.text('Date'), findsOneWidget);
        case _State.held:
          expect(find.text('Name'), findsNothing);
          expect(highlights, isNotEmpty);
          expect(highlights.last, isTrue);
        case _State.popUpClosed:
          expect(find.text('Size'), findsNothing);
          expect(find.text('Date'), findsOneWidget);
        case _State.popUpOpen:
          expect(find.text('Size'), findsOneWidget);
      }
    },
  );
}

void main() {
  setUpAll(loadGoldenFont);

  testWidgets(
    "a menu's rows open and under a finger, in light and dark, on liquid "
    'glass',
    (tester) async {
      const states = [_State.open, _State.held];
      await expectGoldenGrid(
        tester,
        'goldens/glass_menu_states.png',
        cellSize: _menuCellSize,
        columns: [for (final state in states) _labels[state]!],
        rows: {
          for (final brightness in _brightnesses)
            brightness.name: [
              for (final state in states) _cell(state, brightness: brightness),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    "a menu's submenu open over it, in light and dark, on liquid glass",
    (tester) async {
      await expectGoldenGrid(
        tester,
        'goldens/glass_menu_submenu.png',
        cellSize: _submenuCellSize,
        columns: [for (final brightness in _brightnesses) brightness.name],
        rows: {
          _labels[_State.submenu]!: [
            for (final brightness in _brightnesses)
              _cell(_State.submenu, brightness: brightness),
          ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'a pop-up button closed and open, in light and dark, on liquid glass',
    (tester) async {
      const states = [_State.popUpClosed, _State.popUpOpen];
      await expectGoldenGrid(
        tester,
        'goldens/glass_menu_pop_up.png',
        cellSize: _popUpCellSize,
        columns: [for (final state in states) _labels[state]!],
        rows: {
          for (final brightness in _brightnesses)
            brightness.name: [
              for (final state in states) _cell(state, brightness: brightness),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the open menu and the closed pop-up button under Increase Contrast, '
    'Reduce Transparency, right to left and AX3 text',
    (tester) async {
      const columns = [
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
      await expectGoldenGrid(
        tester,
        'goldens/glass_menu_traits.png',
        cellSize: _traitsCellSize,
        columns: [for (final (label, _, _, _, _) in columns) label],
        rows: {
          for (final state in [_State.open, _State.popUpClosed])
            _labels[state]!: [
              for (final (_, brightness, traits, direction, scaler) in columns)
                _cell(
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
    'the open menu and a row under a finger on fake and flat glass',
    (tester) async {
      const columns = [
        (Brightness.light, _State.open),
        (Brightness.light, _State.held),
        (Brightness.dark, _State.open),
        (Brightness.dark, _State.held),
      ];
      await expectGoldenGrid(
        tester,
        'goldens/glass_menu_renderers.png',
        cellSize: _menuCellSize,
        columns: [
          for (final (brightness, state) in columns)
            '${brightness.name} ${_labels[state]}',
        ],
        rows: {
          for (final (name, renderer) in const [
            ('fake', FakeGlassRenderer()),
            ('flat', FlatGlassRenderer()),
          ])
            name: [
              for (final (brightness, state) in columns)
                _cell(state, brightness: brightness, renderer: renderer),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );
}

/// The root overlay a menu shows on, filling the cell, with [control] near
/// its top so the menu opens down into the cell.
class const _Stage(final Widget control) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Overlay.wrap(
    child: Align(
      alignment: Alignment.topCenter,
      child: Padding(padding: const EdgeInsets.only(top: 20), child: control),
    ),
  );
}
