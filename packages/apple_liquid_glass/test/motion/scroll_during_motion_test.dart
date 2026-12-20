import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/motion/widgets/matched.dart'
    show RenderMatched;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/frames.dart';

const _spring = Spring.response(0.4);
const _a = Key('a');
const _b = Key('b');

typedef _Page = Widget Function(
  ValueListenable<int> step,
  ScrollController scroll,
);

Widget _stage(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Align(
    alignment: Alignment.topLeft,
    child: SizedBox(width: 400, height: 300, child: child),
  ),
);

/// Pumps [page], steps it once (inside `withSpring` when [spring]) and
/// records [measure], in the content of [page]'s scroll view or on screen
/// when not [inContent], frame by frame; with [drags], a finger scrolls from
/// the frame after the step, or from before it, through the step's frame,
/// when [early].
Future<List<List<Rect>>> _record(
  WidgetTester tester, {
  required _Page page,
  required List<Rect> Function() measure,
  required bool drags,
  bool early = false,
  bool spring = false,
  bool inContent = true,
}) async {
  final scroll = ScrollController();
  addTearDown(scroll.dispose);
  final step = ValueNotifier(0);
  addTearDown(step.dispose);
  await tester.pumpWidget(
    MotionNamespaceScope(
      key: UniqueKey(),
      namespace: MotionNamespace(),
      child: page(step, scroll),
    ),
  );
  await tester.pump(frame);
  TestGesture? finger;
  if (drags && early) {
    finger = await tester.startGesture(const Offset(200, 280));
    for (var i = 0; i < 4; i++) {
      await finger.moveBy(const Offset(0, -9));
      await tester.pump(frame);
    }
    await finger.moveBy(const Offset(0, -9));
  }
  final scrolledBefore = scroll.offset;
  if (spring) {
    withSpring(_spring, () => step.value = 1);
  } else {
    step.value = 1;
  }
  await tester.pump();
  List<Rect> content() => [
    for (final rect in measure())
      rect.shift(Offset(0, inContent ? scroll.offset : 0)),
  ];
  final frames = [content()];
  for (var i = 0; i < 40; i++) {
    if (drags && finger == null && i == 1) {
      finger = await tester.startGesture(const Offset(200, 280));
    }
    if (finger != null && i < 20) await finger.moveBy(const Offset(0, -9));
    if (finger != null && i == 20) await finger.up();
    await tester.pump(frame);
    frames.add(content());
  }
  if (drags) expect(scroll.offset - scrolledBefore, greaterThan(100));
  return frames;
}

Future<void> _scrollsWithContent(
  WidgetTester tester, {
  required _Page page,
  required List<Rect> Function() measure,
  required bool early,
  bool spring = false,
  bool inContent = true,
}) async {
  final still = await _record(
    tester,
    page: page,
    measure: measure,
    drags: false,
    spring: spring,
    inContent: inContent,
  );
  final scrolled = await _record(
    tester,
    page: page,
    measure: measure,
    drags: true,
    early: early,
    spring: spring,
    inContent: inContent,
  );
  expect(scrolled.length, still.length);
  for (var i = 0; i < still.length; i++) {
    expect(scrolled[i].length, still[i].length, reason: 'frame $i');
    for (var j = 0; j < still[i].length; j++) {
      expect(
        scrolled[i][j],
        rectMoreOrLessEquals(still[i][j], epsilon: 1e-3),
        reason: 'rect $j in frame $i',
      );
    }
  }
}

// The identity in row 2 at the start of the line, then in row 6 at its end,
// in rows that are repaint boundaries of their own when [boundaries].
_Page _matchedPage({required bool boundaries}) =>
    (step, scroll) => _stage(
      ValueListenableBuilder(
        valueListenable: step,
        builder: (context, step, _) => ListView(
          controller: scroll,
          addRepaintBoundaries: boundaries,
          children: [
            for (var i = 0; i < 30; i++)
              SizedBox(
                height: 40,
                child: step == 0 && i == 2
                    ? const Align(
                        alignment: Alignment.centerLeft,
                        child: Matched(key: _a, id: #target, child: _Box(40)),
                      )
                    : step == 1 && i == 6
                    ? const Align(
                        alignment: Alignment.centerRight,
                        child: Matched(key: _b, id: #target, child: _Box(60)),
                      )
                    : null,
              ),
          ],
        ),
      ),
    );

class const _Box(final double size) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: const ColoredBox(color: Color(0xFF2060FF)),
  );
}

