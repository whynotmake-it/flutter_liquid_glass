// Where a container's islands stood: a frame at rest resolves and records
// nothing and reads each island's place once, a navigation bar of islands
// included; a frame that moves an island, by a transform above the container
// or a scroll inside it, resolves in that frame; and what a change finds
// where the islands stood holds for islands in a list inside the container,
// under a scroll inside it, moved by a later resolve round and for a
// container its parent moves without laying it out or painting it, after an
// idle frame too, whether the container records after every frame or only
// after one that marked a change.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/surfaces/island.dart'
    show
        debugCheckIslandRecords,
        debugIslandPlaceReads,
        debugIslandRecords,
        debugIslandResolves;
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scenarios/scenario_support.dart';
import 'support/windows.dart';

Widget _app(Widget child) => scenarioApp(child, prefersCrossFade: false);

Widget _island(String id, {double width = 80}) => GlassIsland(
  key: ValueKey(id),
  id: id,
  child: SizedBox(width: width, height: 44),
);

GlassFrame _frameOf(WidgetTester tester, String id) =>
    tester.probeGlassContainer().island(find.byKey(ValueKey(id)))!.frame;

Rect _boxOf(WidgetTester tester, String id) =>
    tester.getRect(find.byKey(ValueKey(id)));

// Where island [id]'s body is drawn now, globally, its swell included.
Rect _drawnOf(WidgetTester tester, String id) =>
    tester.probeGlassContainer().island(find.byKey(ValueKey(id)))!.scaledRect;

// Five islands in a row, as a toolbar holds them, over a list that scrolls
// under them.
Widget _toolbar(ScrollController scroll) => _app(
  SizedBox(
    width: 500,
    height: 400,
    child: Stack(
      children: [
        ListView(
          controller: scroll,
          children: [
            for (var i = 0; i < 40; i++)
              SizedBox(height: 44, child: Text('$i')),
          ],
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: GlassContainer(
            spacing: 12,
            variant: GlassContainerVariant.toolbar,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final id in ['a', 'b', 'c', 'd', 'e']) ...[
                  if (id != 'a') const SizedBox(width: 8),
                  _island(id, width: 44),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  ),
);

// Islands in a horizontal list inside a container, [ids] in order, each 80
// wide or [narrow] 40 wide, 8 apart; a plain item for each id that starts
// with '-'.
Widget _listed(
  List<String> ids, {
  ScrollController? scroll,
  Set<String> narrow = const {},
  Widget? below,
}) => _app(
  GlassContainer(
    spacing: 12,
    child: SizedBox(
      width: 600,
      height: 200,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              controller: scroll,
              scrollDirection: Axis.horizontal,
              children: [
                for (final id in ids)
                  Padding(
                    key: ValueKey('item-$id'),
                    padding: const EdgeInsets.only(right: 8),
                    child: id.startsWith('-')
                        ? const SizedBox(width: 40, height: 44)
                        : _island(id, width: narrow.contains(id) ? 40 : 80),
                  ),
              ],
            ),
          ),
          ?below,
        ],
      ),
    ),
  ),
);

