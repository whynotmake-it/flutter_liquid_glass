import 'dart:async';
import 'dart:ui' show CheckedState, SemanticsRole, Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor_semantics.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _enabled = 'Enabled';
const _disabled = 'Disabled';

Widget _app(Widget home) => GlassTestApp(
  home: Align(alignment: const Alignment(0, -0.8), child: home),
);

SemanticsNode _node(WidgetTester tester, String label) =>
    tester.getSemantics(find.bySemanticsLabel(label));

List<SemanticsNode> _nodes(WidgetTester tester) {
  final all = <SemanticsNode>[];
  bool visit(SemanticsNode node) {
    if (!node.isMergedIntoParent) all.add(node);
    node.visitChildren(visit);
    return true;
  }

  visit(
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  return all;
}

typedef _Reading = ({
  SemanticsRole role,
  CheckedState checked,
  Tristate selected,
  Tristate expanded,
  bool button,
  bool header,
  bool liveRegion,
  String value,
});

_Reading _read(SemanticsData data) => (
  role: data.role,
  checked: data.flagsCollection.isChecked,
  selected: data.flagsCollection.isSelected,
  expanded: data.flagsCollection.isExpanded,
  button: data.flagsCollection.isButton,
  header: data.flagsCollection.isHeader,
  liveRegion: data.flagsCollection.isLiveRegion,
  value: data.value,
);

_Reading _row({
  SemanticsRole role = SemanticsRole.menuItem,
  CheckedState checked = CheckedState.none,
  Tristate selected = Tristate.none,
  Tristate expanded = Tristate.none,
}) => (
  role: role,
  checked: checked,
  selected: selected,
  expanded: expanded,
  button: true,
  header: false,
  liveRegion: false,
  value: 'Detail',
);

GlassMenuItem _item(
  String title,
  bool enabled, [
  GlassMenuItemState state = GlassMenuItemState.off,
]) => GlassMenuItem(
  title: title,
  subtitle: 'Detail',
  enabled: enabled,
  state: state,
  onPressed: () {},
);

List<GlassMenuEntry> _pair(GlassMenuEntry Function(String, bool) entry) => [
  entry(_enabled, true),
  entry(_disabled, false),
];

List<GlassMenuEntry> _cells(GlassMenuItemState state) => [
  GlassMenuSection(
    elementSize: GlassMenuElementSize.medium,
    children: _pair((title, enabled) => _item(title, enabled, state)),
  ),
];

const _checkbox = SemanticsRole.menuItemCheckbox;

final _pairs = <(String, List<GlassMenuEntry>, _Reading)>[
  ('an item, off', _pair(_item), _row()),
  (
    'an item, on',
    _pair((t, e) => _item(t, e, GlassMenuItemState.on)),
    _row(role: _checkbox, checked: CheckedState.isTrue),
  ),
  (
    'an item, mixed',
    _pair((t, e) => _item(t, e, GlassMenuItemState.mixed)),
    _row(role: _checkbox, checked: CheckedState.mixed),
  ),
  (
    'an option, off',
    _pair(
      (t, e) =>
          GlassPopUpItem(value: 1, title: t, subtitle: 'Detail', enabled: e),
    ),
    _row(),
  ),
  (
    'an option, on',
    _pair(
      (t, e) =>
          GlassPopUpItem(value: 2, title: t, subtitle: 'Detail', enabled: e),
    ),
    _row(role: _checkbox, checked: CheckedState.isTrue),
  ),
  (
    'a submenu',
    _pair(
      (t, e) => GlassSubmenu(
        title: t,
        subtitle: 'Detail',
        enabled: e,
        children: [GlassMenuItem(title: 'Inner', onPressed: () {})],
      ),
    ),
    _row(expanded: Tristate.isFalse),
  ),
  (
    'a cell, off',
    _cells(GlassMenuItemState.off),
    _row(selected: Tristate.isFalse),
  ),
  (
    'a cell, on',
    _cells(GlassMenuItemState.on),
    _row(
      role: _checkbox,
      checked: CheckedState.isTrue,
      selected: Tristate.isTrue,
    ),
  ),
  (
    'a cell, mixed, which draws no mixed mark',
    _cells(GlassMenuItemState.mixed),
    _row(
      role: _checkbox,
      checked: CheckedState.isTrue,
      selected: Tristate.isTrue,
    ),
  ),
];

// Opens a menu of [entries]; one whose loading row spins never rests, so
// [spins] waits a counted 1.5 s for the open instead.
Future<void> _open(
  WidgetTester tester,
  List<GlassMenuEntry> entries, {
  bool spins = false,
}) async {
  final controller = GlassMenuController();
  await tester.pumpWidget(
    _app(
      GlassMenuAnchor(
        controller: controller,
        selection: const GlassMenuSelection(value: 2),
        menuChildren: entries,
        child: const SizedBox(width: 120, height: 44),
      ),
    ),
  );
  controller.open();
  if (spins) {
    await tester.pumpMotionFrames(90);
  } else {
    await tester.settleMotion();
  }
}

void main() {
  group('a row reads the same whether its zone or the row describes it, '
      'enabled or not', () {
    for (final (kind, entries, reading) in _pairs) {
      testWidgets(kind, (tester) async {
        GlassTestWindows.iPhone.apply(tester);
        final semantics = tester.ensureSemantics();
        await _open(tester, entries);
        final on = _node(tester, _enabled).getSemanticsData();
        final off = _node(tester, _disabled).getSemanticsData();
        expect(_read(on), reading, reason: 'the zone of the enabled row');
        expect(_read(off), reading, reason: 'the disabled row');
        expect(on.flagsCollection.isEnabled, Tristate.isTrue);
        expect(off.flagsCollection.isEnabled, Tristate.isFalse);
        expect(on.hasAction(SemanticsAction.tap), isTrue);
        expect(off.hasAction(SemanticsAction.tap), isFalse);
        semantics.dispose();
      });
    }

    testWidgets("the back row of a submenu's card", (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final semantics = tester.ensureSemantics();
      await _open(tester, [
        GlassSubmenu(
          title: _enabled,
          subtitle: 'Detail',
          children: [GlassMenuItem(title: 'Inner', onPressed: () {})],
        ),
      ]);
      final row = _node(tester, _enabled);
      row.owner!.performAction(row.id, SemanticsAction.tap);
      await tester.settleMotion();
      expect(find.bySemanticsLabel('Inner'), findsOneWidget);
      final back = _node(tester, _enabled).getSemanticsData();
      expect(_read(back), _row(expanded: Tristate.isTrue));
      expect(back.flagsCollection.isEnabled, Tristate.isTrue);
      semantics.dispose();
    });

    testWidgets("a section's header", (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final semantics = tester.ensureSemantics();
      await _open(tester, [
        GlassMenuSection(title: 'Header', children: [_item('Row', true)]),
      ]);
      final header = _node(tester, 'Header').getSemanticsData();
      expect(_read(header), (
        role: SemanticsRole.none,
        checked: CheckedState.none,
        selected: Tristate.none,
        expanded: Tristate.none,
        button: false,
        header: true,
        liveRegion: false,
        value: '',
      ));
      expect(header.flagsCollection.isEnabled, Tristate.none);
      semantics.dispose();
    });

    testWidgets('a loading row', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final semantics = tester.ensureSemantics();
      final never = Completer<List<GlassMenuEntry>>();
      await _open(tester, [
        GlassMenuDeferred(() => never.future, loadingTitle: 'Loading'),
      ], spins: true);
      final loading = _node(tester, 'Loading').getSemanticsData();
      expect(_read(loading), (
        role: SemanticsRole.none,
        checked: CheckedState.none,
        selected: Tristate.none,
        expanded: Tristate.none,
        button: false,
        header: false,
        liveRegion: true,
        value: '',
      ));
      semantics.dispose();
    });
  });

  testWidgets("a context menu on a list row offers its submenus' items, "
      'labeled with the submenu first, and nothing of a deferred group or of '
      'an option with no selection', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    final log = <String>[];
    var loads = 0;
    await tester.pumpWidget(
      _app(
        GlassContextMenu(
          menuChildren: [
            GlassMenuItem(title: 'Water', onPressed: () => log.add('Water')),
            GlassSubmenu(
              title: 'Sort By',
              children: [
                GlassMenuItem(title: 'Name', onPressed: () => log.add('Name')),
                GlassSubmenu(
                  title: 'Order',
                  children: [
                    GlassMenuItem(
                      title: 'Descending',
                      onPressed: () => log.add('Descending'),
                    ),
                  ],
                ),
                GlassMenuItem(
                  title: 'Size',
                  enabled: false,
                  onPressed: () => log.add('Size'),
                ),
              ],
            ),
            GlassSubmenu(
              title: 'Hidden',
              hidden: true,
              children: [GlassMenuItem(title: 'Gone', onPressed: () {})],
            ),
            GlassMenuDeferred(() async {
              loads++;
              return [GlassMenuItem(title: 'Later', onPressed: () {})];
            }),
            const GlassPopUpItem(value: 1, title: 'One'),
          ],
          child: GlassListSection(
            children: [
              GlassListRow(title: const Text('Fern'), onPressed: () {}),
            ],
          ),
        ),
      ),
    );
    final node = tester.getSemantics(find.text('Fern'));
    final ids = node.getSemanticsData().customSemanticsActionIds ?? [];
    final labels = [
      for (final id in ids) CustomSemanticsAction.getAction(id)!.label,
    ];
    expect(labels, ['Water', 'Sort By, Name', 'Sort By, Order, Descending']);
    node.owner!.performAction(node.id, SemanticsAction.customAction, ids[2]);
    await tester.pump();
    expect(log, ['Descending']);
    expect(loads, 0);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  test("the custom actions report an option's value through the menu's "
      'selection, wherever it sits, and offer none without a report', () {
    final reported = <Object?>[];
    final entries = [
      const GlassPopUpItem(value: 1, title: 'One'),
      const GlassMenuSection(
        children: [
          GlassPopUpItem(value: 2, title: 'Two'),
          GlassPopUpItem(value: 3, title: 'Three', enabled: false),
        ],
      ),
      const GlassSubmenu(
        title: 'More',
        children: [GlassPopUpItem(value: 4, title: 'Four')],
      ),
    ];
    final actions = menuActions(
      entries,
      localizations: const DefaultGlassLocalizations(),
      selection: GlassMenuSelection(value: 1, onChanged: reported.add),
    );
    expect(
      [for (final action in actions.keys) action.label],
      [
        'One',
        'Two',
        'More, Four',
      ],
    );
    for (final run in actions.values) {
      run();
    }
    expect(reported, [1, 2, 4]);
    expect(
      menuActions(
        entries,
        localizations: const DefaultGlassLocalizations(),
        selection: const GlassMenuSelection(value: 1),
      ),
      isEmpty,
    );
  });

  testWidgets('a tooltip around a menu anchor names the anchor, not a node '
      'above it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        GlassTooltip(
          message: 'Sort',
          child: GlassMenuAnchor(
            menuChildren: [GlassMenuItem(title: 'Name', onPressed: () {})],
            child: const SizedBox(width: 44, height: 44),
          ),
        ),
      ),
    );
    final named = [
      for (final node in _nodes(tester))
        if (node.getSemanticsData().tooltip == 'Sort') node,
    ];
    expect(named, hasLength(1));
    expect(
      named.single.getSemanticsData().flagsCollection.isExpanded,
      Tristate.isFalse,
      reason: "the anchor's node, which reads whether its menu shows",
    );
    await tester.pumpWidget(
      _app(
        GlassTooltip(
          message: 'Sort',
          child: GlassMenuAnchor(
            menuChildren: [GlassMenuItem(title: 'Name', onPressed: () {})],
            builder: (context, controller, child) => RawGlassButton(
              onPressed: controller.open,
              builder: (context, details) => details.label,
              child: child!,
            ),
            child: const SizedBox(width: 44, height: 44),
          ),
        ),
      ),
    );
    expect(
      [
        for (final node in _nodes(tester))
          if (node.getSemanticsData().tooltip.isNotEmpty)
            node.getSemanticsData().tooltip,
      ],
      ['Sort'],
      reason: 'a glass button under the anchor claims it too, read once',
    );
    semantics.dispose();
  });
}
