// An island on the body of a control: what the control's own motion does to
// the body, and what the container's changes do to the island, together.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scenarios/scenario_support.dart';

const _container = Key('container');

typedef _Bodies = ({
  /// How far the bodies stand inside their islands.
  EdgeInsets inset,
  bool carriesChild,
});

/// Two islands, `a` and `b`, of which each is there while [shown] has it, `b`
/// at [bAt]: plain ones, or, with [live], islands on bodies of the same size
/// and place inside larger boxes. In a MotionLayout when [slides].
class const _Pair({
  required final Set<String> shown,
  final Rect bAt = const Rect.fromLTWH(180, 100, 60, 44),
  final _Bodies? live,
  final bool slides = false,
}) extends StatelessWidget {
  static const _aAt = Rect.fromLTWH(60, 100, 112, 44);

  Widget _island(String id, Rect at) {
    final live = this.live;
    if (live == null) {
      return Positioned.fromRect(
        key: ValueKey(id),
        rect: at,
        child: GlassIsland(id: id, child: const SizedBox.expand()),
      );
    }
    return Positioned.fromRect(
      key: ValueKey(id),
      rect: live.inset.inflateRect(at),
      child: _Control(
        id: id,
        body: live.inset.topLeft & at.size,
        carriesChild: live.carriesChild,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final islands = [
      if (shown.contains('a')) _island('a', _aAt),
      if (shown.contains('b')) _island('b', bAt),
    ];
    return scenarioApp(
      GlassContainer(
        key: _container,
        spacing: 12,
        child: SizedBox.expand(
          child: slides
              ? MotionLayout(
                  layoutBuilder: (context, children) =>
                      Stack(children: children),
                  children: islands,
                )
              : Stack(children: islands),
        ),
      ),
      prefersCrossFade: false,
    );
  }
}

class const _Control({
  required final String id,
  required final Rect body,
  required final bool carriesChild,
}) extends StatefulWidget {
  @override
  State<_Control> createState() => _ControlState();
}

class _ControlState() extends State<_Control> {
  late final frame = MotionSignal(
    GlassFrame(rect: widget.body),
    clock: MotionClockScope.of(context),
  );
  late final MotionSelection<GlassFrame> _body = MotionSelection(
    () => frame.value,
    clock: frame.clock,
  );

  @override
  Widget build(BuildContext context) => GlassIsland.live(
    id: widget.id,
    frame: _body,
    carriesChild: widget.carriesChild,
    child: const SizedBox.expand(),
  );
}

typedef _Drawn = ({Rect rect, double opacity, double blur});

void main() {
  List<_Drawn> drawn(WidgetTester tester) =>
      [
        for (final body
            in tester.probeGlassContainer(find.byKey(_container)).bodies)
          if (body.isShown)
            (rect: body.rect, opacity: body.opacity, blur: body.frame.blur),
      ]..sort((x, y) {
        final byLeft = x.rect.left.compareTo(y.rect.left);
        return byLeft != 0 ? byLeft : x.rect.right.compareTo(y.rect.right);
      });

  /// What shows in each frame as [states] follow one another.
  Future<List<List<_Drawn>>> run(
    WidgetTester tester,
    List<(Set<String> shown, Rect? bAt)> states, {
    required int every,
    required _Bodies? live,
    required bool slides,
  }) async {
    await tester.pumpWidget(const SizedBox());
    MotionClock.debugReset();
    final frames = <List<_Drawn>>[];
    for (final (i, (shown, bAt)) in states.indexed) {
      final pair = bAt == null
          ? _Pair(shown: shown, live: live, slides: slides)
          : _Pair(shown: shown, bAt: bAt, live: live, slides: slides);
      if (i == 0) {
        await tester.pumpWidget(pair);
        await tester.settleMotion();
        continue;
      }
      await tester.pumpWidget(pair);
      for (var j = 0; j < every; j++) {
        frames.add(drawn(tester));
        await tester.pump(glassPumpStep);
      }
    }
    return frames;
  }

  const inset = EdgeInsets.fromLTRB(10, 6, 24, 2);
  const both = {'a', 'b'};
  const near = Rect.fromLTWH(180, 100, 60, 44);
  const far = Rect.fromLTWH(180, 170, 60, 44);
  for (final (name, states, every, slides) in [
    (
      'comes and goes',
      [
        ({'a'}, null),
        (both, null),
        ({'a'}, null),
      ],
      60,
      false,
    ),
    (
      'goes on its way in, and comes back on its way out',
      [
        ({'a'}, null),
        (both, null),
        ({'a'}, null),
        (both, null),
      ],
      8,
      false,
    ),
    (
      'goes with the MotionLayout that keeps it',
      [
        (both, null),
        ({'a'}, null),
      ],
      60,
      true,
    ),
    (
      'goes on its way in with the MotionLayout that keeps it',
      [
        ({'a'}, null),
        (both, null),
        ({'a'}, null),
      ],
      8,
      true,
    ),
    ('moves', [(both, near), (both, far)], 60, false),
  ]) {
    testWidgets('an island on a body in a part of its box $name as an island '
        "of the body's size does", (tester) async {
      final plain = await run(
        tester,
        states,
        every: every,
        live: null,
        slides: slides,
      );
      for (final carriesChild in [true, false]) {
        final live = await run(
          tester,
          states,
          every: every,
          live: (inset: inset, carriesChild: carriesChild),
          slides: slides,
        );
        for (final (i, frame) in plain.indexed) {
          final where = 'frame $i, carries: $carriesChild\n${live[i]}\n$frame';
          expect(live[i], hasLength(frame.length), reason: where);
          for (final (j, body) in frame.indexed) {
            expect(
              live[i][j].rect,
              rectMoreOrLessEquals(body.rect, epsilon: 0.2),
              reason: where,
            );
            expect(
              live[i][j].opacity,
              moreOrLessEquals(body.opacity, epsilon: 1e-3),
              reason: where,
            );
            expect(
              live[i][j].blur,
              moreOrLessEquals(body.blur, epsilon: 1e-2),
              reason: where,
            );
          }
        }
      }
    });
  }

  testWidgets("its owner's motion moves the body at rest and on its way", (
    tester,
  ) async {
    await tester.pumpWidget(
      const _Pair(
        shown: {'a'},
        live: (inset: inset, carriesChild: true),
      ),
    );
    await tester.settleMotion();
    final control = tester.state<_ControlState>(find.byType(_Control));
    final rest = drawn(tester).single.rect;
    control.frame.write(
      control.frame.clock.now,
      GlassFrame(rect: control.widget.body.shift(const Offset(5, 0))),
    );
    await tester.pump(glassPumpStep);
    expect(
      drawn(tester).single.rect,
      rectMoreOrLessEquals(rest.shift(const Offset(5, 0)), epsilon: 1e-3),
    );
  });
}
