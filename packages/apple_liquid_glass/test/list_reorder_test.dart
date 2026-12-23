import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/windows.dart';

class const _List({
  final bool editing = true,
  final bool reorders = true,
  final bool grips = true,
  final int count = 4,
  final bool deletes = false,
  final bool menus = false,
  final bool box = false,
}) extends StatefulWidget {
  @override
  State<_List> createState() => _ListState();
}

class _ListState() extends State<_List> {
  late List<String> ids = widget.count == 4
      ? ['One', 'Two', 'Three', 'Four']
      : [for (var i = 0; i < widget.count; i++) 'Row $i'];
  final List<(int, int)> moves = [];
  final List<String> deleted = [];

  void reorder(int from, int to) {
    moves.add((from, to));
    setState(() => ids.insert(to, ids.removeAt(from)));
  }

  @override
  Widget build(BuildContext context) {
    Widget row(BuildContext context, int i) => GlassListRow(
      key: ValueKey(ids[i]),
      title: Text(ids[i]),
      detail: const Text('94'),
      id: ids[i],
      accessories: [
        if (widget.deletes)
          GlassListAccessory.delete(onPressed: () => deleted.add(ids[i])),
        GlassListAccessory.reorder(hidden: !widget.grips),
      ],
    );
    Widget list = GlassListEditing(
      editing: widget.editing,
      child: widget.box
          ? ListView(
              children: [
                GlassListSection(
                  ids: ids,
                  onReorderItem: widget.reorders ? reorder : null,
                  children: [
                    for (var i = 0; i < ids.length; i++) row(context, i),
                  ],
                ),
              ],
            )
          : CustomScrollView(
              slivers: [
                GlassSliverListSection(
                  ids: ids,
                  itemCount: ids.length,
                  onReorderItem: widget.reorders ? reorder : null,
                  itemBuilder: row,
                ),
              ],
            ),
    );
    if (widget.menus) {
      list = GlassListContextMenu(
        menuBuilder: (context, values) => [
          GlassMenuItem(title: 'Water', onPressed: () {}),
        ],
        child: list,
      );
    }
    return WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, _) => MediaQuery(
        data: MediaQuery.of(context).copyWith(size: const Size(402, 874)),
        child: GlassTestScope(child: list),
      ),
    );
  }
}

Finder _row(String id) => find.byKey(ValueKey(id));

Finder _grip(String id) =>
    find.descendant(of: _row(id), matching: find.byType(RawGlassReorderHandle));

Finder _shadowOf(String id) => find
    .ancestor(
      of: _row(id),
      matching: find.byWidgetPredicate(
        (widget) => '${widget.runtimeType}' == '_LiftShadow',
      ),
    )
    .first;

PaintPattern get _lifted => paints
  ..something(
    (method, arguments) =>
        method == #drawPath && (arguments[1] as Paint).maskFilter != null,
  );

