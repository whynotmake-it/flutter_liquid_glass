@Tags(['golden'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_grid.dart';

enum _Variant() {
  plain,
  chevron,
  toggle,
  destructive,
}

enum _State() {
  rest,
  pressed,
  selected,
  disabled,
  focused,
}

const _rowCellSize = Size(300, 96);

const _brightnesses = [Brightness.light, Brightness.dark];

const _variantTitles = {
  _Variant.plain: 'About',
  _Variant.chevron: 'Wi-Fi',
  _Variant.toggle: 'Airplane Mode',
  _Variant.destructive: 'Delete Account',
};

GoldenCell _rowCell(
  WidgetTester tester,
  _Variant variant,
  _State state, {
  required Brightness brightness,
  GlassRenderer renderer = const LiquidGlassRenderer(),
  GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  TextDirection textDirection = TextDirection.ltr,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  final rowStates = WidgetStatesController();
  final switchStates = WidgetStatesController();
  addTearDown(rowStates.dispose);
  addTearDown(switchStates.dispose);
  final title = _variantTitles[variant]!;
  final toggle = variant == _Variant.toggle;
  final row = GlassListRow(
    title: Text(title),
    leading: switch (variant) {
      _Variant.chevron => const _Square(GlassColors.systemBlue),
      _Variant.toggle => const _Square(GlassColors.systemOrange),
      _Variant.plain || _Variant.destructive => null,
    },
    detail: variant == _Variant.chevron ? const Text('Home') : null,
    accessories: switch (variant) {
      _Variant.chevron => const [GlassListAccessory.disclosureIndicator()],
      _Variant.toggle => [
        GlassListAccessory.custom(
          GlassSwitch(
            value: true,
            onChanged: state == _State.disabled ? null : (_) {},
            statesController: switchStates,
            autofocus: state == _State.focused,
          ),
        ),
      ],
      _Variant.plain || _Variant.destructive => const [],
    },
    onPressed: toggle ? null : () {},
    enabled: state != _State.disabled,
    selected: state == _State.selected,
    autofocus: !toggle && state == _State.focused,
    statesController: rowStates,
  );
  final states = toggle ? switchStates : rowStates;
  return GoldenCell(
    brightness: brightness,
    renderer: renderer,
    traits: traits,
    textDirection: textDirection,
    textScaler: textScaler,
    child: _Page(
      child: GlassListSection(
        style: variant == _Variant.destructive
            ? GlassListSection.styleFrom(
                foregroundColor: GlassColors.systemRed,
              )
            : null,
        children: [row],
      ),
    ),
    act: switch (state) {
      _State.pressed => (tester) => holdDown(
        tester,
        toggle ? find.byType(GlassSwitch) : find.text(title),
      ),
      _State.focused => showKeyboardFocus,
      _State.rest || _State.selected || _State.disabled => null,
    },
    verify: () {
      expect(states.value, {
        if (toggle) WidgetState.selected,
        ...switch (state) {
          _State.rest || _State.selected => const <WidgetState>{},
          _State.pressed => {WidgetState.pressed},
          _State.disabled => {WidgetState.disabled},
          _State.focused => {WidgetState.focused},
        },
      });
      if (state == _State.selected) {
        expect(
          tester.getSemantics(find.text(title)),
          isSemantics(isSelected: true),
        );
      }
    },
  );
}

GoldenCell _sectionCell(
  WidgetTester tester,
  GlassListLayout layout, {
  required Brightness brightness,
}) => GoldenCell(
  brightness: brightness,
  child: _Page(
    color: layout == GlassListLayout.plain
        ? GlassColors.systemBackground
        : GlassColors.systemGroupedBackground,
    child: GlassListSection(
      layout: layout,
      header: const Text('Network'),
      footer: const Text('Shown to devices nearby.'),
      children: [
        GlassListRow(
          leading: const _Square(GlassColors.systemBlue),
          title: const Text('Wi-Fi'),
          detail: const Text('Home'),
          accessories: const [GlassListAccessory.disclosureIndicator()],
          onPressed: () {},
        ),
        GlassListRow(
          leading: const _Square(GlassColors.systemGreen),
          title: const Text('Hotspot'),
          subtitle: const Text('Two devices'),
          accessories: [
            GlassListAccessory.custom(
              GlassSwitch(value: true, onChanged: (_) {}),
            ),
          ],
        ),
        GlassListRow(
          title: const Text('Private Address'),
          accessories: const [GlassListAccessory.checkmark()],
          onPressed: () {},
        ),
      ],
    ),
  ),
  verify: () {
    expect(
      tester.widget<GlassListSection>(find.byType(GlassListSection)).layout,
      layout,
    );
    expect(
      tester.getRect(find.byType(GlassListRow).first).left,
      layout == GlassListLayout.insetGrouped ? GlassListSection.margin : 0,
    );
  },
);

GoldenCell _editingCell(
  WidgetTester tester, {
  required Brightness brightness,
}) => GoldenCell(
  brightness: brightness,
  child: _Page(
    child: GlassListEditing<Object?>(
      editing: true,
      child: GlassListSection(
        header: const Text('Favorites'),
        children: [
          GlassListRow(
            title: const Text('Mail'),
            accessories: [GlassListAccessory.delete(onPressed: () {})],
          ),
          GlassListRow(
            title: const Text('Notes'),
            accessories: [GlassListAccessory.insert(onPressed: () {})],
          ),
          GlassListRow(
            title: const Text('Photos'),
            accessories: const [GlassListAccessory.disclosureIndicator()],
            onPressed: () {},
          ),
        ],
      ),
    ),
  ),
  verify: () {
    expect(
      GlassListEditing.maybeOf(tester.element(find.text('Mail')))?.editing,
      isTrue,
    );
    for (final title in ['Mail', 'Notes']) {
      expect(_marksOf(title), findsOneWidget);
    }
  },
);

GoldenCell _selectingCell(
  WidgetTester tester, {
  required Brightness brightness,
}) {
  const titles = ['Mail', 'Notes', 'Photos'];
  final selection = GlassListSelectionController<String>({'Notes'});
  addTearDown(selection.dispose);
  return GoldenCell(
    brightness: brightness,
    child: _Page(
      child: GlassListEditing<String>(
        editing: true,
        selection: selection,
        child: CustomScrollView(
          shrinkWrap: true,
          slivers: [
            GlassSliverListSection(
              header: const Text('Order'),
              ids: titles,
              itemCount: titles.length,
              itemBuilder: (context, i) => GlassListRow(title: Text(titles[i])),
              onReorderItem: (_, _) {},
            ),
          ],
        ),
      ),
    ),
    verify: () {
      expect(selection.value, {'Notes'});
      for (final title in titles) {
        expect(_marksOf(title), findsNWidgets(2));
        expect(
          tester
              .widgetList<GlassListRowMark>(_marksOf(title))
              .where((mark) => mark.selected),
          title == 'Notes' ? hasLength(1) : isEmpty,
        );
      }
    },
  );
}

GoldenCell _swipeCell(
  WidgetTester tester, {
  required Brightness brightness,
  required GlassSwipeSide side,
}) {
  final controller = GlassSwipeActionsController();
  addTearDown(controller.dispose);
  return GoldenCell(
    brightness: brightness,
    child: _Page(
      child: GlassListSection(
        header: const Text('Inbox'),
        children: [
          GlassSwipeActions(
            controller: controller,
            leading: [
              GlassSwipeAction(
                title: 'Unread',
                backgroundColor: GlassColors.systemBlue,
                onPressed: () {},
              ),
            ],
            trailing: [
              GlassSwipeAction(
                title: 'Delete',
                destructive: true,
                onPressed: () {},
              ),
              GlassSwipeAction(
                title: 'Flag',
                backgroundColor: GlassColors.systemOrange,
                onPressed: () {},
              ),
            ],
            child: GlassListRow(
              title: const Text('Message'),
              subtitle: const Text('See you at noon by the station'),
              onPressed: () {},
            ),
          ),
          GlassListRow(
            title: const Text('Receipt'),
            subtitle: const Text('Your order shipped'),
            onPressed: () {},
          ),
        ],
      ),
    ),
    act: (tester) async {
      await tester.swipeGlassRow(find.text('Message'), side: side);
      return null;
    },
    verify: () => expect(controller.openSide, side),
  );
}

Finder _marksOf(String title) => find.descendant(
  of: find.ancestor(of: find.text(title), matching: find.byType(GlassListRow)),
  matching: find.byType(GlassListRowMark),
);

void main() {
  setUpAll(loadGoldenFont);

  testWidgets(
    "each row's states in light and dark, on liquid glass",
    (tester) async {
      await expectGoldenGrid(
        tester,
        'goldens/glass_list_states.png',
        cellSize: _rowCellSize,
        columns: [for (final state in _State.values) state.name],
        rows: {
          for (final variant in _Variant.values)
            for (final brightness in _brightnesses)
              '${variant.name} ${brightness.name}': [
                for (final state in _State.values)
                  _rowCell(tester, variant, state, brightness: brightness),
              ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    "the section's layouts, its rows in editing and a row swiped open, in "
    'light and dark',
    (tester) async {
      await expectGoldenGrid(
        tester,
        'goldens/glass_list_sections.png',
        cellSize: const Size(360, 300),
        columns: [for (final brightness in _brightnesses) brightness.name],
        rows: {
          for (final layout in GlassListLayout.values)
            layout.name: [
              for (final brightness in _brightnesses)
                _sectionCell(tester, layout, brightness: brightness),
            ],
          'editing': [
            for (final brightness in _brightnesses)
              _editingCell(tester, brightness: brightness),
          ],
          'editing that selects and reorders': [
            for (final brightness in _brightnesses)
              _selectingCell(tester, brightness: brightness),
          ],
          for (final side in GlassSwipeSide.values)
            'swiped open ${side.name}': [
              for (final brightness in _brightnesses)
                _swipeCell(tester, brightness: brightness, side: side),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the rows under Increase Contrast, Reduce Transparency, right to left '
    'and AX3 text',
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
        'goldens/glass_list_traits.png',
        cellSize: const Size(360, 220),
        columns: [for (final (label, _, _, _, _) in columns) label],
        rows: {
          for (final variant in _Variant.values)
            variant.name: [
              for (final (_, brightness, traits, direction, scaler) in columns)
                _rowCell(
                  tester,
                  variant,
                  _State.rest,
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
    'the toggle and chevron rows at rest and pressed on fake and flat glass',
    (tester) async {
      const columns = [
        ('fake', FakeGlassRenderer(), Brightness.light),
        ('fake', FakeGlassRenderer(), Brightness.dark),
        ('flat', FlatGlassRenderer(), Brightness.light),
        ('flat', FlatGlassRenderer(), Brightness.dark),
      ];
      const states = [_State.rest, _State.pressed];
      await expectGoldenGrid(
        tester,
        'goldens/glass_list_renderers.png',
        cellSize: _rowCellSize,
        columns: [
          for (final (name, _, brightness) in columns)
            for (final state in states)
              '$name ${brightness.name} ${state.name}',
        ],
        rows: {
          for (final variant in [_Variant.toggle, _Variant.chevron])
            variant.name: [
              for (final (_, renderer, brightness) in columns)
                for (final state in states)
                  _rowCell(
                    tester,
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

/// The grouped page a list stands on, filling the cell, with its sections
/// centered on it.
class const _Page({
  required final Widget child,
  final Color color = GlassColors.systemGroupedBackground,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: GlassListBackground(
      color: color,
      child: Center(child: child),
    ),
  );
}

/// A rounded square in [color] in a row's leading slot, as a settings row
/// shows its symbol on a colored tile.
class const _Square(final Color color) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 24,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: GlassDynamicColor.resolve(color, context),
        borderRadius: const BorderRadius.all(Radius.circular(6)),
      ),
    ),
  );
}
