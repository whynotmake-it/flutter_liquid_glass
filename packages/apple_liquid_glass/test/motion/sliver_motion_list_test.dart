import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/motion/widgets/layout_item.dart'
    show LayoutProbeBox, LayoutProbeHost;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/described.dart';
import 'fixtures/frames.dart';

const _spring = Spring.response(0.4);

class const _List({
  required final List<String> ids,
  final ScrollController? controller,
  final LayoutPlanner planner = const LayoutPlanner.flip(),
  final String? raised,
  final Set<Object> lowered = const {},
  final Axis axis = Axis.vertical,
}) extends StatefulWidget {
  @override
  State<_List> createState() => _ListState();
}

class _ListState() extends State<_List> {
  late List<String> ids = widget.ids;
  final List<String> taps = [];

  void change(List<String> next) => setState(() => ids = next);

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 100,
        height: 100,
        child: CustomScrollView(
          controller: widget.controller,
          scrollDirection: widget.axis,
          slivers: [
            SliverMotionList(
              ids: ids,
              planner: widget.planner,
              raised: widget.raised,
              lowered: widget.lowered,
              itemBuilder: (context, id) => GestureDetector(
                key: ValueKey(id as String),
                behavior: HitTestBehavior.opaque,
                onTap: () => taps.add(id),
                child: Semantics(
                  label: id,
                  child: const SizedBox.square(dimension: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

double _top(WidgetTester tester, String id) =>
    tester.getTopLeft(find.byKey(ValueKey(id))).dy;

int? _alpha(WidgetTester tester, String id) {
  RenderObject? box = tester.renderObject(find.byKey(ValueKey(id)));
  while (box != null) {
    if (box.debugLayer case final MotionTransitionLayer layer) {
      return layer.alpha;
    }
    box = box.parent;
  }
  fail('No MotionTransitionLayer above $id.');
}

MotionTransitionLayer _layer(WidgetTester tester, String id) {
  RenderObject? box = tester.renderObject(find.byKey(ValueKey(id)));
  while (box != null) {
    if (box.debugLayer case final MotionTransitionLayer layer) return layer;
    box = box.parent;
  }
  fail('No MotionTransitionLayer above $id.');
}

int _paintIndex(Layer layer) {
  var index = 0;
  var sibling = layer.parent!.firstChild;
  while (sibling != null) {
    if (identical(sibling, layer)) return index;
    index++;
    sibling = sibling.nextSibling;
  }
  fail('Layer not under its parent.');
}

void main() {
  testWidgets('a delete in view leaves a ghost of no extent where the row '
      'was drawn while the rows after it slide up', (tester) async {
    await tester.pumpWidget(const _List(ids: ['a', 'b', 'c']));
    final list = tester.state<_ListState>(find.byType(_List));
    expect(_top(tester, 'c'), 40);

    withSpring(_spring, () => list.change(['a', 'c']));
    await tester.pump(frame);
    expect(find.byKey(const ValueKey('b')), findsOneWidget);
    expect(_top(tester, 'b'), 20);
    expect(_top(tester, 'c'), 40);

    final tops = <double>[];
    for (var i = 0; i < 6; i++) {
      await tester.pump(frame);
      tops.add(_top(tester, 'c'));
    }
    expect(tops.first, lessThan(40));
    expect(tops.last, lessThan(tops.first));
    expect(tops.last, greaterThan(20));

    await untilRest(tester);
    expect(_top(tester, 'c'), 20);
    expect(find.byKey(const ValueKey('b')), findsNothing);
  });

  testWidgets('an insert in view slides the rows after it down', (
    tester,
  ) async {
    await tester.pumpWidget(const _List(ids: ['a', 'b']));
    final list = tester.state<_ListState>(find.byType(_List));

    withSpring(_spring, () => list.change(['a', 'x', 'b']));
    await tester.pump(frame);
    expect(_top(tester, 'x'), 20);
    expect(_top(tester, 'b'), 20);
    await tester.pump(frame);
    await tester.pump(frame);
    expect(_top(tester, 'b'), greaterThan(20));
    expect(_top(tester, 'b'), lessThan(40));
    await untilRest(tester);
    expect(_top(tester, 'b'), 40);
  });

  testWidgets('a ghost is not hit: the row laid out under it is', (
    tester,
  ) async {
    await tester.pumpWidget(const _List(ids: ['a', 'b', 'c']));
    final list = tester.state<_ListState>(find.byType(_List));
    withSpring(_spring, () => list.change(['a', 'c']));
    await tester.pump(frame);
    await tester.tapAt(const Offset(50, 30));
    expect(list.taps, ['c']);
  });

  testWidgets('a ghost is not read; the rows are read once they rest', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const _List(ids: ['a', 'b', 'c']));
    final list = tester.state<_ListState>(find.byType(_List));
    withSpring(_spring, () => list.change(['a', 'c']));
    await tester.pump(frame);
    expect(find.byKey(const ValueKey('b')), findsOneWidget);
    expect(find.bySemanticsLabel('b'), findsNothing);
    await untilRest(tester);
    expect(find.bySemanticsLabel('a'), findsOneWidget);
    expect(find.bySemanticsLabel('c'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a scroll during a change bends nothing, and rows scrolled out '
      'and back are placed without motion', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _List(
        ids: [for (var i = 0; i < 40; i++) '$i'],
        controller: controller,
      ),
    );
    final list = tester.state<_ListState>(find.byType(_List));
    withSpring(_spring, () => list.change([for (var i = 1; i < 40; i++) '$i']));
    await tester.pump(frame);
    await tester.pump(frame);
    final gap = _top(tester, '2') - _top(tester, '1');
    controller.jumpTo(10);
    await tester.pump(frame);
    expect(_top(tester, '2') - _top(tester, '1'), closeTo(gap, 2));
    await untilRest(tester);

    controller.jumpTo(400);
    await tester.pump(frame);
    controller.jumpTo(0);
    await tester.pump(frame);
    expect(_top(tester, '1'), 0);
    expect(_top(tester, '2'), 20);
  });

  testWidgets('a row scrolled into view shows at once, even under a planner '
      'with a spring of its own', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _List(
        ids: [for (var i = 0; i < 40; i++) '$i'],
        controller: controller,
        planner: const LayoutPlanner.flip(animation: _spring),
      ),
    );
    controller.jumpTo(400);
    await tester.pump(frame);
    expect(_top(tester, '22'), 40);
    expect(_alpha(tester, '22'), isNull);
  });

  testWidgets('a delete out of view moves nothing in view', (tester) async {
    await tester.pumpWidget(_List(ids: [for (var i = 0; i < 40; i++) '$i']));
    final list = tester.state<_ListState>(find.byType(_List));
    withSpring(
      _spring,
      () => list.change([
        for (var i = 0; i < 40; i++)
          if (i != 30) '$i',
      ]),
    );
    await tester.pump(frame);
    await tester.pump(frame);
    expect(_top(tester, '2'), 40);
    expect(_top(tester, '3'), 60);
  });

  testWidgets('a raised row is drawn above the rows after it, where it '
      'stays laid out and hit', (tester) async {
    await tester.pumpWidget(const _List(ids: ['a', 'b', 'c']));
    expect(
      _paintIndex(_layer(tester, 'a')),
      lessThan(_paintIndex(_layer(tester, 'b'))),
    );
    await tester.pumpWidget(const _List(ids: ['a', 'b', 'c'], raised: 'a'));
    expect(
      _paintIndex(_layer(tester, 'a')),
      greaterThan(_paintIndex(_layer(tester, 'c'))),
    );
    expect(_top(tester, 'a'), 0);
    expect(_top(tester, 'b'), 20);
    await tester.tapAt(const Offset(50, 10));
    expect(tester.state<_ListState>(find.byType(_List)).taps, ['a']);
    await tester.pumpWidget(const _List(ids: ['a', 'b', 'c']));
    expect(
      _paintIndex(_layer(tester, 'a')),
      lessThan(_paintIndex(_layer(tester, 'b'))),
    );
  });

  testWidgets('in a horizontal list the rows drawn over a lowered one go '
      'in the order of the list, a row inserted first included', (
    tester,
  ) async {
    await tester.pumpWidget(
      const _List(ids: ['a', 'b', 'c'], lowered: {'b'}, axis: Axis.horizontal),
    );
    tester.state<_ListState>(find.byType(_List)).change(['z', 'a', 'b', 'c']);
    await tester.pump();
    final order = [
      for (final id in ['b', 'z', 'a', 'c']) _paintIndex(_layer(tester, id)),
    ];
    expect(order, [...order]..sort(), reason: 'b, then z, a, c: $order');
  });

  testWidgets('a lowered row is drawn below the rows before it', (
    tester,
  ) async {
    await tester.pumpWidget(const _List(ids: ['a', 'b', 'c'], lowered: {'b'}));
    expect(
      _paintIndex(_layer(tester, 'b')),
      lessThan(_paintIndex(_layer(tester, 'a'))),
    );
    expect(
      _paintIndex(_layer(tester, 'a')),
      lessThan(_paintIndex(_layer(tester, 'c'))),
    );
  });

  test('a list takes a planner or a motion, not both', () {
    Widget list(LayoutMotion? motion, LayoutPlanner? planner) =>
        SliverMotionList(
          ids: const [],
          motion: motion,
          planner: planner,
          itemBuilder: (context, id) => const SizedBox(),
        );
    expect(
      () => list(LayoutMotion(), const LayoutPlanner.flip()),
      throwsAssertionError,
    );
    expect(list(LayoutMotion(), null), isA<SliverMotionList>());
    expect(list(null, const LayoutPlanner.flip()), isA<SliverMotionList>());
  });

  testWidgets('a SliverMotionList, its host and each row describe what they '
      'lay out', (tester) async {
    expect(
      described(
        SliverMotionList(
          ids: const ['a', 'b'],
          raised: 'a',
          lowered: const {'b'},
          itemBuilder: (context, id) => const SizedBox(),
        ),
      ),
      ['raised: a', 'lowered: b'],
    );
    await tester.pumpWidget(
      const _List(ids: ['a', 'b', 'c'], raised: 'a', lowered: {'c'}),
    );
    final list = tester.state<_ListState>(find.byType(_List));
    withSpring(_spring, () => list.change(['a', 'c']));
    await tester.pump(frame);
    RenderObject? probe = tester.renderObject(find.byKey(const ValueKey('b')));
    while (probe is! LayoutProbeBox) {
      probe = probe!.parent;
    }
    expect(described(probe), containsAll(['id: b', 'leaving']));
    RenderObject? host = probe;
    while (host is! LayoutProbeHost) {
      host = host!.parent;
    }
    expect(
      described(host),
      containsAll(['leaving: b', 'raised: a', 'lowered: c']),
    );
  });
}
