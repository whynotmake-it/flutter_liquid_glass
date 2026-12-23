// A container's islands change in a frame's later resolve rounds too: a
// view rebuilt in a resolve round, as a bar rebuilds on a change it hears
// there, or a paint transform a motion moves. The container draws what
// such a round leaves in that frame.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scenarios/scenario_support.dart';

/// Runs [onResolve] in the second resolve round of the frame after
/// [trigger] notifies: its first round only lays it out again, so the
/// container has resolved before it runs.
class const _LateRound({
  required final Listenable trigger,
  required final VoidCallback onResolve,
}) extends LeafRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLateRound(trigger, onResolve);
}

class _RenderLateRound(
  final Listenable _trigger,
  final VoidCallback _onResolve,
) extends RenderBox with MotionResolveHost {
  int _rounds = 0;

  void _fire() {
    _rounds = 2;
    markNeedsLayout();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _trigger.addListener(_fire);
  }

  @override
  void detach() {
    _trigger.removeListener(_fire);
    super.detach();
  }

  @override
  void performLayout() {
    size = constraints.smallest;
    if (_rounds > 0) scheduleResolve();
  }

  @override
  void resolve() {
    if (--_rounds == 0) {
      _onResolve();
    } else {
      markNeedsLayout();
    }
  }
}

/// Moves its child [shift] points right in paint alone: its paint
/// transform follows, its layout does not.
class const _PaintShift({
  required final ValueListenable<double> shift,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPaintShift(shift);
}

class _RenderPaintShift(final ValueListenable<double> _shift)
    extends RenderProxyBox {
  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _shift.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _shift.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      super.paint(context, offset + Offset(_shift.value, 0));

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(_shift.value, 0, 0, 1);
}

/// Islands 'a' and 'b' 8 points apart, 'b' shifted by [shift] in paint
/// alone; one union when [union].
Widget _shifted(
  ValueListenable<double> shift, {
  bool union = false,
  Widget? late,
}) => scenarioApp(
  Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ?late,
      GlassContainer(
        spacing: 12,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _island('a', union: union),
            const SizedBox(width: 8),
            _PaintShift(
              shift: shift,
              child: _island('b', union: union),
            ),
          ],
        ),
      ),
    ],
  ),
);

Widget _island(String id, {bool union = false}) => GlassIsland(
  key: ValueKey(id),
  id: id,
  union: union ? 'u' : null,
  child: const SizedBox(width: 44, height: 44),
);

/// The body island [id] draws of its own, in its box.
GlassFrame _own(WidgetTester tester, String id) =>
    _drawn(tester).islands[tester.element(find.byKey(ValueKey(id)))]!;

GlassContainerDrawing _drawn(WidgetTester tester) => GlassContainer.debugDrawn(
  tester.element(find.byType(GlassContainer)),
);

Rect _inContainer(WidgetTester tester, String id) => tester
    .getRect(find.byKey(ValueKey(id)))
    .shift(-tester.getTopLeft(find.byType(GlassContainer)));

void main() {
  testWidgets('an island a view rebuilt in a later resolve round removes '
      'inside withoutAnimation is gone in that frame and stays gone: a lone '
      "island leaves no body, a member's union body stands around the member "
      'left', (tester) async {
    for (final union in [false, true]) {
      MotionClock.debugReset();
      final trigger = ChangeNotifier();
      addTearDown(trigger.dispose);
      var show = true;
      Element? view;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        scenarioApp(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _LateRound(
                trigger: trigger,
                onResolve: () => withoutAnimation(() {
                  show = false;
                  view!.markNeedsBuild();
                }),
              ),
              LayoutBuilder(
                builder: (context, _) {
                  view = context as Element;
                  return GlassContainer(
                    spacing: 12,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final id in ['a', 'b'])
                          if (show || id == 'b')
                            GlassIsland(
                              key: ValueKey(id),
                              id: id,
                              union: union ? 'u' : null,
                              child: const SizedBox(width: 44, height: 44),
                            ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      expect(_drawn(tester).unions, hasLength(union ? 1 : 0));

      trigger.notifyListeners();
      for (var i = 0; i < 4; i++) {
        await tester.pump(i == 0 ? Duration.zero : glassPumpStep);
        expect(find.byKey(const ValueKey('a')), findsNothing);
        final drawn = _drawn(tester);
        expect(drawn.leaving, isEmpty, reason: 'union: $union, frame $i');
        if (union) {
          expect(
            drawn.unions.single.rect,
            _inContainer(tester, 'b'),
            reason: 'frame $i',
          );
        } else {
          expect(drawn.unions, isEmpty);
          expect(drawn.islands.values.single.rect, isNull, reason: 'frame $i');
        }
      }
    }
  });

  testWidgets('an island moved by a paint transform alone is read in the '
      "container's resolve: inside withoutAnimation it draws at its new place "
      "in that frame, its own body or its union's; with no transaction it "
      "slides from where it stood on the container's spring, from its first "
      'frame', (tester) async {
    for (final union in [false, true]) {
      for (final cut in [true, false]) {
        MotionClock.debugReset();
        final shift = ValueNotifier<double>(0);
        addTearDown(shift.dispose);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_shifted(shift, union: union));
        await tester.pump();
        final box = _inContainer(tester, 'b');
        if (cut) {
          withoutAnimation(() => shift.value = 40);
        } else {
          shift.value = 40;
        }
        await tester.pump();
        final now = _inContainer(tester, 'b');
        expect(now, box.shift(const Offset(40, 0)));
        final reason = 'union: $union, cut: $cut';
        if (union) {
          final body = _drawn(tester).unions.single.rect!;
          expect(
            body.right,
            cut ? now.right : box.right,
            reason: reason,
          );
          if (cut) continue;
          await tester.pump(glassPumpStep);
          expect(
            _drawn(tester).unions.single.rect!.right,
            allOf(greaterThan(box.right), lessThan(now.right)),
            reason: reason,
          );
          continue;
        }
        final own = _own(tester, 'b').rect;
        if (cut) {
          expect(own, isNull, reason: reason);
          continue;
        }
        expect(own, const Offset(-40, 0) & box.size, reason: reason);
        await tester.pump(glassPumpStep);
        expect(
          _own(tester, 'b').rect!.left,
          allOf(greaterThan(-40), lessThan(0)),
          reason: reason,
        );
        await tester.pumpAndSettle();
        expect(_own(tester, 'b').rect, isNull, reason: reason);
      }
    }
  });

  testWidgets('an island a later resolve round moves by a paint transform, '
      "after the container's own, draws at its new place in that frame and "
      'stays there: the frames after do not slide it from where it stood', (
    tester,
  ) async {
    final shift = ValueNotifier<double>(0);
    addTearDown(shift.dispose);
    final trigger = ChangeNotifier();
    addTearDown(trigger.dispose);
    await tester.pumpWidget(
      _shifted(
        shift,
        late: _LateRound(
          trigger: trigger,
          onResolve: () => withoutAnimation(() => shift.value = 40),
        ),
      ),
    );
    await tester.pump();
    final box = _inContainer(tester, 'b');
    trigger.notifyListeners();
    for (var i = 0; i < 4; i++) {
      await tester.pump(i == 0 ? Duration.zero : glassPumpStep);
      expect(_inContainer(tester, 'b'), box.shift(const Offset(40, 0)));
      expect(_own(tester, 'b').rect, isNull, reason: 'frame $i');
    }
  });
}
