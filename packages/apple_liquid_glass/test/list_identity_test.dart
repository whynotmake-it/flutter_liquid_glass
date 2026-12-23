import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/list_host.dart';
import 'support/windows.dart';

// Whether the selection ring of the row titled [title] shows its check.
bool _picked(WidgetTester tester, String title) => tester
    .widget<GlassListRowMark>(
      find.descendant(
        of: find.ancestor(
          of: find.text(title),
          matching: find.byType(GlassListRow),
        ),
        matching: find.byType(GlassListRowMark),
      ),
    )
    .selected;

Widget _plants({
  required GlassListSelectionController<String> selection,
  bool editing = true,
}) => listHost(
  GlassListEditing(
    editing: editing,
    selection: selection,
    child: GlassListSection(
      ids: const ['Fern', 'Fig'],
      children: const [
        GlassListRow(title: Text('Fern')),
        GlassListRow(title: Text('Fig')),
      ],
    ),
  ),
);

void main() {
  testWidgets("a row in a section with ids selects by the section's id, "
      'with no id of its own, and a typed controller drives the rings and '
      'hears taps', (tester) async {
    final selection = GlassListSelectionController<String>({'Fig'});
    addTearDown(selection.dispose);
    await tester.pumpWidget(_plants(selection: selection));
    await tester.settleMotion();
    expect(_picked(tester, 'Fern'), isFalse);
    expect(_picked(tester, 'Fig'), isTrue);
    await tester.tap(find.text('Fern'));
    await tester.settleMotion();
    expect(selection.value, {'Fern', 'Fig'});
    expect(_picked(tester, 'Fern'), isTrue);
    selection.deselect('Fig');
    await tester.pump();
    expect(_picked(tester, 'Fig'), isFalse);
    selection.clear();
    await tester.pump();
    expect(_picked(tester, 'Fern'), isFalse);
  });

  testWidgets('flipping editing with the same controller puts the rows into '
      'editing', (tester) async {
    final selection = GlassListSelectionController<String>();
    addTearDown(selection.dispose);
    await tester.pumpWidget(_plants(selection: selection, editing: false));
    await tester.settleMotion();
    expect(find.byType(GlassListRowMark), findsNothing);
    await tester.pumpWidget(_plants(selection: selection));
    await tester.settleMotion();
    expect(find.byType(GlassListRowMark), findsNWidgets(2));
  });

  testWidgets('a passed selection controller outlives the editing', (
    tester,
  ) async {
    final selection = GlassListSelectionController<String>();
    await tester.pumpWidget(_plants(selection: selection));
    await tester.pumpWidget(const SizedBox());
    selection
      ..addListener(() {})
      ..select('Fern');
    expect(selection.value, {'Fern'});
    selection.dispose();
  });

  testWidgets("a row whose own id differs from its section's asserts", (
    tester,
  ) async {
    await tester.pumpWidget(
      listHost(
        GlassListSection(
          ids: const ['Fern'],
          children: const [GlassListRow(title: Text('Fern'), id: 'Fig')],
        ),
      ),
    );
    expect(
      tester.takeException(),
      isA<AssertionError>().having(
        (error) => error.message,
        'message',
        contains('Fig'),
      ),
    );
  });

  testWidgets('a row whose id is not of the selection type asserts, naming '
      'the row', (tester) async {
    final selection = GlassListSelectionController<int>();
    addTearDown(selection.dispose);
    await tester.pumpWidget(
      listHost(
        GlassListEditing(
          editing: true,
          selection: selection,
          child: const GlassListSection(
            children: [GlassListRow(title: Text('Fern'), id: 'Fern')],
          ),
        ),
      ),
    );
    expect(
      tester.takeException(),
      isA<AssertionError>().having(
        (error) => '${error.message}',
        'message',
        allOf(contains('Fern'), contains('selection')),
      ),
    );
  });

  testWidgets("a typed menu builder and primary action get a row's id as "
      'their type', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final built = <Set<String>>[];
    final opened = <Set<String>>[];
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) => GlassTestScope(child: child!),
        home: GlassListContextMenu<String>(
          menuBuilder: (context, ids) {
            built.add(ids);
            return [GlassMenuItem(title: 'Water', onPressed: () {})];
          },
          onPrimaryAction: opened.add,
          child: Align(
            alignment: Alignment.topCenter,
            child: GlassListSection(
              ids: const ['Fern', 'Fig'],
              children: const [
                GlassListRow(title: Text('Fern')),
                GlassListRow(title: Text('Fig')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Fig'));
    await tester.settleMotion();
    expect(opened, [
      {'Fig'},
    ]);
    expect(built.map((ids) => ids.single), containsAll(['Fern', 'Fig']));
    expect(built, everyElement(isA<Set<String>>()));
  });

  testWidgets("an outline's levels are the section's data: rows not built "
      'yet are planned as children, and a row with no level of its own '
      'indents by its id', (tester) async {
    final children = [for (var i = 0; i < 40; i++) 'Fern $i'];
    final ids = ['Plants', ...children, 'Tools'];
    await tester.pumpWidget(
      listHost(
        SizedBox(
          height: 600,
          child: CustomScrollView(
            slivers: [
              GlassSliverListSection(
                ids: ids,
                itemCount: ids.length,
                outlineLevelOf: (id) => switch (id) {
                  'Plants' => 0,
                  'Tools' => null,
                  _ => 1,
                },
                itemBuilder: (context, i) => GlassListRow(
                  key: ValueKey(ids[i]),
                  title: Text(ids[i]),
                  expanded: i == 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Fern 39'), findsNothing);
    final list = tester.widget<RawGlassList>(find.byType(RawGlassList));
    expect((list.planner as ListRowPlanner).levelOf!('Fern 39'), 1);
    final plants = tester.getTopLeft(find.text('Plants')).dx;
    expect(tester.getTopLeft(find.text('Fern 0')).dx - plants, 6);
  });

  testWidgets("a row's own indentation level must match its section's", (
    tester,
  ) async {
    await tester.pumpWidget(
      listHost(
        GlassListSection(
          ids: const ['Fern'],
          outlineLevelOf: (id) => 1,
          children: const [
            GlassListRow(title: Text('Fern'), indentationLevel: 2),
          ],
        ),
      ),
    );
    expect(
      tester.takeException(),
      isA<AssertionError>().having(
        (error) => '${error.message}',
        'message',
        contains('indentationLevel 2'),
      ),
    );
  });
}
