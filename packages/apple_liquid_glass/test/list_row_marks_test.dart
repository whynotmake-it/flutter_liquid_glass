import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/list_host.dart';

Finder _marksIn(String row) => find.descendant(
  of: find.ancestor(of: find.text(row), matching: find.byType(GlassListRow)),
  matching: find.byType(GlassListRowMark),
);

CustomPainter _painterOf(WidgetTester tester, Finder mark) => tester
    .widgetList<CustomPaint>(
      find.descendant(of: mark, matching: find.byType(CustomPaint)),
    )
    .map((paint) => paint.painter)
    .nonNulls
    .single;

void main() {
  testWidgets('a row in editing draws its edit controls, its grip and its '
      'outline chevron with the public marks, and each mark alone paints '
      'what the row paints', (tester) async {
    final turn = ValueNotifier<double>(0);
    addTearDown(turn.dispose);
    await tester.pumpWidget(
      listHost(
        GlassListEditing(
          editing: true,
          child: Column(
            children: [
              GlassListSection(
                children: [
                  GlassListRow(
                    title: const Text('Delete'),
                    accessories: [GlassListAccessory.delete(onPressed: () {})],
                  ),
                  GlassListRow(
                    title: const Text('Insert'),
                    accessories: [GlassListAccessory.insert(onPressed: () {})],
                  ),
                ],
              ),
              GlassListSection(
                ids: const ['Grip'],
                onReorderItem: (from, to) {},
                children: const [GlassListRow(title: Text('Grip'))],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final context = tester.element(find.byType(GlassListSection).first);
    final red = GlassDynamicColor.resolve(GlassColors.systemRed, context);
    final green = GlassDynamicColor.resolve(GlassColors.systemGreen, context);

    final delete = _painterOf(tester, _marksIn('Delete').first);
    final insert = _painterOf(tester, _marksIn('Insert').first);
    final grip = _painterOf(tester, _marksIn('Grip').first);
    final deleteMatcher = paints
      ..circle(radius: 11, color: red)
      ..rect(color: const Color(0xFFFFFFFF));
    final insertMatcher = paints
      ..circle(radius: 11, color: green)
      ..rect(color: const Color(0xFFFFFFFF))
      ..rect(color: const Color(0xFFFFFFFF));
    expect(
      tester.renderObject(
        find
            .descendant(
              of: _marksIn('Delete').first,
              matching: find.byType(CustomPaint),
            )
            .first,
      ),
      deleteMatcher,
    );
    expect(
      tester.renderObject(
        find
            .descendant(
              of: _marksIn('Insert').first,
              matching: find.byType(CustomPaint),
            )
            .first,
      ),
      insertMatcher,
    );

    await tester.pumpWidget(
      listHost(
        const Column(
          children: [
            GlassListRowMark.delete(),
            GlassListRowMark.insert(),
            GlassListRowMark.reorder(color: GlassColors.tertiaryLabel),
          ],
        ),
      ),
    );
    final alone = tester
        .widgetList<GlassListRowMark>(find.byType(GlassListRowMark))
        .toList();
    expect(alone, hasLength(3));
    final marks = find.byType(GlassListRowMark);
    expect(_painterOf(tester, marks.at(0)).runtimeType, delete.runtimeType);
    expect(_painterOf(tester, marks.at(1)).runtimeType, insert.runtimeType);
    expect(_painterOf(tester, marks.at(2)).runtimeType, grip.runtimeType);
    expect(
      tester.renderObject(
        find
            .descendant(of: marks.at(0), matching: find.byType(CustomPaint))
            .first,
      ),
      deleteMatcher,
    );
    expect(
      tester.renderObject(
        find
            .descendant(of: marks.at(1), matching: find.byType(CustomPaint))
            .first,
      ),
      insertMatcher,
    );
  });

  testWidgets('a selecting row draws the selection circle with the public '
      'mark: a ring, then a tinted disc with a checkmark', (tester) async {
    await tester.pumpWidget(
      listHost(
        GlassListEditing(
          editing: true,
          selection: GlassListSelectionController({'Picked'}),
          child: const GlassListSection(
            children: [
              GlassListRow(title: Text('Open'), id: 'Open'),
              GlassListRow(title: Text('Picked'), id: 'Picked'),
            ],
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final open = tester.widget<GlassListRowMark>(_marksIn('Open').first);
    final picked = tester.widget<GlassListRowMark>(_marksIn('Picked').first);
    expect(open.selected, isFalse);
    expect(picked.selected, isTrue);
    final context = tester.element(find.byType(GlassListSection));
    expect(
      tester.renderObject(
        find
            .descendant(
              of: _marksIn('Picked').first,
              matching: find.byType(CustomPaint),
            )
            .first,
      ),
      paints
        ..circle(radius: 11, color: GlassTheme.tintOf(context))
        ..path(color: const Color(0xFFFFFFFF)),
    );
    expect(
      tester.renderObject(
        find
            .descendant(
              of: _marksIn('Open').first,
              matching: find.byType(CustomPaint),
            )
            .first,
      ),
      paints..circle(
        radius: 11 - 0.665,
        style: PaintingStyle.stroke,
      ),
    );
  });

  testWidgets('an outline row turns the public mark it draws as it expands', (
    tester,
  ) async {
    Widget list({required bool expanded}) => listHost(
      GlassListSection(
        children: [
          GlassListRow(
            title: const Text('Folder'),
            expanded: expanded,
            accessories: [
              GlassListAccessory.outlineDisclosure(onPressed: () {}),
            ],
          ),
        ],
      ),
    );
    await tester.pumpWidget(list(expanded: false));
    final mark = tester.widget<GlassListRowMark>(_marksIn('Folder').first);
    expect(mark.turn!.value, 0);
    await tester.pumpWidget(list(expanded: true));
    await tester.settleMotion();
    expect(
      tester.widget<GlassListRowMark>(_marksIn('Folder').first).turn!.value,
      moreOrLessEquals(1, epsilon: 1e-3),
    );
  });
}
