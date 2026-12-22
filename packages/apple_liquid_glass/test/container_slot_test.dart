// Containers that take a slot in turns: the islands of one grow out of the
// islands of the other, as in a change of one container.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/surfaces/container_slot.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _own = Key('own');
const _page = Key('page');

// A capsule and a circle, as a tab bar has them, and a field and a button, as
// a chat has them.
const _tabs = {
  #tabs: Rect.fromLTWH(20, 500, 260, 60),
  #search: Rect.fromLTWH(292, 500, 60, 60),
};
const _line = {
  #field: Rect.fromLTWH(16, 510, 270, 50),
  #send: Rect.fromLTWH(296, 510, 50, 50),
};

typedef _Islands = Map<Object, Rect>;

/// The islands of a bar and of a line in its place, which it turns into and
/// back: in two containers of one slot, or, [together], in one container.
class const _Turns({
  final bool together = false,
  final Set<Object> united = const {},
}) extends StatefulWidget {
  @override
  State<_Turns> createState() => _TurnsState();
}

class _TurnsState() extends State<_Turns> {
  final shown = ValueNotifier<double>(1);
  late final turns = SlotTurns(
    clock: MotionClockScope.of(context),
    shown: shown,
  );
  bool open = false;

  void turn() => setState(() {
    open = !open;
    turns.showOwn(shown: !open);
  });

  @override
  void dispose() {
    shown.dispose();
    super.dispose();
  }

  Widget _container(Key key, GlassContainerSlot? slot, _Islands islands) =>
      Positioned.fill(
        child: GlassContainer(
          key: key,
          slot: slot,
          spacing: 12,
          child: Stack(
            children: [
              for (final MapEntry(key: id, value: rect) in islands.entries)
                Positioned.fromRect(
                  key: ValueKey(id),
                  rect: rect,
                  child: GlassIsland(
                    id: id,
                    union: widget.united.contains(id) ? #union : null,
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      if (widget.together)
        _container(_own, null, open ? _line : _tabs)
      else ...[
        _container(_own, turns.own, _tabs),
        if (open) _container(_page, turns.ofPages, _line),
      ],
    ],
  );
}

typedef _Drawn = ({Rect rect, double opacity, double blur});

void main() {
  _TurnsState state(WidgetTester tester) => tester.state(find.byType(_Turns));

  Future<void> pump(
    WidgetTester tester,
    _Turns turns, {
    GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  }) async {
    await tester.pumpWidget(const SizedBox());
    MotionClock.debugReset();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(traits: traits, child: turns),
      ),
    );
    await tester.settleMotion();
  }

  List<_Drawn> drawnBy(WidgetTester tester, Key key) => [
    if (find.byKey(key).evaluate().isNotEmpty)
      for (final body in tester.probeGlassContainer(find.byKey(key)).bodies)
        if (body.isShown)
          (rect: body.rect, opacity: body.opacity, blur: body.frame.blur),
  ];

  List<_Drawn> drawn(WidgetTester tester) =>
      [...drawnBy(tester, _own), ...drawnBy(tester, _page)]..sort(
        (a, b) => a.rect.left != b.rect.left
            ? a.rect.left.compareTo(b.rect.left)
            : a.rect.right.compareTo(b.rect.right),
      );

  /// What shows in each frame as [turns] turns at each frame of [at].
  Future<List<List<_Drawn>>> run(
    WidgetTester tester,
    _Turns turns, {
    required List<int> at,
    GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  }) async {
    await pump(tester, turns, traits: traits);
    final frames = <List<_Drawn>>[];
    for (var i = 0; i < at.last + 60; i++) {
      if (at.contains(i)) state(tester).turn();
      await tester.pump(glassPumpStep);
      frames.add(drawn(tester));
    }
    return frames;
  }

  for (final (name, at, united, traits) in [
    ('takes the slot', [0], <Object>{}, const GlassTraitsOverrideData()),
    (
      'takes the slot and gives it back',
      [0, 70],
      <Object>{},
      const GlassTraitsOverrideData(),
    ),
    (
      'gives the slot back on its way',
      [0, 9],
      <Object>{},
      const GlassTraitsOverrideData(),
    ),
    (
      'turns on its way twice',
      [0, 9, 14],
      <Object>{},
      const GlassTraitsOverrideData(),
    ),
    (
      'takes the slot with a union',
      [0, 70],
      <Object>{#field, #send},
      const GlassTraitsOverrideData(),
    ),
    (
      'takes the slot of a union',
      [0, 70],
      <Object>{#tabs, #search},
      const GlassTraitsOverrideData(),
    ),
    (
      'takes the slot under Reduce Motion',
      [0, 9],
      <Object>{},
      const GlassTraitsOverrideData(reduceMotion: true),
    ),
    (
      'takes the slot under Prefer Cross-Fade',
      [0, 70],
      <Object>{},
      const GlassTraitsOverrideData(
        reduceMotion: true,
        prefersCrossFade: true,
      ),
    ),
  ]) {
    testWidgets('a container that $name draws as one container', (
      tester,
    ) async {
      final one = await run(
        tester,
        _Turns(together: true, united: united),
        at: at,
        traits: traits,
      );
      final two = await run(
        tester,
        _Turns(united: united),
        at: at,
        traits: traits,
      );
      for (final (i, frame) in one.indexed) {
        expect(
          two[i],
          hasLength(frame.length),
          reason: 'frame $i\n${two[i]}\n$frame',
        );
        for (final (j, body) in frame.indexed) {
          final other = two[i][j];
          final reason = 'body $j of frame $i:\n$other\n$body';
          expect(
            other.rect,
            rectMoreOrLessEquals(body.rect, epsilon: 1e-2),
            reason: reason,
          );
          expect(
            other.opacity,
            moreOrLessEquals(body.opacity, epsilon: 1e-3),
            reason: reason,
          );
          expect(
            other.blur,
            moreOrLessEquals(body.blur, epsilon: 1e-2),
            reason: reason,
          );
        }
      }
    });
  }
}
