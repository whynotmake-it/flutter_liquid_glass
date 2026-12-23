import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/list_host.dart';

final _marks = find.byWidgetPredicate(
  (widget) => '${widget.runtimeType}' == '_EditMark',
);

Rect _markBox(WidgetTester tester, int index) => tester.getRect(
  find
      .descendant(of: _marks.at(index), matching: find.byType(CustomPaint))
      .last,
);

void main() {
  for (final (layout, inset) in [
    (GlassListLayout.insetGrouped, 20.0),
    (GlassListLayout.grouped, 16.0),
    (GlassListLayout.plain, 16.0),
  ]) {
    testWidgets('editing in a ${layout.name} list puts the text at 60, the '
        'control 19.17 in and the separator from the text to $inset before '
        'the end, and hides the accessories', (tester) async {
      await tester.pumpWidget(
        listHost(
          GlassListEditing(
            editing: true,
            child: GlassListSection(
              layout: layout,
              children: [
                GlassListRow(
                  title: const Text('One'),
                  accessories: [
                    const GlassListAccessory.custom(
                      SizedBox(key: Key('switch'), width: 51),
                    ),
                    const GlassListAccessory.disclosureIndicator(),
                    GlassListAccessory.delete(onPressed: () {}),
                  ],
                ),
                GlassListRow(
                  title: const Text('Two'),
                  accessories: [GlassListAccessory.delete(onPressed: () {})],
                ),
              ],
            ),
          ),
        ),
      );
      final row = tester.getRect(find.byType(GlassListRow).first);
      expect(tester.getTopLeft(find.text('One')).dx - row.left, 60);
      final box = _markBox(tester, 0);
      expect(box.left - row.left, moreOrLessEquals(19.17));
      expect(box.width, moreOrLessEquals(25.67));
      expect(box.height, moreOrLessEquals(25.67));
      expect(box.center.dy, moreOrLessEquals(row.center.dy));
      expect(find.byKey(const Key('switch')), findsNothing);
      expect(
        find.byType(GlassListRow).first,
        paints..something((method, arguments) {
          if (method != #drawRect) return false;
          final rect = arguments[0] as Rect;
          return rect.height == 1 &&
              rect.left == 60 &&
              rect.right == row.width - inset;
        }),
      );
    });
  }

  testWidgets('a symbol moves the text 40 further past the control', (
    tester,
  ) async {
    await tester.pumpWidget(
      listHost(
        GlassListEditing(
          editing: true,
          child: GlassListSection(
            children: [
              GlassListRow(
                leading: const Icon(IconData(0x41)),
                title: const Text('One'),
                accessories: [GlassListAccessory.delete(onPressed: () {})],
              ),
            ],
          ),
        ),
      ),
    );
    final row = tester.getRect(find.byType(GlassListRow));
    expect(tester.getTopLeft(find.text('One')).dx - row.left, 100);
  });

  testWidgets('the minus reveals the Delete action, whose tap deletes; the '
      'row takes no press while editing', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      listHost(
        GlassListEditing(
          editing: true,
          child: GlassListSection(
            children: [
              GlassListRow(
                title: const Text('One'),
                onPressed: () => log.add('pressed'),
                accessories: [
                  GlassListAccessory.delete(
                    onPressed: () => log.add('deleted'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('One'));
    await tester.settleMotion();
    expect(log, isEmpty);
    expect(find.text('Delete'), findsNothing);
    await tester.tapAt(_markBox(tester, 0).center);
    await tester.settleMotion();
    expect(find.text('Delete'), findsOneWidget);
    final row = tester.getRect(find.byType(GlassListRow));
    expect(tester.getRect(find.text('Delete')).right, lessThan(row.right));
    await tester.tap(find.text('Delete'));
    await tester.settleMotion();
    expect(log, ['deleted']);
  });

  testWidgets('the plus inserts; out of editing the row presses as before', (
    tester,
  ) async {
    final log = <String>[];
    Widget list({required bool editing}) => listHost(
      GlassListEditing(
        editing: editing,
        child: GlassListSection(
          children: [
            GlassListRow(
              title: const Text('One'),
              onPressed: () => log.add('pressed'),
              accessories: [
                GlassListAccessory.insert(onPressed: () => log.add('inserted')),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(list(editing: true));
    await tester.tapAt(_markBox(tester, 0).center);
    await tester.settleMotion();
    expect(log, ['inserted']);
    await tester.pumpWidget(list(editing: false));
    await tester.settleMotion();
    expect(_marks, findsNothing);
    final row = tester.getRect(find.byType(GlassListRow));
    expect(tester.getTopLeft(find.text('One')).dx - row.left, 20);
    await tester.tap(find.text('One'));
    await tester.settleMotion();
    expect(log, ['inserted', 'pressed']);
  });

  testWidgets('the controls read as Delete and Insert buttons', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      listHost(
        GlassListEditing(
          editing: true,
          child: GlassListSection(
            children: [
              GlassListRow(
                title: const Text('One'),
                accessories: [GlassListAccessory.delete(onPressed: () {})],
              ),
              GlassListRow(
                title: const Text('Two'),
                accessories: [GlassListAccessory.insert(onPressed: () {})],
              ),
            ],
          ),
        ),
      ),
    );
    for (final label in ['Delete', 'Insert']) {
      final data = tester
          .getSemantics(find.bySemanticsLabel(label))
          .getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
    }
    semantics.dispose();
  });

  testWidgets('selecting editing toggles a row by its value on a tap, one '
      'selection across sections, and fills a selected row', (tester) async {
    final selection = GlassListSelectionController<Object>({'b'});
    addTearDown(selection.dispose);
    Widget list() => listHost(
      StatefulBuilder(
        builder: (context, setState) => GlassListEditing(
          editing: true,
          selection: selection,
          child: Column(
            children: [
              GlassListSection(
                children: [
                  GlassListRow(
                    title: const Text('A'),
                    id: 'a',
                    accessories: [GlassListAccessory.delete(onPressed: () {})],
                  ),
                  const GlassListRow(title: Text('B'), id: 'b'),
                ],
              ),
              const GlassListSection(
                children: [GlassListRow(title: Text('C'), id: 'c')],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(list());
    expect(_marks, findsNWidgets(3));
    final row = tester.getRect(find.byType(GlassListRow).first);
    expect(tester.getTopLeft(find.text('A')).dx - row.left, 60);
    expect(
      find.byType(GlassListRow).at(1),
      paints..path(color: const Color(0xFFD1D1D6)),
    );
    expect(
      find.byType(GlassListRow).first,
      isNot(paints..path(color: const Color(0xFFD1D1D6))),
    );
    await tester.tap(find.text('A'));
    await tester.settleMotion();
    await tester.tap(find.text('C'));
    await tester.settleMotion();
    expect(selection.value, {'a', 'b', 'c'});
    await tester.tap(find.text('B'));
    await tester.settleMotion();
    expect(selection.value, {'a', 'c'});
    expect(find.bySemanticsLabel('Delete'), findsNothing);
  });

  testWidgets('a row without a value or an edit callback keeps its own '
      'layout in editing', (tester) async {
    await tester.pumpWidget(
      listHost(
        const GlassListEditing(
          editing: true,
          child: GlassListSection(children: [GlassListRow(title: Text('One'))]),
        ),
      ),
    );
    expect(_marks, findsNothing);
    final row = tester.getRect(find.byType(GlassListRow));
    expect(tester.getTopLeft(find.text('One')).dx - row.left, 20);
  });

  testWidgets('going into editing moves the text to 60 on the table spring, '
      'critically damped at 0.3, with the control sliding and fading in; '
      'coming out moves it all back', (tester) async {
    Widget list({required bool editing}) => listHost(
      GlassListEditing(
        editing: editing,
        child: GlassListSection(
          children: [
            GlassListRow(
              title: const Text('One'),
              accessories: [GlassListAccessory.delete(onPressed: () {})],
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(list(editing: false));
    final row = tester.getRect(find.byType(GlassListRow));
    double text() => tester.getTopLeft(find.text('One')).dx - row.left;
    expect(text(), 20);
    await tester.pumpWidget(list(editing: true));
    final start = tester.binding.clock.now();
    await tester.pumpMotionFrames(6);
    final t = tester.binding.clock.now().difference(start).inMicroseconds / 1e6;
    const omega = 2 * math.pi / 0.3;
    final p = 1 - (1 + omega * t) * math.exp(-omega * t);
    expect(text(), moreOrLessEquals(20 + 40 * p, epsilon: 1.5));
    expect(_marks, findsOneWidget);
    expect(_markBox(tester, 0).left - row.left, lessThan(19.17));
    await tester.settleMotion();
    expect(text(), moreOrLessEquals(60));
    expect(_markBox(tester, 0).left - row.left, moreOrLessEquals(19.17));
    await tester.pumpWidget(list(editing: false));
    await tester.pumpMotionFrames(6);
    expect(text(), greaterThan(21));
    expect(text(), lessThan(59));
    expect(_marks, findsOneWidget);
    await tester.settleMotion();
    expect(text(), moreOrLessEquals(20));
    expect(_marks, findsNothing);
  });

  testWidgets('a sliver row deleted in a withSpring is read by no one while '
      'it leaves, without moving to another render parent, and is gone once '
      'it rests', (tester) async {
    final semantics = tester.ensureSemantics();
    final rows = ValueNotifier(['One', 'Two', 'Three']);
    addTearDown(rows.dispose);
    await tester.pumpWidget(
      listHost(
        CustomScrollView(
          slivers: [
            GlassListEditing(
              editing: true,
              child: ValueListenableBuilder(
                valueListenable: rows,
                builder: (context, ids, _) => GlassSliverListSection(
                  ids: ids,
                  itemCount: ids.length,
                  itemBuilder: (context, i) => GlassListRow(
                    title: Text(ids[i]),
                    accessories: [
                      GlassListAccessory.delete(
                        onPressed: () => withSpring(
                          Spring.smooth,
                          () => rows.value = [...ids]..removeAt(i),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.settleMotion();
    _expectRead(tester, indexes: [0, 1, 2], labels: ['One', 'Two', 'Three']);
    final two = _probeOf(tester, 'Two');
    final twoParent = two.parent!;
    expect(twoParent.toStringShallow(), contains('index: 1'));

    await tester.tapAt(_markBox(tester, 1).center);
    await tester.settleMotion();
    await tester.tap(find.text('Delete'));
    await tester.pumpMotionFrames(6);
    expect(find.text('Two'), findsOneWidget);
    expect(_probeOf(tester, 'Two'), same(two));
    expect(two.parent, same(twoParent));
    expect(twoParent.toStringShallow(), contains('index: leaving'));
    _expectRead(tester, indexes: [0, 1], labels: ['One', 'Three']);

    await tester.settleMotion();
    expect(find.text('Two'), findsNothing);
    _expectRead(tester, indexes: [0, 1], labels: ['One', 'Three']);

    final three = _probeOf(tester, 'Three');
    final threeParent = three.parent;
    rows.value = ['Three'];
    await tester.settleMotion();
    expect(_probeOf(tester, 'Three'), same(three));
    expect(three.parent, same(threeParent));
    _expectRead(tester, indexes: [0], labels: ['Three']);
    semantics.dispose();
  });

  testWidgets('a row that deletes keeps its content as editing starts and '
      'ends', (tester) async {
    var made = 0;
    Widget app({required bool editing}) => listHost(
      GlassListEditing(
        editing: editing,
        child: GlassListSection(
          children: [
            GlassListRow(
              title: _Content(onMade: () => made++),
              accessories: [GlassListAccessory.delete(onPressed: () {})],
            ),
          ],
        ),
      ),
    );
    for (final editing in [false, true, false]) {
      await tester.pumpWidget(app(editing: editing));
      await tester.settleMotion();
    }
    expect(made, 1);
  });
}

RenderObject _probeOf(WidgetTester tester, String title) {
  RenderObject? node = tester.renderObject(find.text(title));
  while (node != null && '${node.runtimeType}' != '_RenderProbe') {
    node = node.parent;
  }
  return node!;
}

// The indexes the list's semantics give its rows, and the row titles read,
// in the semantics tree's order.
void _expectRead(
  WidgetTester tester, {
  required List<int> indexes,
  required List<String> labels,
}) {
  final readIndexes = <int>[];
  final readLabels = <String>[];
  void visit(SemanticsNode node) {
    if (node.indexInParent case final index?) readIndexes.add(index);
    for (final title in ['One', 'Two', 'Three']) {
      if (node.label.contains(title)) readLabels.add(title);
    }
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  expect(readIndexes, indexes);
  expect(readLabels, labels);
}

class const _Content({required final VoidCallback onMade})
    extends StatefulWidget {
  @override
  State<_Content> createState() => _ContentState();
}

class _ContentState() extends State<_Content> {
  @override
  void initState() {
    super.initState();
    widget.onMade();
  }

  @override
  Widget build(BuildContext context) => const Text('One');
}
