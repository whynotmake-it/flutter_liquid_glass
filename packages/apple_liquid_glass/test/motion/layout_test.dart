import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion/widgets/layout_item.dart'
    show LayoutProbeBox, LayoutProbeHost;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/described.dart';
import 'fixtures/frames.dart';

const _spring = Spring.response(0.4);
Widget _row(String id, {VoidCallback? onTap}) => GestureDetector(
  key: ValueKey(id),
  behavior: HitTestBehavior.opaque,
  onTap: onTap,
  child: const SizedBox(width: 100, height: 20),
);

class const _Rows({
  required final List<String> ids,
  final LayoutPlanner planner = const LayoutPlanner.flip(),
}) extends StatefulWidget {
  @override
  State<_Rows> createState() => _RowsState();
}

class _RowsState() extends State<_Rows> {
  late List<String> ids = widget.ids;
  final List<String> taps = [];

  void change(List<String> next) => setState(() => ids = next);

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Align(
      alignment: Alignment.topLeft,
      child: MotionLayout(
        planner: widget.planner,
        layoutBuilder: (context, children) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
        children: [for (final id in ids) _row(id, onTap: () => taps.add(id))],
      ),
    ),
  );
}

// What the next resolve phase runs once.
VoidCallback? _inResolve;

class const _Resolver({required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  _RenderResolver createRenderObject(BuildContext context) => _RenderResolver();
}

class _RenderResolver() extends RenderProxyBox with MotionResolveHost {
  @override
  bool get resolvesEveryFrame => true;

  @override
  void resolve() {
    final run = _inResolve;
    _inResolve = null;
    run?.call();
  }
}

double _top(WidgetTester tester, String id) =>
    tester.getTopLeft(find.byKey(ValueKey(id))).dy;

void main() {
  testWidgets('a child wears the whole absent pose, a move by a fraction of '
      'its size included', (tester) async {
    await tester.pumpWidget(
      const _Rows(
        ids: ['a'],
        planner: LayoutPlanner.flip(
          insert: MotionPose(offsetFraction: Offset(1, 0), opacity: 0),
        ),
      ),
    );
    final rows = tester.state<_RowsState>(find.byType(_Rows));
    withSpring(_spring, () => rows.change(['a', 'b']));
    await tester.pump(frame);
    double left() => tester.getTopLeft(find.byKey(const ValueKey('b'))).dx;
    expect(left(), greaterThan(50));
    await tester.pumpAndSettle();
    expect(left(), 0);
  });

  testWidgets('a removal under withSpring starts where the rows were drawn '
      'and slides without building', (tester) async {
    await tester.pumpWidget(
      const _Rows(ids: ['a', 'b', 'c']),
    );
    final rows = tester.state<_RowsState>(find.byType(_Rows));
    expect(_top(tester, 'c'), 40);

    withSpring(_spring, () => rows.change(['a', 'c']));
    await tester.pump(frame);
    expect(_top(tester, 'c'), 40);
    expect(find.byKey(const ValueKey('b')), findsOneWidget);

    final rebuilt = <Widget>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget);
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    final tops = <double>[];
    for (var i = 0; i < 8; i++) {
      await tester.pump(frame);
      tops.add(_top(tester, 'c'));
    }
    debugOnRebuildDirtyWidget = null;
    expect(rebuilt, isEmpty);
    expect(tops.first, lessThan(40));
    expect(tops.last, lessThan(tops.first));
    expect(tops.last, greaterThan(20));

    await tester.pumpAndSettle();
    expect(_top(tester, 'c'), 20);
    expect(find.byKey(const ValueKey('b')), findsNothing);
  });

  testWidgets('withoutAnimation stops a slide in flight', (tester) async {
    await tester.pumpWidget(const _Rows(ids: ['a', 'b', 'c']));
    final rows = tester.state<_RowsState>(find.byType(_Rows));
    withSpring(_spring, () => rows.change(['c', 'b', 'a']));
    await tester.pump(frame);
    await tester.pump(frame);
    expect(_top(tester, 'c'), greaterThan(0));
    withoutAnimation(() => rows.change(['b', 'c', 'a']));
    await tester.pump(frame);
    expect(_top(tester, 'c'), 20);
    expect(_top(tester, 'b'), 0);
  });

  testWidgets('a reorder inside withAnimation on a curve moves the rows on '
      'that curve, arriving when it ends', (tester) async {
    const curve = TimingCurve.easeInOut(duration: 0.5);
    await tester.pumpWidget(const _Rows(ids: ['a', 'b', 'c']));
    final rows = tester.state<_RowsState>(find.byType(_Rows));
    withAnimation(curve, () => rows.change(['c', 'b', 'a']));
    await tester.pump(frame);
    final start = MotionClock.instance.now;
    expect(_top(tester, 'c'), 40);
    for (var i = 0; i < 40; i++) {
      await tester.pump(frame);
      final p = ((MotionClock.instance.now - start) / 0.5).clamp(0.0, 1.0);
      expect(
        _top(tester, 'c'),
        moreOrLessEquals(
          40 - 40 * Curves.easeInOut.transform(p),
          epsilon: 1e-6,
        ),
      );
      expect(
        _top(tester, 'a'),
        moreOrLessEquals(40 * Curves.easeInOut.transform(p), epsilon: 1e-6),
      );
    }
    expect(_top(tester, 'c'), 0);
  });

  testWidgets('a reorder interrupted mid-curve stacks the new curve on the '
      'running one, as UIKit stacks geometry: no jump, and it arrives when '
      'the new curve ends', (tester) async {
    const curve = TimingCurve.easeInOut(duration: 0.5);
    double e(double t) => Curves.easeInOut.transform((t / 0.5).clamp(0.0, 1.0));
    await tester.pumpWidget(const _Rows(ids: ['a', 'b', 'c']));
    final rows = tester.state<_RowsState>(find.byType(_Rows));
    withAnimation(curve, () => rows.change(['c', 'b', 'a']));
    await tester.pump(frame);
    final start = MotionClock.instance.now;
    for (var i = 0; i < 15; i++) {
      await tester.pump(frame);
    }
    final before = _top(tester, 'c');
    expect(before, inExclusiveRange(1, 39));
    withAnimation(curve, () => rows.change(['a', 'b', 'c']));
    await tester.pump(frame);
    final turn = MotionClock.instance.now;
    double expected(double t) => 40 - 40 * e(t - start) + 40 * e(t - turn);
    expect(_top(tester, 'c'), moreOrLessEquals(expected(turn), epsilon: 1e-6));
    expect((_top(tester, 'c') - before).abs(), lessThan(4));
    for (var i = 0; i < 40; i++) {
      await tester.pump(frame);
      final t = MotionClock.instance.now;
      expect(_top(tester, 'c'), moreOrLessEquals(expected(t), epsilon: 1e-6));
    }
    expect(_top(tester, 'c'), 40);
  });

  testWidgets('a child brought back while it leaves comes back', (
    tester,
  ) async {
    await tester.pumpWidget(const _Rows(ids: ['a', 'b', 'c']));
    final rows = tester.state<_RowsState>(find.byType(_Rows));
    withSpring(_spring, () => rows.change(['a', 'c']));
    await tester.pump(frame);
    await tester.pump(const Duration(milliseconds: 80));
    withSpring(_spring, () => rows.change(['a', 'b', 'c']));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('b')), findsOneWidget);
    expect(_top(tester, 'b'), 20);
    final item = MotionLayout.maybeItemOf(
      tester.element(find.byKey(const ValueKey('b'))),
    )!;
    expect(item.value.pose.opacity, 1);
  });

  testWidgets('a child that leaves in a second build of its frame, as a '
      'rebuild in the resolve phase makes, leaves', (tester) async {
    var ids = ['a', 'b'];
    late Element builder;
    await tester.pumpWidget(
      _Resolver(
        child: LayoutBuilder(
          builder: (context, constraints) {
            builder = context as Element;
            return Directionality(
              textDirection: TextDirection.ltr,
              child: MotionLayout(
                planner: const LayoutPlanner.flip(),
                layoutBuilder: (context, children) =>
                    Column(mainAxisSize: MainAxisSize.min, children: children),
                children: [for (final id in ids) _row(id)],
              ),
            );
          },
        ),
      ),
    );
    // The frame builds the rows with b, then again without it.
    _inResolve = () {
      ids = ['a', 'c'];
      builder.markNeedsBuild();
    };
    withSpring(_spring, () {
      ids = ['a', 'b', 'c'];
      builder.markNeedsBuild();
    });
    await tester.pump(frame);
    expect(find.byKey(const ValueKey('b')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('b')), findsNothing);
  });

  testWidgets('a leaving child that comes back in a second build of its '
      'frame, after the first built it leaving, comes back', (tester) async {
    var ids = ['a', 'b', 'c'];
    late Element builder;
    await tester.pumpWidget(
      _Resolver(
        child: LayoutBuilder(
          builder: (context, constraints) {
            builder = context as Element;
            return Directionality(
              textDirection: TextDirection.ltr,
              child: MotionLayout(
                planner: const LayoutPlanner.flip(),
                layoutBuilder: (context, children) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: children,
                ),
                children: [for (final id in ids) _row(id)],
              ),
            );
          },
        ),
      ),
    );
    withSpring(_spring, () {
      ids = ['a', 'c'];
      builder.markNeedsBuild();
    });
    await tester.pump(frame);
    await tester.pump(const Duration(milliseconds: 80));
    // The frame builds the rows with b leaving, then again with b back.
    _inResolve = () {
      ids = ['a', 'b', 'c'];
      builder.markNeedsBuild();
    };
    builder.markNeedsBuild();
    await tester.pump(frame);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('b')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(_top(tester, 'b'), 20);
    final item = MotionLayout.maybeItemOf(
      tester.element(find.byKey(const ValueKey('b'))),
    )!;
    expect(item.value.pose.opacity, 1);
  });

  testWidgets('a builder on maybeItemOf rebuilds in the frame after a change', (
    tester,
  ) async {
    final heard = <double>[];
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: MotionLayout(
            layoutBuilder: (context, children) => Column(children: children),
            children: [
              Builder(
                key: const ValueKey('a'),
                builder: (context) => ValueListenableBuilder<LayoutItem>(
                  valueListenable: MotionLayout.maybeItemOf(context)!,
                  builder: (context, item, _) {
                    heard.add(item.rect.top);
                    return const SizedBox(width: 10, height: 20);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(frame);
    expect(tester.takeException(), isNull);
    expect(heard.last, 0);
  });

  testWidgets('accessibility reads a slid child where it rests', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: _LabeledRows(ids: ['a', 'b']),
        ),
      ),
    );
    final rows = tester.state<_LabeledRowsState>(find.byType(_LabeledRows));
    withSpring(_spring, () => rows.change(['b', 'a']));
    await tester.pumpAndSettle();
    // The root semantics node is in physical pixels.
    SemanticsNode? node = tester.getSemantics(find.bySemanticsLabel('a'));
    var rect = node.rect;
    while (node != null) {
      final transform = node.transform;
      if (transform != null) rect = MatrixUtils.transformRect(transform, rect);
      node = node.parent;
    }
    expect(rect.top / tester.view.devicePixelRatio, 20);
    semantics.dispose();
  });

  testWidgets('a child whose leave ends in a long frame leaves the tree, '
      'while another arrived', (tester) async {
    await tester.pumpWidget(const _Rows(ids: ['c', 'b', 'a']));
    final rows = tester.state<_RowsState>(find.byType(_Rows));
    withSpring(_spring, () => rows.change(['d', 'c', 'b']));
    await tester.pump(frame);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(frame);
    expect(find.byKey(const ValueKey('a')), findsNothing);
    expect(find.byKey(const ValueKey('d')), findsOneWidget);
  });

  testWidgets('a child that leaves without a spring goes in the next '
      'frame', (tester) async {
    await tester.pumpWidget(const _Rows(ids: ['a', 'b']));
    final rows = tester.state<_RowsState>(find.byType(_Rows));
    final layout = tester.widget<MotionLayout>(find.byType(MotionLayout));
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MotionLayout(
          planner: const _Snapping(),
          layoutBuilder: layout.layoutBuilder,
          children: [_row('a'), _row('b')],
        ),
      ),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MotionLayout(
          planner: const _Snapping(),
          layoutBuilder: layout.layoutBuilder,
          children: [_row('a')],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.pump(frame);
    expect(find.byKey(const ValueKey('b')), findsNothing);
    expect(rows.mounted, isFalse);
  });

  testWidgets('a delayed withSpring slides the rows once its delay has '
      'passed', (tester) async {
    await tester.pumpWidget(const _Rows(ids: ['a', 'b', 'c']));
    final rows = tester.state<_RowsState>(find.byType(_Rows));
    withSpring(_spring, () => rows.change(['c', 'b', 'a']), delay: 0.1);
    await tester.pump();
    expect(_top(tester, 'c'), 40);
    await tester.pump(const Duration(milliseconds: 80));
    expect(_top(tester, 'c'), 40);
    await tester.pump(const Duration(milliseconds: 64));
    expect(_top(tester, 'c'), inExclusiveRange(0, 40));
    await tester.pumpAndSettle();
    expect(_top(tester, 'c'), 0);
  });

  testWidgets('outside a transaction a change jumps', (tester) async {
    await tester.pumpWidget(const _Rows(ids: ['a', 'b', 'c']));
    final rows = tester.state<_RowsState>(find.byType(_Rows));
    rows.change(['a', 'c']);
    await tester.pump(frame);
    expect(_top(tester, 'c'), 20);
    expect(find.byKey(const ValueKey('b')), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a reordered row is hit where layout put it', (tester) async {
    await tester.pumpWidget(const _Rows(ids: ['a', 'b', 'c']));
    final rows = tester.state<_RowsState>(find.byType(_Rows));
    withSpring(_spring, () => rows.change(['c', 'b', 'a']));
    await tester.pump(frame);
    await tester.pump(frame);
    expect(_top(tester, 'c'), greaterThan(0));
    await tester.tapAt(const Offset(50, 10));
    expect(rows.taps, ['c']);
    await tester.pumpAndSettle();
    expect(_top(tester, 'c'), 0);
    expect(_top(tester, 'a'), 40);
  });

  testWidgets('parent data works through the wrapping', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            height: 100,
            child: MotionLayout(
              layoutBuilder: (context, children) => Column(children: children),
              children: const [
                Expanded(child: SizedBox(key: ValueKey('grow'), width: 10)),
                SizedBox(key: ValueKey('fixed'), width: 10, height: 20),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const ValueKey('grow'))).height, 80);
    expect(tester.getTopLeft(find.byKey(const ValueKey('fixed'))).dy, 80);
  });

  testWidgets('Positioned and LayoutId work through the wrapping', (
    tester,
  ) async {
    Widget build(double top) => Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 100,
          height: 100,
          child: Row(
            children: [
              Expanded(
                child: MotionLayout(
                  layoutBuilder: (context, children) =>
                      Stack(children: children),
                  children: [
                    Positioned(
                      top: top,
                      left: 5,
                      child: const SizedBox(
                        key: ValueKey('placed'),
                        width: 10,
                        height: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: MotionLayout(
                  layoutBuilder: (context, children) => CustomMultiChildLayout(
                    delegate: _ById(),
                    children: children,
                  ),
                  children: [
                    LayoutId(
                      id: 'second',
                      child: const SizedBox(key: ValueKey('second'), width: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(build(30));
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('placed'))),
      const Offset(5, 30),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('second'))),
      const Offset(50 + 7, 9),
    );
    await tester.pumpWidget(build(40));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('placed'))),
      const Offset(5, 40),
    );
  });

  testWidgets('maybeItemOf follows where the child is drawn', (tester) async {
    final items = <String, ValueListenable<LayoutItem>?>{};
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: MotionLayout(
            layoutBuilder: (context, children) => Column(children: children),
            children: [
              for (final id in ['a', 'b'])
                Builder(
                  key: ValueKey(id),
                  builder: (context) {
                    items[id] = MotionLayout.maybeItemOf(context);
                    return const SizedBox(width: 10, height: 20);
                  },
                ),
            ],
          ),
        ),
      ),
    );
    expect(items['b']!.value.rect, const Rect.fromLTWH(0, 20, 10, 20));
  });

  testWidgets('a child that adopts its item is drawn where layout put it', (
    tester,
  ) async {
    ValueListenable<LayoutItem>? adopted;
    final ids = ValueNotifier(['a', 'b', 'c', 'd']);
    addTearDown(ids.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: ValueListenableBuilder(
            valueListenable: ids,
            builder: (context, ids, _) => MotionLayout(
              layoutBuilder: (context, children) => Column(
                mainAxisSize: MainAxisSize.min,
                children: children,
              ),
              children: [
                for (final id in ids)
                  if (id == 'c')
                    Builder(
                      key: const ValueKey('c'),
                      builder: (context) {
                        MotionLayout.adoptItemOf(context);
                        adopted = MotionLayout.maybeItemOf(context);
                        return const SizedBox(width: 100, height: 20);
                      },
                    )
                  else
                    _row(id),
              ],
            ),
          ),
        ),
      ),
    );
    withSpring(_spring, () => ids.value = ['a', 'c', 'd']);
    await tester.pump(frame);
    await tester.pump(frame);
    await tester.pump(frame);
    expect(_top(tester, 'c'), 20);
    expect(adopted!.value.rect.top, inExclusiveRange(20, 40));
    expect(_top(tester, 'd'), inExclusiveRange(40, 60));
  });

  testWidgets('a child reads leavingOf from the build that lets it go until '
      'it goes, and no longer once it comes back; a change without animation '
      'takes it out at once', (tester) async {
    final heard = <bool>[];
    final ids = ValueNotifier(['a', 'b']);
    addTearDown(ids.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: ValueListenableBuilder(
            valueListenable: ids,
            builder: (context, ids, _) => MotionLayout(
              layoutBuilder: (context, children) => Column(
                mainAxisSize: MainAxisSize.min,
                children: children,
              ),
              children: [
                for (final id in ids)
                  if (id == 'b')
                    Builder(
                      key: const ValueKey('b'),
                      builder: (context) {
                        heard.add(MotionLayout.leavingOf(context));
                        return const SizedBox(width: 100, height: 20);
                      },
                    )
                  else
                    _row(id),
              ],
            ),
          ),
        ),
      ),
    );
    expect(heard, [false]);
    withSpring(_spring, () => ids.value = ['a']);
    await tester.pump(frame);
    expect(heard.last, isTrue);
    expect(find.byKey(const ValueKey('b')), findsOneWidget);
    withSpring(_spring, () => ids.value = ['a', 'b']);
    await tester.pump(frame);
    expect(heard.last, isFalse);
    ids.value = ['a'];
    await tester.pump(frame);
    expect(find.byKey(const ValueKey('b')), findsNothing);
    expect(heard.last, isFalse);
  });

  testWidgets('a child that holds its leave stays built where it left past '
      "the layout's own leave until it lets go, and goes then; a change "
      'without animation still takes it out at once', (tester) async {
    VoidCallback? release;
    final ids = ValueNotifier(['a', 'b', 'c']);
    final extra = ValueNotifier<double>(0);
    addTearDown(ids.dispose);
    addTearDown(extra.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: ValueListenableBuilder(
            valueListenable: ids,
            builder: (context, ids, _) => MotionLayout(
              layoutBuilder: (context, children) => Column(
                mainAxisSize: MainAxisSize.min,
                children: children,
              ),
              children: [
                for (final id in ids)
                  if (id == 'b')
                    Builder(
                      key: const ValueKey('b'),
                      builder: (context) {
                        if (MotionLayout.leavingOf(context)) {
                          release = MotionLayout.holdLeaveOf(context);
                        }
                        return const SizedBox(width: 100, height: 20);
                      },
                    )
                  else if (id == 'a')
                    ValueListenableBuilder(
                      key: const ValueKey('a'),
                      valueListenable: extra,
                      builder: (context, extra, _) =>
                          SizedBox(width: 100, height: 20 + extra),
                    )
                  else
                    _row(id),
              ],
            ),
          ),
        ),
      ),
    );
    withSpring(_spring, () => ids.value = ['a', 'c']);
    await tester.pump(frame);
    expect(release, isNotNull);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(frame);
    expect(find.byKey(const ValueKey('b')), findsOneWidget);
    expect(_top(tester, 'b'), 20);
    extra.value = 10;
    await tester.pump(frame);
    await tester.pump(frame);
    expect(_top(tester, 'b'), 20, reason: 'it stays where it left');
    release!();
    await tester.pump(frame);
    await tester.pump(frame);
    expect(find.byKey(const ValueKey('b')), findsNothing);

    release = null;
    withSpring(_spring, () => ids.value = ['a', 'b', 'c']);
    await tester.pumpAndSettle();
    withSpring(_spring, () => ids.value = ['a', 'c']);
    await tester.pump(frame);
    expect(release, isNotNull);
    ids.value = ['a'];
    await tester.pump(frame);
    expect(find.byKey(const ValueKey('b')), findsOneWidget);
    withoutAnimation(() => ids.value = []);
    await tester.pump(frame);
    await tester.pump(frame);
    expect(find.byKey(const ValueKey('b')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a leave hold lets go once, and only the handle of the latest '
      'hold lets go', (tester) async {
    final handles = <VoidCallback>[];
    final ids = ValueNotifier(['a', 'b']);
    final tick = ValueNotifier(0);
    addTearDown(ids.dispose);
    addTearDown(tick.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: ValueListenableBuilder(
            valueListenable: ids,
            builder: (context, ids, _) => MotionLayout(
              layoutBuilder: (context, children) => Column(
                mainAxisSize: MainAxisSize.min,
                children: children,
              ),
              children: [
                for (final id in ids)
                  if (id == 'b')
                    ValueListenableBuilder(
                      key: const ValueKey('b'),
                      valueListenable: tick,
                      builder: (context, _, _) {
                        if (MotionLayout.leavingOf(context)) {
                          handles.add(MotionLayout.holdLeaveOf(context));
                        }
                        return const SizedBox(width: 100, height: 20);
                      },
                    )
                  else
                    _row(id),
              ],
            ),
          ),
        ),
      ),
    );
    withSpring(_spring, () => ids.value = ['a']);
    await tester.pump(frame);
    tick.value++;
    await tester.pump(frame);
    expect(handles, hasLength(greaterThanOrEqualTo(2)));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(frame);
    handles.first();
    await tester.pump(frame);
    await tester.pump(frame);
    expect(
      find.byKey(const ValueKey('b')),
      findsOneWidget,
      reason: 'an earlier hold lets go of nothing',
    );
    handles.last();
    handles.last();
    await tester.pump(frame);
    await tester.pump(frame);
    expect(find.byKey(const ValueKey('b')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test("flip plans the change's animation and the absent poses per phase", () {
    const planner = LayoutPlanner.flip(remove: MotionPose(scale: 0.5));
    final plans = planner.plan(
      const LayoutChange(
        time: 1,
        animation: _spring,
        entries: {
          'in': LayoutEntering(to: Rect.zero),
          'stay': LayoutStaying(
            from: Rect.zero,
            to: Rect.fromLTWH(0, 10, 1, 1),
            shown: Rect.zero,
          ),
          'out': LayoutLeaving(from: Rect.zero, shown: Rect.zero),
        },
      ),
    );
    expect(plans['in']!.absent, const MotionPose(opacity: 0));
    expect(plans['stay']!.absent, MotionPose.identity);
    expect(plans['out']!.absent, const MotionPose(scale: 0.5));
    expect(plans['stay']!.animation, _spring);
  });

  test('a layout takes a planner or a motion, not both', () {
    Widget layout(LayoutMotion? motion, LayoutPlanner? planner) => MotionLayout(
      motion: motion,
      planner: planner,
      layoutBuilder: (context, children) => Column(children: children),
      children: const [],
    );
    expect(
      () => layout(LayoutMotion(), const LayoutPlanner.flip()),
      throwsAssertionError,
    );
    expect(layout(LayoutMotion(), null), isA<MotionLayout>());
    expect(layout(null, const LayoutPlanner.flip()), isA<MotionLayout>());
  });

  testWidgets('a MotionLayout, its host and each child describe what they '
      'lay out', (tester) async {
    expect(
      described(
        MotionLayout(
          planner: const _Snapping(),
          hitPolicy: MotionHitPolicy.drawn,
          onLayout: (_) {},
          layoutBuilder: (context, children) => Column(children: children),
          children: const [],
        ),
      ),
      [
        'planner: _Snapping()',
        'has onLayout',
        'hitPolicy: drawn',
      ],
    );
    await tester.pumpWidget(const _Rows(ids: ['a', 'b']));
    final rows = tester.state<_RowsState>(find.byType(_Rows));
    withSpring(_spring, () => rows.change(['a']));
    await tester.pump(frame);
    RenderObject? probe = tester.renderObject(find.byKey(const ValueKey('b')));
    while (probe is! LayoutProbeBox) {
      probe = probe!.parent;
    }
    expect(described(probe), containsAll(["id: [<'b'>]", 'leaving']));
    RenderObject? host = probe;
    while (host is! LayoutProbeHost) {
      host = host!.parent;
    }
    expect(described(host), contains("leaving: [<'b'>]"));
  });

  testWidgets("debugDrawnClocks answers the clock of the item a probe "
      'draws, and nothing for an item a child adopted', (tester) async {
    final clock = ManualMotionClock();
    await tester.pumpWidget(
      MotionClockScope(
        clock: clock,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: MotionLayout(
              layoutBuilder: (context, children) =>
                  Column(mainAxisSize: MainAxisSize.min, children: children),
              children: [
                _row('a'),
                Builder(
                  key: const ValueKey('b'),
                  builder: (context) {
                    MotionLayout.adoptItemOf(context);
                    return const SizedBox(width: 100, height: 20);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    LayoutProbeBox probeOf(String id) {
      RenderObject? probe = tester.renderObject(find.byKey(ValueKey(id)));
      while (probe is! LayoutProbeBox) {
        probe = probe!.parent;
      }
      return probe;
    }

    expect(debugDrawnClocks(probeOf('a')), [same(clock)]);
    expect(debugDrawnClocks(probeOf('b')), isEmpty);
  });
}

class const _LabeledRows({required final List<String> ids})
    extends StatefulWidget {
  @override
  State<_LabeledRows> createState() => _LabeledRowsState();
}

class _LabeledRowsState() extends State<_LabeledRows> {
  late List<String> ids = widget.ids;

  void change(List<String> next) => setState(() => ids = next);

  @override
  Widget build(BuildContext context) => MotionLayout(
    layoutBuilder: (context, children) => Column(
      mainAxisSize: MainAxisSize.min,
      children: children,
    ),
    children: [
      for (final id in ids)
        Semantics(
          key: ValueKey(id),
          label: id,
          container: true,
          child: const SizedBox(width: 100, height: 20),
        ),
    ],
  );
}

class const _Snapping() extends LayoutPlanner {
  @override
  MotionAnimation? get animation => const Spring.response(0.3);

  @override
  Map<Object, LayoutPlan> plan(LayoutChange change) => {
    for (final key in change.entries.keys) key: const LayoutPlan(),
  };

  @override
  String toString() => '_Snapping()';
}

class _ById() extends MultiChildLayoutDelegate {
  @override
  void performLayout(Size size) {
    if (!hasChild('second')) return;
    layoutChild('second', BoxConstraints.tight(const Size(10, 10)));
    positionChild('second', const Offset(7, 9));
  }

  @override
  bool shouldRelayout(_ById oldDelegate) => false;
}