// Puts its child [shift] points from its start, read in the frame's resolve
// phase: a change moves the child in a later round of the frame than the
// container above resolves in.
class const _LateShift({
  required final ValueListenable<double> shift,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLateShift(shift);
}

class _RenderLateShift(final ValueListenable<double> _shift)
    extends RenderShiftedBox
    with MotionResolveHost {
  this : super(null);

  double _at = 0;

  @override
  bool get resolvesEveryFrame => true;

  @override
  void resolve() {
    if (_shift.value == _at) return;
    _at = _shift.value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final child = this.child!
      ..layout(constraints.loosen(), parentUsesSize: true);
    (child.parentData! as BoxParentData).offset = Offset(_at, 0);
    size = constraints.constrain(
      Size(child.size.width + 200, child.size.height),
    );
  }
}

void main() {
  testWidgets('a frame at rest records nothing and reads where each island '
      'is once, still or with a list scrolling under the islands', (
    tester,
  ) async {
    debugCheckIslandRecords = false;
    addTearDown(() => debugCheckIslandRecords = true);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(_toolbar(scroll));
    await tester.pumpAndSettle();
    await tester.pump(glassPumpStep);
    for (final scrolls in [false, true]) {
      debugIslandRecords = 0;
      debugIslandPlaceReads = 0;
      debugIslandResolves = 0;
      for (var i = 1; i <= 4; i++) {
        if (scrolls) {
          scroll.jumpTo(i * 10.0);
        } else {
          tester.binding.scheduleFrame();
        }
        await tester.pump(glassPumpStep);
      }
      expect(debugIslandRecords, 0, reason: 'scrolls: $scrolls');
      expect(debugIslandPlaceReads, 4 * 5, reason: 'scrolls: $scrolls');
      expect(debugIslandResolves, 0, reason: 'scrolls: $scrolls');
    }
  });

  testWidgets('a resting navigation bar of islands resolves nothing on an '
      'idle frame', (tester) async {
    debugCheckIslandRecords = false;
    addTearDown(() => debugCheckIslandRecords = true);
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, page) => GlassTestScope(child: page!),
        home: GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Notes'),
            trailing: [
              GlassBarItem(
                icon: const SizedBox.square(dimension: 20),
                semanticLabel: 'Compose',
                onPressed: () {},
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.settleMotion();
    expect(
      find.descendant(
        of: find.byType(GlassBarView),
        matching: find.byType(GlassIsland),
      ),
      findsWidgets,
    );
    debugIslandResolves = 0;
    for (var i = 0; i < 4; i++) {
      tester.binding.scheduleFrame();
      await tester.pump(glassPumpStep);
    }
    expect(debugIslandResolves, 0);
  });

  testWidgets('a transform above the container that moves it, as a route '
      "transition's does, resolves in the frame it moves, and the idle frame "
      'after it resolves nothing', (tester) async {
    debugCheckIslandRecords = false;
    addTearDown(() => debugCheckIslandRecords = true);
    final moved = ValueNotifier<double>(0);
    addTearDown(moved.dispose);
    await tester.pumpWidget(
      _app(
        ValueListenableBuilder(
          valueListenable: moved,
          builder: (context, moved, child) =>
              Transform.translate(offset: Offset(moved, 0), child: child),
          child: RepaintBoundary(
            child: GlassContainer(
              spacing: 12,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _island('a', width: 44),
                  const SizedBox(width: 8),
                  _island('b', width: 44),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(glassPumpStep);
    for (var i = 1; i <= 3; i++) {
      debugIslandResolves = 0;
      debugIslandRecords = 0;
      moved.value = i * 20.0;
      await tester.pump(glassPumpStep);
      expect(debugIslandResolves, 1, reason: 'frame $i');
      expect(debugIslandRecords, 1, reason: 'frame $i');
      debugIslandResolves = 0;
      tester.binding.scheduleFrame();
      await tester.pump(glassPumpStep);
      expect(debugIslandResolves, 0, reason: 'idle frame after $i');
    }
  });

  testWidgets('a scroll inside the container that moves its islands resolves '
      'in the frame it moves, and the idle frame after it resolves nothing', (
    tester,
  ) async {
    debugCheckIslandRecords = false;
    addTearDown(() => debugCheckIslandRecords = true);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      _listed(['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'], scroll: scroll),
    );
    await tester.pumpAndSettle();
    await tester.pump(glassPumpStep);
    for (var i = 1; i <= 3; i++) {
      debugIslandResolves = 0;
      debugIslandRecords = 0;
      scroll.jumpTo(i * 10.0);
      await tester.pump(glassPumpStep);
      expect(debugIslandResolves, 1, reason: 'frame $i');
      expect(debugIslandRecords, 1, reason: 'frame $i');
      debugIslandResolves = 0;
      tester.binding.scheduleFrame();
      await tester.pump(glassPumpStep);
      expect(debugIslandResolves, 0, reason: 'idle frame after $i');
    }
  });

  testWidgets('a container with no islands moves and resizes with nothing to '
      'record, and an island that comes in then stands where it is laid out', (
    tester,
  ) async {
    final layout = ValueNotifier((left: 0.0, width: 300.0, ids: <String>[]));
    addTearDown(layout.dispose);
    await tester.pumpWidget(
      _app(
        ValueListenableBuilder(
          valueListenable: layout,
          builder: (context, layout, _) => Padding(
            padding: EdgeInsets.only(left: layout.left),
            child: SizedBox(
              width: layout.width,
              height: 44,
              child: GlassContainer(
                child: Row(
                  children: [for (final id in layout.ids) _island(id)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    layout.value = (left: 40, width: 200, ids: const []);
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    layout.value = (left: 40, width: 200, ids: const ['a']);
    await tester.pump(glassPumpStep);
    final drawn = GlassContainer.debugDrawn(
      tester.element(find.byType(GlassContainer)),
    );
    expect(drawn.islands.values.single.rect, isNull);
    expect(tester.getTopLeft(find.byType(GlassIsland)), const Offset(40, 0));
  });

  for (final checks in [true, false]) {
    group(checks ? 'after every frame' : 'after marked frames', () {
      setUp(() => debugCheckIslandRecords = checks);
      tearDown(() => debugCheckIslandRecords = true);

      testWidgets(
        'an island in a list inside the container that an item put in '
        'before it moves, with no scroll, slides from where it stood',
        (
          tester,
        ) async {
          await tester.pumpWidget(_listed(['a', 'b']));
          await tester.pump();
          final before = _boxOf(tester, 'a');
          await tester.pumpWidget(_listed(['-x', 'a', 'b']));
          final after = _boxOf(tester, 'a');
          expect(after.left, before.left + 48);
          expect(_drawnOf(tester, 'a'), before);
          await tester.pump(glassPumpStep);
          expect(_drawnOf(tester, 'a').left, greaterThan(before.left));
          expect(_drawnOf(tester, 'a').left, lessThan(after.left));
        },
      );

      testWidgets('an island that comes in beside a list inside the '
          'container grows out of where its neighbour in the list stood, as '
          'it does where the same change leaves that neighbour in place', (
        tester,
      ) async {
        // The body of island y, below the list, in the frames after it comes
        // in with [change] to the list.
        Future<List<Rect>> run(List<String> change) async {
          MotionClock.debugReset();
          final state = ValueNotifier((ids: ['a', 'b'], below: false));
          addTearDown(state.dispose);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            ValueListenableBuilder(
              valueListenable: state,
              builder: (context, state, _) => _listed(
                state.ids,
                below: state.below ? _island('y', width: 40) : null,
              ),
            ),
          );
          await tester.pump();
          withGlassContainerAnimation(
            () => state.value = (ids: change, below: true),
          );
          await tester.pump();
          final drawn = <Rect>[];
          for (var i = 0; i < 6; i++) {
            drawn.add(_drawnOf(tester, 'y'));
            await tester.pump(glassPumpStep);
          }
          return drawn;
        }

        final stays = await run(['a', 'b']);
        final moves = await run(['-x', 'a', 'b']);
        expect(_boxOf(tester, 'a').left, 48);
        for (var i = 0; i < stays.length; i++) {
          expect(
            moves[i],
            rectMoreOrLessEquals(stays[i], epsilon: 1e-6),
            reason: 'frame $i',
          );
        }
      });

      testWidgets('an island that comes in after a scroll inside the container '
          'grows out of its neighbour where the scroll left it, as it does in '
          'a list that starts there', (tester) async {
        // The body of island y, below the list, in the frames after it comes
        // in, the list scrolled to 100 by a jump, or from its start.
        Future<List<Rect>> run({required bool jumps}) async {
          MotionClock.debugReset();
          final scroll = ScrollController(initialScrollOffset: jumps ? 0 : 100);
          addTearDown(scroll.dispose);
          final below = ValueNotifier(false);
          addTearDown(below.dispose);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            ValueListenableBuilder(
              valueListenable: below,
              builder: (context, below, _) => _listed(
                ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'],
                scroll: scroll,
                below: below ? _island('y', width: 40) : null,
              ),
            ),
          );
          await tester.pump();
          if (jumps) {
            scroll.jumpTo(100);
            await tester.pump(glassPumpStep);
            await tester.pump(glassPumpStep);
          }
          withGlassContainerAnimation(() => below.value = true);
          await tester.pump();
          final drawn = <Rect>[];
          for (var i = 0; i < 6; i++) {
            drawn.add(_drawnOf(tester, 'y'));
            await tester.pump(glassPumpStep);
          }
          return drawn;
        }

        final starts = await run(jumps: false);
        final jumps = await run(jumps: true);
        for (var i = 0; i < starts.length; i++) {
          expect(
            jumps[i],
            rectMoreOrLessEquals(starts[i], epsilon: 1e-6),
            reason: 'frame $i',
          );
        }
      });

      testWidgets('an island that comes in beside a list inside the '
          'container, after an item put in the list moved its neighbour with '
          'no animation, grows out of the neighbour where it stands now, as '
          'in a list that had the item from the start', (tester) async {
        // The body of island y, below the list, in the frames after it
        // comes in, the list holding [start] and then, with no animation,
        // [a, b] with x before them.
        Future<List<Rect>> run(List<String> start) async {
          MotionClock.debugReset();
          final state = ValueNotifier((ids: start, below: false));
          addTearDown(state.dispose);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            ValueListenableBuilder(
              valueListenable: state,
              builder: (context, state, _) => _listed(
                state.ids,
                below: state.below ? _island('y', width: 40) : null,
              ),
            ),
          );
          await tester.pump();
          withoutAnimation(
            () => state.value = (ids: ['-x', 'a', 'b'], below: false),
          );
          await tester.pump(glassPumpStep);
          await tester.pump(glassPumpStep);
          expect(_boxOf(tester, 'a').left, 48);
          expect(_frameOf(tester, 'a').rect, isNull);
          withGlassContainerAnimation(
            () => state.value = (ids: ['-x', 'a', 'b'], below: true),
          );
          await tester.pump();
          final drawn = <Rect>[];
          for (var i = 0; i < 6; i++) {
            drawn.add(_drawnOf(tester, 'y'));
            await tester.pump(glassPumpStep);
          }
          return drawn;
        }

        final fromStart = await run(['-x', 'a', 'b']);
        final moved = await run(['a', 'b']);
        for (var i = 0; i < fromStart.length; i++) {
          expect(
            moved[i],
            rectMoreOrLessEquals(fromStart[i], epsilon: 1e-6),
            reason: 'frame $i',
          );
        }
      });

      testWidgets(
        'an island that a resolve below the container moves, after the '
        "container's own, never slides, in the frame it moves or after",
        (
          tester,
        ) async {
          // Under a box of fixed size the shift lays out nothing above it:
          // the container is not laid out again.
          for (final bounded in [false, true]) {
            MotionClock.debugReset();
            final shift = ValueNotifier<double>(0);
            addTearDown(shift.dispose);
            final late = _LateShift(
              shift: shift,
              child: _island('b', width: 44),
            );
            await tester.pumpWidget(const SizedBox());
            await tester.pumpWidget(
              _app(
                GlassContainer(
                  spacing: 12,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _island('a', width: 44),
                      const SizedBox(width: 8),
                      if (bounded)
                        SizedBox(width: 244, height: 44, child: late)
                      else
                        late,
                    ],
                  ),
                ),
              ),
            );
            await tester.pump();
            for (var i = 1; i <= 6; i++) {
              if (i.isOdd) shift.value = i * 10.0;
              tester.binding.scheduleFrame();
              await tester.pump(glassPumpStep);
              expect(
                _boxOf(tester, 'b').left,
                52 + (i.isOdd ? i : i - 1) * 10.0,
              );
              expect(
                _frameOf(tester, 'b').rect,
                isNull,
                reason: 'bounded: $bounded, frame $i',
              );
            }
          }
        },
      );

      for (final idle in [false, true]) {
        testWidgets('a container its parent moved without laying it out or '
            'painting it, that then grows around its islands'
            '${idle ? ' after an idle frame' : ''}, grows from where its '
            'capsule stood', (tester) async {
          final ids = ValueNotifier(['b', 'c']);
          addTearDown(ids.dispose);
          final moved = ValueNotifier<double>(0);
          addTearDown(moved.dispose);
          await tester.pumpWidget(
            _app(
              ValueListenableBuilder(
                valueListenable: moved,
                builder: (context, moved, child) =>
                    Transform.translate(offset: Offset(moved, 0), child: child),
                child: RepaintBoundary(
                  child: SizedBox(
                    width: 400,
                    height: 100,
                    child: Align(
                      alignment: Alignment.topRight,
                      child: ValueListenableBuilder(
                        valueListenable: ids,
                        builder: (context, ids, _) => GlassContainer(
                          spacing: 12,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final id in ids)
                                GlassIsland(
                                  key: ValueKey(id),
                                  id: id,
                                  union: 'capsule',
                                  child: const SizedBox(width: 44, height: 44),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          for (var i = 1; i <= 3; i++) {
            moved.value = i * 20.0;
            await tester.pump(glassPumpStep);
          }
          // The capsule's body as it draws now, swell included, globally.
          Rect body() {
            final bodies = find
                .descendant(
                  of: find.byType(GlassContainer),
                  matching: find.byType(GlassSurface),
                )
                .evaluate()
                .where(
                  (element) =>
                      element.findAncestorWidgetOfExactType<GlassIsland>() ==
                      null,
                )
                .map((element) => (element.widget as GlassSurface).frame!.value)
                .where((frame) => frame.opacity > 0)
                .single;
            final rect = bodies.rect!.shift(
              tester.getRect(find.byType(GlassContainer)).topLeft,
            );
            return Rect.fromCenter(
              center: rect.center,
              width: rect.width * bodies.scaleX,
              height: rect.height * bodies.scaleY,
            );
          }

          if (idle) {
            tester.binding.scheduleFrame();
            await tester.pump(glassPumpStep);
          }
          final stood = body();
          ids.value = ['a', 'b', 'c'];
          await tester.pump();
          expect(body(), rectMoreOrLessEquals(stood, epsilon: 1e-6));
          for (var i = 0; i < 10; i++) {
            await tester.pump(glassPumpStep);
            final now = body();
            expect(
              now.right,
              moreOrLessEquals(stood.right, epsilon: 1e-6),
              reason: 'frame $i',
            );
            expect(now.left, lessThan(stood.left), reason: 'frame $i');
          }
        });
      }
    });
  }
}