void main() {
  testWidgets('in editing each row shows the grip 27 wide, its end 20 from '
      "the card's edge, and its value ends 8 before it", (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List());
    final row = tester.getRect(_row('One'));
    final grip = tester.getRect(_grip('One'));
    expect(grip.right, row.right);
    expect(grip.width, 47);
    expect(row.right - tester.getRect(find.text('94').first).right, 55);
    final glyph = tester.getRect(
      find.descendant(of: _grip('One'), matching: find.byType(CustomPaint)),
    );
    expect(glyph.left, grip.left);
    expect(glyph.size, const Size(27, 15));
    expect(glyph.center.dy, row.center.dy);
    expect(tester.getTopLeft(find.text('One')).dx - row.left, 20);
  });

  testWidgets('no grip out of editing, without onReorderItem, or on a row '
      'that hides it', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List(editing: false));
    expect(find.byType(RawGlassReorderHandle), findsNothing);
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List(reorders: false));
    expect(find.byType(RawGlassReorderHandle), findsNothing);
    expect(tester.getRect(find.text('94').first).right, 386 - 20);
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List(grips: false));
    expect(find.byType(RawGlassReorderHandle), findsNothing);
  });

  testWidgets('a touch on the grip lifts the row at once; it follows the '
      'finger, and a row gives way on the table spring once the held '
      "row's center passes the edge it will stand on", (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List());
    final one = tester.getRect(_row('One'));
    final two = tester.getRect(_row('Two'));
    final finger = await tester.startGesture(tester.getCenter(_grip('One')));
    await tester.pump();
    expect(_shadowOf('One'), _lifted);
    await finger.moveBy(const Offset(0, 20));
    await tester.pump(glassPumpStep);
    expect(tester.getRect(_row('One')).top, one.top + 20);
    await tester.pumpMotionFrames(3);
    expect(tester.getRect(_row('Two')).top, two.top);
    await finger.moveBy(const Offset(0, 8));
    await tester.pump(glassPumpStep);
    expect(tester.getRect(_row('One')).top, one.top + 28);
    final start = tester.binding.clock.now();
    await tester.pumpMotionFrames(6);
    final t = tester.binding.clock.now().difference(start).inMicroseconds / 1e6;
    const omega = 2 * math.pi / 0.3;
    final expected =
        one.top + one.height * (1 + omega * t) * math.exp(-omega * t);
    expect(
      tester.getRect(_row('Two')).top,
      moreOrLessEquals(expected, epsilon: 2.5),
    );
    await tester.pumpMotionFrames(40);
    expect(tester.getRect(_row('Two')).top, one.top);
    expect(tester.getRect(_row('One')).top, one.top + 28);
    await finger.up();
    await tester.settleMotion();
    final state = tester.state<_ListState>(find.byType(_List));
    expect(state.moves, [(0, 1)]);
    expect(state.ids, ['Two', 'One', 'Three', 'Four']);
    expect(tester.getRect(_row('One')).top, one.top + two.height);
    expect(_shadowOf('One'), isNot(_lifted));
  });

  testWidgets('a box section with ids reorders as the sliver section does: '
      'the held row follows the finger, the row it passes gives way, and '
      'the drop reports the move', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List(box: true));
    final one = tester.getRect(_row('One'));
    final two = tester.getRect(_row('Two'));
    final finger = await tester.startGesture(tester.getCenter(_grip('One')));
    await tester.pump();
    expect(_shadowOf('One'), _lifted);
    await finger.moveBy(const Offset(0, 28));
    await tester.pump(glassPumpStep);
    expect(tester.getRect(_row('One')).top, one.top + 28);
    await tester.pumpMotionFrames(40);
    expect(tester.getRect(_row('Two')).top, one.top);
    await finger.up();
    await tester.settleMotion();
    final state = tester.state<_ListState>(find.byType(_List));
    expect(state.moves, [(0, 1)]);
    expect(state.ids, ['Two', 'One', 'Three', 'Four']);
    expect(tester.getRect(_row('One')).top, one.top + two.height);
    expect(_shadowOf('One'), isNot(_lifted));
  });

  testWidgets('a dropped row lands on a critically damped spring of 0.0085 s '
      'a point, its shadow falling with it', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List());
    final one = tester.getRect(_row('One'));
    final finger = await tester.startGesture(tester.getCenter(_grip('One')));
    await tester.pump();
    await finger.moveBy(const Offset(0, 20));
    await tester.pump(glassPumpStep);
    await finger.up();
    await tester.pump();
    final start = tester.binding.clock.now();
    await tester.pumpMotionFrames(4);
    final t = tester.binding.clock.now().difference(start).inMicroseconds / 1e6;
    const omega = 2 * math.pi / (20 * 0.0085);
    final expected = one.top + 20 * (1 + omega * t) * math.exp(-omega * t);
    expect(
      tester.getRect(_row('One')).top,
      moreOrLessEquals(expected, epsilon: 1.5),
    );
    expect(
      tester.state<_ListState>(find.byType(_List)).moves,
      isEmpty,
    );
    await tester.pumpMotionFrames(30);
    expect(tester.getRect(_row('One')).top, one.top);
    expect(_shadowOf('One'), isNot(_lifted));
  });

  testWidgets('dragged down and back up past the same edge the row keeps '
      'its place and nothing is reordered', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List());
    final two = tester.getRect(_row('Two'));
    final finger = await tester.startGesture(tester.getCenter(_grip('Two')));
    await tester.pump();
    await finger.moveBy(const Offset(0, 40));
    await tester.pumpMotionFrames(30);
    expect(tester.getRect(_row('Three')).top, two.top);
    await finger.moveBy(const Offset(0, -80));
    await tester.pumpMotionFrames(30);
    expect(tester.getRect(_row('One')).top, two.top);
    await finger.moveBy(const Offset(0, 40));
    await tester.pumpMotionFrames(30);
    await finger.up();
    await tester.settleMotion();
    final state = tester.state<_ListState>(find.byType(_List));
    expect(state.moves, isEmpty);
    expect(tester.getRect(_row('Two')).top, two.top);
  });

  testWidgets('a row held at an end of the list scrolls it and stays under '
      'the finger, then lands where it was taken', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List(count: 40));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    final height = tester.getRect(_row('Row 1')).height;
    final from = tester.getCenter(_grip('Row 1'));
    final finger = await tester.startGesture(from);
    await tester.pump();
    final view = tester.getRect(find.byType(Scrollable));
    await finger.moveBy(Offset(0, view.bottom - 60 - from.dy));
    await tester.pumpMotionFrames(60);
    expect(scroll.position.pixels, 0);

    await finger.moveBy(const Offset(0, 50));
    await tester.pumpMotionFrames(60);
    final scrolled = scroll.position.pixels;
    expect(scrolled, greaterThan(200));
    expect(
      tester.getRect(_row('Row 1')).center.dy,
      closeTo(view.bottom - 10, 1),
    );

    await finger.moveBy(const Offset(0, -200));
    await tester.pumpMotionFrames(30);
    final still = scroll.position.pixels;
    await tester.pumpMotionFrames(30);
    expect(scroll.position.pixels, still);
    expect(
      tester.getRect(_row('Row 1')).center.dy,
      closeTo(view.bottom - 210, 1),
    );
    await finger.up();
    await tester.settleMotion();
    final (_, to) = tester.state<_ListState>(find.byType(_List)).moves.single;
    expect(to, closeTo(1 + (still + view.bottom - 210 - from.dy) / height, 1));

    final top = await tester.startGesture(
      tester.getCenter(_grip('Row 1')),
    );
    await tester.pump();
    await top.moveTo(Offset(from.dx, view.top + 10));
    await tester.pumpMotionFrames(120);
    expect(scroll.position.pixels, lessThan(still));
    await top.up();
    await tester.settleMotion();
  });

  testWidgets('a held row scrolls the list where a bar begins, not under it', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    tester.view.padding = FakeViewPadding(
      bottom: 80 * tester.view.devicePixelRatio,
    );
    await tester.pumpWidget(const _List(count: 40, box: true));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    final height = tester.getRect(_row('Row 1')).height;
    final edge = tester.getRect(find.byType(Scrollable)).bottom - 80;
    final from = tester.getCenter(_grip('Row 1'));
    final finger = await tester.startGesture(from);
    await tester.pump();
    await finger.moveTo(Offset(from.dx, edge - height / 2 - 2));
    await tester.pumpMotionFrames(30);
    expect(scroll.position.pixels, 0);
    await finger.moveBy(const Offset(0, 12));
    await tester.pumpMotionFrames(30);
    expect(scroll.position.pixels, greaterThan(50));
    await finger.up();
    await tester.settleMotion();
  });

  testWidgets('the grip holds the touch against the scroll around the list', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List());
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    final finger = await tester.startGesture(tester.getCenter(_grip('One')));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(0, -12));
      await tester.pump(glassPumpStep);
    }
    expect(scroll.position.pixels, 0);
    await finger.up();
    await tester.settleMotion();
  });

  testWidgets('leaving editing during a drag puts the rows back without a '
      'call', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List());
    final one = tester.getRect(_row('One'));
    final finger = await tester.startGesture(tester.getCenter(_grip('One')));
    await tester.pump();
    await finger.moveBy(const Offset(0, 60));
    await tester.pumpMotionFrames(30);
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List(editing: false));
    await tester.pumpMotionFrames(40);
    await finger.up();
    await tester.pumpMotionFrames(10);
    expect(tester.state<_ListState>(find.byType(_List)).moves, isEmpty);
    expect(tester.getRect(_row('One')).top, one.top);
    expect(_shadowOf('One'), isNot(_lifted));
  });

  testWidgets('a screen reader reads Reorder on the row, with move up and '
      'move down actions', (tester) async {
    final semantics = tester.ensureSemantics();
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List());
    final node = tester.getSemantics(_row('Two'));
    final data = node.getSemanticsData();
    expect(data.label, contains('Reorder'));
    final labels = {
      for (final id in data.customSemanticsActionIds ?? const <int>[])
        CustomSemanticsAction.getAction(id)!.label,
    };
    expect(labels, {'Move up', 'Move down'});
    final down = data.customSemanticsActionIds!.firstWhere(
      (id) => CustomSemanticsAction.getAction(id)!.label == 'Move down',
    );
    node.owner!.performAction(
      node.id,
      SemanticsAction.customAction,
      down,
    );
    await tester.pumpMotionFrames(40);
    expect(tester.state<_ListState>(find.byType(_List)).moves, [(1, 2)]);
    semantics.dispose();
  });

  test('a row gives way when the held center passes the edge the two will '
      'share after the swap, not the middle of the taller one', () {
    const heights = <double?>[53, 69.33, 53, 53];
    ListReorderPlacement at(double center) => ListReorder.place(
      heights.length,
      (i) => heights[i],
      at: 0,
      slotTop: 206,
      center: center,
    );
    expect(at(275).at, 0);
    expect(at(275.4).at, 1);
    expect(at(275.4).slotTop, moreOrLessEquals(275.33));
    expect(at(328.2).at, 1);
    expect(at(328.4).at, 2);
    expect(at(328.4).slotTop, moreOrLessEquals(328.33));
    ListReorderPlacement up(double center) => ListReorder.place(
      heights.length,
      (i) => heights[i],
      at: 2,
      slotTop: 328.33,
      center: center,
    );
    expect(up(328.4).at, 2);
    expect(up(328.33 - 69.33 + 53 - 0.1).at, 1);
    expect(up(328.33 - 69.33 + 53 + 0.1).at, 2);
  });

  testWidgets('in a long lazy list a held row asks nothing of the rows out '
      'of view', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List(count: 100));
    final finger = await tester.startGesture(tester.getCenter(_grip('Row 3')));
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(const Offset(0, 12));
      await tester.pump(glassPumpStep);
    }
    await finger.up();
    await tester.settleMotion();
    expect(tester.state<_ListState>(find.byType(_List)).moves, [(3, 6)]);
  });

  testWidgets('a grip inside a row that deletes drags with sideways drift '
      'and leaves the Delete strip shut', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List(deletes: true));
    final finger = await tester.startGesture(tester.getCenter(_grip('One')));
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await finger.moveBy(const Offset(-6, 8));
      await tester.pump(glassPumpStep);
    }
    await finger.up();
    await tester.settleMotion();
    final state = tester.state<_ListState>(find.byType(_List));
    expect(state.moves, [(0, 1)]);
    expect(find.text('Delete'), findsNothing);
    expect(state.deleted, isEmpty);
  });

  testWidgets('a grip held still under a list context menu neither grows the '
      'row nor opens the menu', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(const _List(menus: true));
    final rest = tester.getRect(_row('Two'));
    final finger = await tester.startGesture(tester.getCenter(_grip('Two')));
    await tester.pumpMotionFrames(70);
    expect(find.text('Water'), findsNothing);
    expect(tester.getRect(_row('Two')).size, rest.size);
    await finger.up();
    await tester.settleMotion();
    expect(find.text('Water'), findsNothing);
    expect(tester.state<_ListState>(find.byType(_List)).moves, isEmpty);
  });
}
