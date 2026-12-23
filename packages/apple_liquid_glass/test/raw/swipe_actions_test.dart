import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/swipe_rows.dart';

Widget _row(String name, List<String> log) => RawGlassSwipeActions(
  trailing: [
    GlassSwipeAction(title: 'A', onPressed: () => log.add('$name action 0')),
    GlassSwipeAction(title: 'B', onPressed: () => log.add('$name action 1')),
  ],
  actionBuilder: (context, details) => SizedBox(
    width: swipeActionWidth,
    child: Text('$name ${details.index}'),
  ),
  child: GestureDetector(
    onTap: () => log.add('$name content'),
    child: SizedBox(
      width: double.infinity,
      height: 44,
      child: Text(name),
    ),
  ),
);

void main() {
  testWidgets('a drag reveals the actions against the trailing edge', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(swipeHost(_row('row', log)));
    expect(find.text('row 0'), findsNothing);

    await swipeRow(tester, 'row', -swipeOpen);
    expect(leftOf(tester, 'row'), closeTo(-swipeStrip, 0.5));
    expect(
      leftOf(tester, 'row 0'),
      closeTo(swipeHostWidth - 10 - swipeActionWidth, 0.5),
    );
    expect(
      leftOf(tester, 'row 1'),
      closeTo(swipeHostWidth - 20 - 2 * swipeActionWidth, 0.5),
    );
    expect(log, isEmpty);
  });

  testWidgets('a row with no actions takes no swipe, focus or action', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    await tester.pumpWidget(
      swipeHost(
        RawGlassSwipeActions(
          trailing: const [],
          statesController: states,
          actionBuilder: (context, details) => const SizedBox(),
          child: const SizedBox(
            width: double.infinity,
            height: 44,
            child: Text('row'),
          ),
        ),
      ),
    );
    await swipeRow(tester, 'row', -swipeOpen);
    expect(leftOf(tester, 'row'), 0);
    expect(states.value, {WidgetState.disabled});
    final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
    final nodes = <SemanticsNode>[];
    void visit(SemanticsNode node) {
      nodes.add(node);
      node.visitChildren((child) {
        visit(child);
        return true;
      });
    }

    visit(owner.rootSemanticsNode!);
    expect(
      nodes.where(
        (node) =>
            node.getSemanticsData().hasAction(SemanticsAction.focus) ||
            node.getSemanticsData().hasAction(SemanticsAction.customAction),
      ),
      isEmpty,
    );
    semantics.dispose();
  });

  testWidgets('a full swipe performs the first action', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(swipeHost(_row('row', log)));
    await swipeRow(tester, 'row', -350);
    expect(log, ['row action 0']);
  });

  testWidgets('crossing into the full swipe commit plays a light impact, '
      'and leaving it a selection tick, as on iOS 27', (tester) async {
    final haptics = MotionHapticRecorder();
    final log = <String>[];
    await tester.pumpWidget(
      MotionHapticScope(player: haptics, child: swipeHost(_row('row', log))),
    );
    final finger = await tester.startGesture(
      tester.getCenter(find.text('row')),
    );
    for (final step in const [-60.0, -60.0, -60.0, -60.0, -60.0, -60.0]) {
      await finger.moveBy(Offset(step, 0));
      await tester.pump(glassPumpStep);
    }
    expect(haptics.played, [MotionHaptic.lightImpact]);
    for (var i = 0; i < 3; i++) {
      await finger.moveBy(const Offset(60, 0));
      await tester.pump(glassPumpStep);
    }
    expect(haptics.played, [
      MotionHaptic.lightImpact,
      MotionHaptic.selection,
    ]);
    await finger.up();
    await tester.settleMotion();
    expect(log, isEmpty);
  });

  testWidgets('a tap on the open row closes it and the content does not '
      'hear it; a tap on an action presses it', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(swipeHost(_row('row', log)));
    await swipeRow(tester, 'row', -swipeOpen);

    await tester.tapAt(const Offset(40, 22));
    await tester.settleMotion();
    expect(leftOf(tester, 'row'), closeTo(0, 0.5));
    expect(log, isEmpty);

    await tester.tap(find.text('row'));
    await tester.settleMotion();
    expect(log, ['row content']);

    log.clear();
    await swipeRow(tester, 'row', -swipeOpen);
    await tester.tap(find.text('row 1'));
    await tester.settleMotion();
    expect(log, ['row action 1']);
    expect(leftOf(tester, 'row'), closeTo(0, 0.5));
  });

  testWidgets('a touch outside the open row closes it as the finger comes '
      'down', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      swipeHost(
        Column(
          children: [
            _row('row', log),
            const SizedBox(height: 44, child: Text('below')),
          ],
        ),
      ),
    );
    await swipeRow(tester, 'row', -swipeOpen);
    expect(leftOf(tester, 'row'), closeTo(-swipeStrip, 0.5));
    final finger = await tester.startGesture(
      tester.getCenter(find.text('below')),
    );
    await tester.settleMotion();
    expect(leftOf(tester, 'row'), closeTo(0, 0.5));
    await finger.up();
    expect(log, isEmpty);
  });

  testWidgets('a row of a group that starts to open closes the open one', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(
      swipeHost(
        SwipeGroup(
          child: Column(children: [_row('first', log), _row('second', log)]),
        ),
      ),
    );
    await swipeRow(tester, 'first', -swipeOpen);
    expect(leftOf(tester, 'first'), closeTo(-swipeStrip, 0.5));

    await swipeRow(tester, 'second', -swipeOpen);
    expect(leftOf(tester, 'second'), closeTo(-swipeStrip, 0.5));
    expect(leftOf(tester, 'first'), closeTo(0, 0.5));
  });

  testWidgets('a scroll closes the open row', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      swipeHost(
        ListView(
          children: [
            _row('row', log),
            for (var i = 0; i < 20; i++)
              SizedBox(height: 44, child: Text('$i')),
          ],
        ),
      ),
    );
    await swipeRow(tester, 'row', -swipeOpen);
    expect(leftOf(tester, 'row'), closeTo(-swipeStrip, 0.5));

    await tester.drag(find.text('3'), const Offset(0, -30));
    await tester.settleMotion();
    expect(leftOf(tester, 'row'), closeTo(0, 0.5));
  });

  testWidgets('right to left, the row swipes the other way and the actions '
      'open on the left', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      swipeHost(_row('row', log), direction: TextDirection.rtl),
    );
    final closed = tester.getTopRight(find.text('row')).dx;
    await swipeRow(tester, 'row', swipeOpen);
    expect(
      tester.getTopRight(find.text('row')).dx,
      closeTo(closed + swipeStrip, 0.5),
    );
    expect(tester.getTopLeft(find.text('row 0')).dx, closeTo(10, 0.5));
    expect(
      tester.getTopLeft(find.text('row 1')).dx,
      closeTo(20 + swipeActionWidth, 0.5),
    );

    await tester.tap(find.text('row 0'));
    await tester.settleMotion();
    expect(log, ['row action 0']);
  });
}