// The identity at the start of a header the scroll view pins, then at its
// end.
Widget _pinnedPage(ValueListenable<int> step, ScrollController scroll) =>
    _stage(
      CustomScrollView(
        controller: scroll,
        slivers: [
          PinnedHeaderSliver(
            child: SizedBox(
              height: 80,
              child: ValueListenableBuilder(
                valueListenable: step,
                builder: (context, step, _) => Align(
                  alignment: step == 0
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  child: step == 0
                      ? const Matched(key: _a, id: #target, child: _Box(40))
                      : const Matched(key: _b, id: #target, child: _Box(60)),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 1500)),
        ],
      ),
    );

List<Rect> Function() _flight(WidgetTester tester) => () {
  final owner = tester.renderObject<RenderMatched>(find.byKey(_b));
  return [owner.debugPresented?.rect ?? tester.getRect(find.byKey(_b))];
};

Widget _row(String id) => SizedBox(key: ValueKey(id), width: 100, height: 40);

const _before = ['a', 'b', 'c', 'd'];
const _after = ['d', 'b', 'a'];

Widget _layoutPage(ValueListenable<int> step, ScrollController scroll) =>
    _stage(
      ListView(
        controller: scroll,
        children: [
          const SizedBox(height: 200),
          ValueListenableBuilder(
            valueListenable: step,
            builder: (context, step, _) => MotionLayout(
              layoutBuilder: (context, children) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
              children: [
                for (final id in step == 0 ? _before : _after) _row(id),
              ],
            ),
          ),
          const SizedBox(height: 1200),
        ],
      ),
    );

Widget _sliverPage(ValueListenable<int> step, ScrollController scroll) =>
    _stage(
      ValueListenableBuilder(
        valueListenable: step,
        builder: (context, step, _) => CustomScrollView(
          controller: scroll,
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: 200)),
            SliverMotionList(
              ids: step == 0 ? _before : _after,
              itemBuilder: (context, id) => _row(id as String),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 1200)),
          ],
        ),
      ),
    );

List<Rect> Function() _rows(WidgetTester tester) =>
    () => [
      for (final id in _before)
        if (find.byKey(ValueKey(id)).evaluate().isNotEmpty)
          tester.getRect(find.byKey(ValueKey(id))),
    ];

void main() {
  for (final early in [false, true]) {
    final when = early
        ? 'a scroll already moving in the change'
        : 'a scroll that starts after the change';

    // A row that is its own repaint boundary and leaves while the content
    // already scrolls is read as the last frame drew it, a frame's scroll
    // behind: only rows the scroll view paints run that case.
    for (final boundaries in [if (!early) true, false]) {
      final rows = boundaries
          ? 'rows that are repaint boundaries'
          : 'rows that the scroll view paints';
      testWidgets('a matched flight between $rows moves with the content '
          'under $when, and lands on its owner', (tester) async {
        await _scrollsWithContent(
          tester,
          page: _matchedPage(boundaries: boundaries),
          measure: _flight(tester),
          early: early,
        );
        await tester.pumpAndSettle();
        expect(
          tester.renderObject<RenderMatched>(find.byKey(_b)).debugPresented,
          isNull,
        );
      });
    }

    testWidgets('a matched flight in a header the scroll view pins stays '
        'on screen under $when', (tester) async {
      await _scrollsWithContent(
        tester,
        page: _pinnedPage,
        measure: _flight(tester),
        early: early,
        inContent: false,
      );
    });

    testWidgets('MotionLayout children in a scroll view slide with its '
        'content under $when', (tester) async {
      await _scrollsWithContent(
        tester,
        page: _layoutPage,
        measure: _rows(tester),
        early: early,
        spring: true,
      );
    });

    testWidgets('SliverMotionList rows slide with the content under $when', (
      tester,
    ) async {
      await _scrollsWithContent(
        tester,
        page: _sliverPage,
        measure: _rows(tester),
        early: early,
        spring: true,
      );
    });
  }
}
