import 'dart:io';
import 'dart:ui' show CheckedState, SemanticsRole;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_content.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget home) => GlassTestApp(
  home: Align(alignment: const Alignment(0, -0.6), child: home),
);

// The titles of the menu rows read as checked.
Future<Set<String>> _checked(WidgetTester tester) async {
  final semantics = tester.ensureSemantics();
  try {
    await tester.pump();
    return {
      for (final node
          in find.semantics
              .byPredicate(
                (node) => const {
                  SemanticsRole.menuItem,
                  SemanticsRole.menuItemCheckbox,
                }.contains(node.role),
              )
              .evaluate())
        if (node.getSemanticsData().flagsCollection.isChecked ==
            CheckedState.isTrue)
          node.label,
    };
  } finally {
    semantics.dispose();
  }
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byType(GlassButton));
  await tester.settleMotion();
}

final _house = <GlassMenuEntry>[
  const GlassMenuSection(
    title: 'Inside',
    children: [
      GlassPopUpItem(value: 'kitchen', title: 'Kitchen'),
      GlassPopUpItem(value: 'hall', title: 'Hall'),
    ],
  ),
  const GlassSubmenu(
    title: 'Outside',
    children: [
      GlassPopUpItem(value: 'balcony', title: 'Balcony'),
      GlassPopUpItem(value: 'garden', title: 'Garden'),
    ],
  ),
  GlassMenuDeferred(
    () async => const [GlassPopUpItem(value: 'attic', title: 'Attic')],
    id: 'upstairs',
  ),
];

class const _Room({
  required final List<String> chosen,
  final String initial = 'hall',
  final List<GlassMenuEntry>? entries,
  final VoidCallback? onOpen,
  final VoidCallback? onClose,
  super.key,
}) extends StatefulWidget {
  @override
  State<_Room> createState() => _RoomState();
}

class _RoomState() extends State<_Room> {
  late var _value = widget.initial;

  @override
  Widget build(BuildContext context) => GlassPopUpButton<String>(
    value: _value,
    menuChildren: widget.entries ?? _house,
    onOpen: widget.onOpen,
    onClose: widget.onClose,
    onChanged: (value) {
      widget.chosen.add(value);
      setState(() => _value = value);
    },
  );
}

class const _Sample() extends StatefulWidget {
  @override
  State<_Sample> createState() => _SampleState();
}

class _SampleState() extends State<_Sample> {
  String sort = 'name';

  @override
  Widget build(BuildContext context) {
    final button = GlassPopUpButton<String>(
      value: sort,
      menuChildren: const [
        GlassPopUpItem(value: 'name', title: 'Name'),
        GlassPopUpItem(value: 'date', title: 'Date'),
        GlassSubmenu(
          title: 'More',
          children: [GlassPopUpItem(value: 'size', title: 'Size')],
        ),
      ],
      onChanged: (value) => setState(() => sort = value),
      builder: (context, details) => GlassButton.gray(
        onPressed: details.onPressed,
        statesController: details.statesController,
        focusNode: details.focusNode,
        child: details.label,
      ),
    );
    return button;
  }
}

List<String> _trimmed(String source) => [
  for (final line in source.split('\n'))
    if (line.trim().isNotEmpty) line.trim(),
];

