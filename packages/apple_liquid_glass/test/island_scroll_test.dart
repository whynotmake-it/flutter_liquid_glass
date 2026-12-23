import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A page that scrolls a container of islands in a row, the islands named
/// in [union] in one union, all of them in a MotionLayout when [layout], the
/// container in a repaint boundary of its own, as a row of a ListView is,
/// when [boundary].
class const _Page({
  required final ValueListenable<List<String>> ids,
  required final ScrollController scroll,
  required final Set<String> union,
  required final bool layout,
  required final bool boundary,
  super.key,
}) extends StatelessWidget {
  Widget _row(List<String> ids) {
    final children = [
      for (final id in ids) ...[
        if (id != ids.first) SizedBox(key: ValueKey('gap-$id'), width: 8),
        GlassIsland(
          key: ValueKey(id),
          id: id,
          union: union.contains(id) ? #union : null,
          child: SizedBox(width: id.length * 20.0, height: 44),
        ),
      ],
    ];
    if (!layout) {
      return Row(mainAxisSize: MainAxisSize.min, children: children);
    }
    return MotionLayout(
      layoutBuilder: (context, children) =>
          Row(mainAxisSize: MainAxisSize.min, children: children),
      children: children,
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: MotionTraitsOverride(
      reduceMotion: false,
      prefersCrossFade: false,
      child: GlassTestScope(
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 400,
            height: 500,
            child: CustomScrollView(
              controller: scroll,
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(height: 300)),
                SliverToBoxAdapter(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 20),
                      child: ValueListenableBuilder(
                        valueListenable: ids,
                        builder: (context, ids, _) {
                          final container = GlassContainer(
                            spacing: 12,
                            child: _row(ids),
                          );
                          return boundary
                              ? RepaintBoundary(child: container)
                              : container;
                        },
                      ),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 1200)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Every glass body the container draws, shown or not, in the content of
/// the scroll view, with its opacity: each island's own, and those of
/// islands leaving and of unions.
List<(Rect, double)> _bodies(WidgetTester tester, ScrollController scroll) {
  final down = Offset(0, scroll.offset);
  final bodies = <(Rect, double)>[];
  for (final element
      in find
          .descendant(
            of: find.byType(GlassContainer),
            matching: find.byType(GlassSurface),
          )
          .evaluate()) {
    final frame = (element.widget as GlassSurface).frame?.value;
    if (frame == null) continue;
    final box = element.renderObject! as RenderBox;
    final at = box.localToGlobal(Offset.zero) + down;
    bodies.add((
      (frame.rect ?? Offset.zero & box.size).shift(at),
      frame.opacity,
    ));
  }
  return bodies;
}

/// Changes the islands from [from] to [to] and records the bodies frame by
/// frame; with [drags], a finger scrolls the page from the frame after the
/// change, or from before it, through the change's frame, when [early].
Future<List<List<(Rect, double)>>> _record(
  WidgetTester tester, {
  required List<String> from,
  required List<String> to,
  required bool drags,
  bool early = false,
  Set<String> union = const {},
  bool layout = false,
  bool boundary = false,
}) async {
  final scroll = ScrollController();
  addTearDown(scroll.dispose);
  final ids = ValueNotifier(from);
  addTearDown(ids.dispose);
  await tester.pumpWidget(
    _Page(
      key: UniqueKey(),
      ids: ids,
      scroll: scroll,
      union: union,
      layout: layout,
      boundary: boundary,
    ),
  );
  await tester.pump(glassPumpStep);
  TestGesture? finger;
  if (drags && early) {
    finger = await tester.startGesture(const Offset(300, 480));
    for (var i = 0; i < 4; i++) {
      await finger.moveBy(const Offset(0, -9));
      await tester.pump(glassPumpStep);
    }
    await finger.moveBy(const Offset(0, -9));
  }
  final scrolledBefore = scroll.offset;
  // A MotionLayout keeps a leaving island built under an animation of its
  // own.
  if (layout) {
    withSpring(Spring.smooth, () => ids.value = to);
  } else {
    ids.value = to;
  }
  await tester.pump();
  if (layout) {
    for (final id in from.where((id) => !to.contains(id))) {
      expect(find.byKey(ValueKey(id)), findsOneWidget, reason: 'leaves live');
    }
  }
  final frames = [_bodies(tester, scroll)];
  for (var i = 0; i < 40; i++) {
    if (drags && finger == null && i == 1) {
      finger = await tester.startGesture(const Offset(300, 480));
    }
    if (finger != null && i < 24) await finger.moveBy(const Offset(0, -9));
    if (finger != null && i == 24) await finger.up();
    await tester.pump(glassPumpStep);
    frames.add(_bodies(tester, scroll));
  }
  if (drags) expect(scroll.offset - scrolledBefore, greaterThan(100));
  await tester.pumpAndSettle();
  final rested = [for (final (rect, _) in _bodies(tester, scroll)) rect];
  for (final id in to.where((id) => !union.contains(id))) {
    final box = tester.getRect(find.byKey(ValueKey(id)));
    expect(rested, contains(box.shift(Offset(0, scroll.offset))));
  }
  return frames;
}

void _sameCourse(
  List<List<(Rect, double)>> still,
  List<List<(Rect, double)>> scrolled,
) {
  expect(scrolled.length, still.length);
  for (var i = 0; i < still.length; i++) {
    expect(scrolled[i].length, still[i].length, reason: 'frame $i');
    for (var j = 0; j < still[i].length; j++) {
      final (rect, opacity) = scrolled[i][j];
      expect(
        rect,
        rectMoreOrLessEquals(still[i][j].$1, epsilon: 1e-3),
        reason: 'body $j in frame $i, in the scroll content',
      );
      expect(opacity, moreOrLessEquals(still[i][j].$2), reason: 'frame $i');
    }
  }
}

Future<void> _scrollsWithContent(
  WidgetTester tester, {
  required List<String> from,
  required List<String> to,
  required bool early,
  Set<String> union = const {},
  bool layout = false,
  bool boundary = false,
}) async {
  final still = await _record(
    tester,
    from: from,
    to: to,
    drags: false,
    union: union,
    layout: layout,
    boundary: boundary,
  );
  final scrolled = await _record(
    tester,
    from: from,
    to: to,
    drags: true,
    early: early,
    union: union,
    layout: layout,
    boundary: boundary,
  );
  _sameCourse(still, scrolled);
}

void main() {
  for (final early in [false, true]) {
    final when = early
        ? 'a scroll already moving in the change'
        : 'a scroll that starts after the change';

    testWidgets('an island growing out of its neighbour moves with the '
        'content under $when, and lands on its place', (tester) async {
      await _scrollsWithContent(
        tester,
        from: ['cdef'],
        to: ['cdef', 'ab'],
        early: early,
      );
    });

    testWidgets('islands that layout moves slide with the content under '
        '$when', (tester) async {
      await _scrollsWithContent(
        tester,
        from: ['ab', 'cdef'],
        to: ['x', 'ab', 'cdef'],
        early: early,
      );
    });

    for (final boundary in [false, true]) {
      final row = boundary ? ', its container a repaint boundary' : '';
      testWidgets('an island leaving shrinks into its neighbour with the '
          'content under $when$row', (tester) async {
        await _scrollsWithContent(
          tester,
          from: ['ab', 'cdef', 'gh'],
          to: ['ab', 'gh'],
          early: early,
          boundary: boundary,
        );
      });

      testWidgets('an island replacing one that leaves grows out of it with '
          'the content under $when$row', (tester) async {
        await _scrollsWithContent(
          tester,
          from: ['ab'],
          to: ['cdef'],
          early: early,
          boundary: boundary,
        );
      });
    }

    testWidgets('an island a MotionLayout keeps built leaves on its own '
        'glass with the content under $when', (tester) async {
      await _scrollsWithContent(
        tester,
        from: ['ab', 'cdef', 'gh'],
        to: ['ab', 'gh'],
        early: early,
        layout: true,
      );
    });

    testWidgets('an island replacing one a MotionLayout keeps built grows '
        'out of it with the content under $when', (tester) async {
      await _scrollsWithContent(
        tester,
        from: ['ab'],
        to: ['cdef'],
        early: early,
        layout: true,
      );
    });

    testWidgets("a union's body follows a member that joins or leaves with "
        'the content under $when', (tester) async {
      await _scrollsWithContent(
        tester,
        from: ['ab', 'cdef'],
        to: ['ab', 'cdef', 'x'],
        early: early,
        union: {'ab', 'cdef', 'x'},
      );
      await _scrollsWithContent(
        tester,
        from: ['ab', 'cdef', 'x'],
        to: ['ab', 'x'],
        early: early,
        union: {'ab', 'cdef', 'x'},
      );
    });
  }
}
