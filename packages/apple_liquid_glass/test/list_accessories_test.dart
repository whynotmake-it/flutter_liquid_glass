import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/list_host.dart';

Iterable<Rect> _paints(WidgetTester tester, int row) => tester
    .widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(GlassListRow).at(row),
        matching: find.byType(CustomPaint),
      ),
    )
    .where((paint) => paint.painter != null)
    .map((paint) => tester.getRect(find.byWidget(paint)));

final _editMarks = find.byWidgetPredicate(
  (widget) => '${widget.runtimeType}' == '_EditMark',
);

void main() {
  testWidgets('a checkmark and a chevron stand side by side, 8 apart, the '
      'chevron 20 from the end', (tester) async {
    await tester.pumpWidget(
      listHost(
        const GlassListSection(
          children: [
            GlassListRow(
              title: Text('Both'),
              accessories: [
                GlassListAccessory.checkmark(),
                GlassListAccessory.disclosureIndicator(),
              ],
            ),
          ],
        ),
      ),
    );
    final card = tester.getRect(find.byType(GlassListRow));
    final [check, chevron] = _paints(tester, 0).toList();
    expect(check.size, const Size(19, 17.33));
    expect(chevron.width, closeTo(10.33, 1e-9));
    expect(card.right - chevron.right, closeTo(20, 1e-9));
    expect(chevron.left - check.right, closeTo(8, 1e-9));
  });

  testWidgets('the info button before a chevron centres 8 before it, and '
      'its tap calls the accessory', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      listHost(
        GlassListSection(
          children: [
            GlassListRow(
              title: const Text('Info'),
              onPressed: () => log.add('row'),
              accessories: [
                GlassListAccessory.detail(onPressed: () => log.add('info')),
                const GlassListAccessory.disclosureIndicator(),
              ],
            ),
          ],
        ),
      ),
    );
    final card = tester.getRect(find.byType(GlassListRow));
    final paints = _paints(tester, 0).toList();
    final chevron = paints.singleWhere((rect) => rect.height == 14);
    final info = paints.singleWhere((rect) => rect.width > 20);
    expect(card.right - chevron.right, closeTo(20, 1e-9));
    expect(chevron.left - info.right, closeTo(8, 1e-9));
    await tester.tapAt(info.center);
    await tester.settleMotion();
    expect(log, ['info']);
  });

  testWidgets("the info button takes the accessory's focus node and writes "
      'its states controller', (tester) async {
    final focus = FocusNode(debugLabel: 'Info');
    addTearDown(focus.dispose);
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    await tester.pumpWidget(
      listHost(
        GlassListSection(
          children: [
            GlassListRow(
              title: const Text('Info'),
              onPressed: () {},
              accessories: [
                GlassListAccessory.detail(
                  onPressed: () {},
                  statesController: states,
                  focusNode: focus,
                ),
              ],
            ),
          ],
        ),
      ),
    );
    expect(states.value, isEmpty);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(-100, -100));
    await mouse.moveTo(tester.getCenter(find.bySemanticsLabel('More info')));
    await tester.pump();
    expect(states.value, {WidgetState.hovered});
    await mouse.moveTo(const Offset(-100, -100));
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

  for (final insert in [false, true]) {
    testWidgets('the ${insert ? 'insert' : 'delete'} disc takes the '
        "accessory's focus node and writes its states controller", (
      tester,
    ) async {
      final focus = FocusNode(debugLabel: 'Edit');
      addTearDown(focus.dispose);
      final states = WidgetStatesController();
      addTearDown(states.dispose);
      await tester.pumpWidget(
        listHost(
          GlassListEditing(
            editing: true,
            child: GlassListSection(
              children: [
                GlassListRow(
                  title: const Text('Row'),
                  accessories: [
                    if (insert)
                      GlassListAccessory.insert(
                        onPressed: () {},
                        statesController: states,
                        focusNode: focus,
                      )
                    else
                      GlassListAccessory.delete(
                        onPressed: () {},
                        statesController: states,
                        focusNode: focus,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.settleMotion();
      expect(states.value, isEmpty);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: const Offset(-100, -100));
      await mouse.moveTo(
        tester.getCenter(find.bySemanticsLabel(insert ? 'Insert' : 'Delete')),
      );
      await tester.pump();
      expect(states.value, {WidgetState.hovered});
      await mouse.moveTo(const Offset(-100, -100));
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

  testWidgets("an app's widget before a chevron keeps the places a trailing "
      'widget had (guard)', (tester) async {
    await tester.pumpWidget(
      listHost(
        const GlassListSection(
          children: [
            GlassListRow(
              title: Text('Value'),
              accessories: [
                GlassListAccessory.custom(
                  SizedBox(key: Key('value'), width: 30, height: 20),
                ),
                GlassListAccessory.disclosureIndicator(),
              ],
            ),
          ],
        ),
      ),
    );
    final card = tester.getRect(find.byType(GlassListRow));
    final chevron = _paints(tester, 0).last;
    final value = tester.getRect(find.byKey(const Key('value')));
    expect(card.right - chevron.right, closeTo(20, 1e-9));
    expect(chevron.left - value.right, closeTo(8, 1e-9));
  });

  testWidgets('an accessory shown when editing shows only while the row '
      'edits, and one shown always stays', (tester) async {
    Widget list({required bool editing}) => listHost(
      GlassListEditing(
        editing: editing,
        child: GlassListSection(
          children: [
            GlassListRow(
              title: const Text('Row'),
              accessories: [
                const GlassListAccessory.custom(
                  Text('Editing'),
                  displayed: GlassListAccessoryDisplay.whenEditing,
                ),
                const GlassListAccessory.custom(
                  Text('Always'),
                  displayed: GlassListAccessoryDisplay.always,
                ),
                GlassListAccessory.delete(onPressed: () {}),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(list(editing: false));
    expect(find.text('Editing'), findsNothing);
    expect(find.text('Always'), findsOneWidget);
    await tester.pumpWidget(list(editing: true));
    await tester.settleMotion();
    expect(find.text('Editing'), findsOneWidget);
    expect(find.text('Always'), findsOneWidget);
  });

  testWidgets('in an editing list a chevron row with no edit control keeps '
      "its chevron, and a deleting row drops its chevron and the app's "
      'widget', (tester) async {
    await tester.pumpWidget(
      listHost(
        GlassListEditing(
          editing: true,
          child: GlassListSection(
            children: [
              const GlassListRow(
                title: Text('Plain'),
                accessories: [GlassListAccessory.disclosureIndicator()],
              ),
              GlassListRow(
                title: const Text('Deletes'),
                accessories: [
                  const GlassListAccessory.custom(Text('Value')),
                  const GlassListAccessory.disclosureIndicator(),
                  GlassListAccessory.delete(onPressed: () {}),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final card = tester.getRect(find.byType(GlassListRow).first);
    expect(card.right - _paints(tester, 0).last.right, closeTo(20, 1e-9));
    expect(find.text('Value'), findsNothing);
    expect(
      _paints(tester, 1).where((rect) => rect.width < 11 && rect.height == 14),
      isEmpty,
    );
  });

  testWidgets("a delete whose confirm answers false keeps the row and calls "
      'nothing', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      listHost(
        GlassListEditing(
          editing: true,
          child: GlassListSection(
            children: [
              GlassListRow(
                title: const Text('One'),
                accessories: [
                  GlassListAccessory.delete(
                    onPressed: () => log.add('deleted'),
                    confirm: () async {
                      log.add('asked');
                      return false;
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tapAt(
      tester
          .getRect(
            find
                .descendant(of: _editMarks, matching: find.byType(CustomPaint))
                .last,
          )
          .center,
    );
    await tester.settleMotion();
    await tester.tap(find.text('Delete'));
    await tester.settleMotion();
    expect(log, ['asked']);
    expect(find.text('One'), findsOneWidget);
  });

  testWidgets('a row that deletes and inserts asserts', (tester) async {
    await tester.pumpWidget(
      listHost(
        GlassListSection(
          children: [
            GlassListRow(
              title: const Text('Both'),
              accessories: [
                GlassListAccessory.delete(onPressed: () {}),
                GlassListAccessory.insert(onPressed: () {}),
              ],
            ),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isA<AssertionError>());
  });
}