void main() {
  testWidgets('a pop-up whose menu holds a section, a submenu and a deferred '
      'list checks and reports the value chosen from each, and a reopened '
      'menu checks the current value', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final chosen = <String>[];
    await tester.pumpWidget(_app(_Room(chosen: chosen)));
    await _open(tester);
    expect(await _checked(tester), {'Hall'});
    await tester.tap(find.text('Kitchen'));
    await tester.settleMotion();
    expect(chosen, ['kitchen']);
    await tester.pickGlassMenuItem(
      find.byType(GlassButton),
      'Balcony',
      submenus: ['Outside'],
    );
    expect(chosen, ['kitchen', 'balcony']);
    await _open(tester);
    await tester.tap(find.text('Outside').last);
    await tester.settleMotion();
    expect(await _checked(tester), {'Balcony'});
    await tester.tap(find.text('Outside').last);
    await tester.settleMotion();
    await tester.tap(find.text('Attic'));
    await tester.settleMotion();
    expect(chosen, ['kitchen', 'balcony', 'attic']);
    await _open(tester);
    expect(await _checked(tester), {'Attic'});
  });

  testWidgets('the label shows the title of the option holding the value, in '
      'a section, in a submenu, and in a deferred list once loaded', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final chosen = <String>[];
    await tester.pumpWidget(
      _app(_Room(key: const Key('garden'), chosen: chosen, initial: 'garden')),
    );
    expect(find.text('Garden'), findsOneWidget);
    await tester.pumpWidget(
      _app(_Room(key: const Key('hall'), chosen: chosen)),
    );
    expect(find.text('Hall'), findsOneWidget);
    await tester.pumpWidget(
      _app(_Room(key: const Key('attic'), chosen: chosen, initial: 'attic')),
    );
    expect(find.text('Attic'), findsNothing);
    await _open(tester);
    await tester.tapAt(const Offset(201, 860));
    await tester.settleMotion();
    expect(find.text('Attic'), findsOneWidget);
  });

  testWidgets("a pop-up's onOpen and onClose run as its menu shows and goes", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(
      _app(
        _Room(
          chosen: log,
          entries: const [
            GlassPopUpItem(value: 'hall', title: 'Hall'),
            GlassPopUpItem(value: 'attic', title: 'Attic'),
          ],
          onOpen: () => log.add('open'),
          onClose: () => log.add('close'),
        ),
      ),
    );
    await _open(tester);
    expect(log, ['open']);
    await tester.tap(find.text('Attic'));
    await tester.settleMotion();
    expect(log, ['open', 'attic', 'close']);
  });

  testWidgets("the pop-up's states controller and focus node reach its "
      'button, the default one and a built one', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final states = WidgetStatesController();
    final focus = FocusNode();
    addTearDown(states.dispose);
    addTearDown(focus.dispose);
    GlassPopUpButtonDetails? given;
    await tester.pumpWidget(
      _app(
        GlassPopUpButton<int>(
          value: 1,
          menuChildren: const [GlassPopUpItem(value: 1, title: 'One')],
          onChanged: (_) {},
          builder: (context, details) {
            given = details;
            return GlassButton(
              onPressed: details.onPressed,
              child: details.label,
            );
          },
          statesController: states,
          focusNode: focus,
        ),
      ),
    );
    expect(given?.statesController, same(states));
    expect(given?.focusNode, same(focus));
    await tester.pumpWidget(
      _app(
        GlassPopUpButton<int>(
          value: 1,
          menuChildren: const [GlassPopUpItem(value: 1, title: 'One')],
          onChanged: (_) {},
          statesController: states,
          focusNode: focus,
        ),
      ),
    );
    final button = tester.widget<GlassButton>(find.byType(GlassButton));
    expect(button.statesController, same(states));
    expect(button.focusNode, same(focus));
  });

  test('an option in a menu with no selection asserts', () {
    expect(
      () => menuSpecs(const [
        GlassPopUpItem(value: 1, title: 'One'),
      ], loadingLabel: ''),
      throwsAssertionError,
    );
    final rows = menuSpecs(
      const [GlassPopUpItem(value: 1, title: 'One')],
      loadingLabel: '',
      selection: const GlassMenuSelection(value: 1),
    );
    expect(
      rows.single,
      isA<MenuRowSpec>().having((r) => r.marked, 'marked', true),
    );
  });

  testWidgets('a context menu given an option and no selection asserts as it '
      'opens', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassMenuController();
    await tester.pumpWidget(
      _app(
        GlassContextMenu(
          controller: controller,
          menuChildren: const [GlassPopUpItem(value: 1, title: 'One')],
          child: const SizedBox(width: 120, height: 80),
        ),
      ),
    );
    expect(
      controller.open,
      throwsA(
        isAssertionError.having(
          (error) => error.message,
          'message',
          contains('A GlassPopUpItem stands for a value of its menu'),
        ),
      ),
    );
  });

  testWidgets("the pop-up's dartdoc sample builds as written, its builder "
      'taking the context and the details', (tester) async {
    final doc = File(
      'lib/src/widgets/presentations/pop_up_button.dart',
    ).readAsStringSync();
    final from = doc.indexOf('/// ```dart\n/// GlassPopUpButton<String>(');
    final sample = doc.substring(from, doc.indexOf('/// ```\n', from + 1));
    final lines = _trimmed(sample.replaceAll('///', ''));
    final body = lines.sublist(2, lines.length - 1);
    final here = _trimmed(
      File('test/menu/pop_up_menu_widget_test.dart').readAsStringSync(),
    );
    final at = here.indexOf('final button = GlassPopUpButton<String>(');
    expect(at, isNot(-1));
    expect(here.sublist(at + 1, at + 1 + body.length), body);
    expect(here[at + 1 + body.length], ');');

    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(const _Sample()));
    expect(find.text('Name'), findsOneWidget);
    await tester.pickGlassMenuItem(
      find.byType(GlassButton),
      'Size',
      submenus: ['More'],
    );
    expect(find.text('Size'), findsOneWidget);
  });
}
