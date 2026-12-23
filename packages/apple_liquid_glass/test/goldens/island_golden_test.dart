@Tags(['golden'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart' show AsyncCallback;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/capturing_view.dart';
import 'golden_grid.dart';

const _island = 44.0;
const _unionGap = 8.0;
const _fusedGap = 6.0;
const _spacing = 16.0;
const _cellSize = Size(240, 100);

/// What a row shows: the islands at rest, or the third island coming in,
/// held [at] seconds after the change on the container's own animation.
enum _Moment(final String label, final double at) {
  rest('rest', 0),
  matched('matched 0.375 s', 0.375),
  materialize('materialize 0.15 s', 0.15),
}

const _columns = [
  ('liquid', LiquidGlassRenderer(), Brightness.light),
  ('liquid', LiquidGlassRenderer(), Brightness.dark),
  ('fake', FakeGlassRenderer(), Brightness.light),
  ('fake', FakeGlassRenderer(), Brightness.dark),
  ('flat', FlatGlassRenderer(), Brightness.light),
  ('flat', FlatGlassRenderer(), Brightness.dark),
];

void main() {
  setUpAll(loadGoldenFont);

  testWidgets(
    'a union with a fused neighbour at rest, and a neighbour growing out of '
    'it and materializing, held mid-flight, on each renderer',
    (tester) async {
      await expectGoldenGrid(
        tester,
        'goldens/island_moments.png',
        cellSize: _cellSize,
        columns: [
          for (final (name, _, brightness) in _columns)
            '$name ${brightness.name}',
        ],
        rows: {
          for (final moment in _Moment.values)
            moment.label: [
              for (final (_, renderer, brightness) in _columns)
                _cell(
                  tester,
                  moment,
                  renderer: renderer,
                  brightness: brightness,
                ),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );
}

GoldenCell _cell(
  WidgetTester tester,
  _Moment moment, {
  required GlassRenderer renderer,
  required Brightness brightness,
}) {
  final clock = moment == _Moment.rest ? null : ManualMotionClock();
  return GoldenCell(
    brightness: brightness,
    renderer: renderer,
    clock: clock,
    child: _Scene(
      transition: moment == _Moment.materialize
          ? GlassIslandTransition.materialize
          : GlassIslandTransition.matched,
      comes: moment != _Moment.rest,
    ),
    act: switch (clock) {
      final clock? => (tester) => _holdComing(tester, clock, moment),
      null => null,
    },
    verify: moment == _Moment.rest
        ? () => _verifyRest(tester)
        : () => _verifyHeld(tester, moment),
  );
}

/// Makes the change and runs [clock] to [moment].
Future<AsyncCallback?> _holdComing(
  WidgetTester tester,
  ManualMotionClock clock,
  _Moment moment,
) async {
  final view = tester.widget<View>(find.byType(View)).view as CapturingView;
  final scene = tester.state<_SceneState>(find.byType(_Scene));
  Future<void> frame() async {
    clock.advanceTo(clock.now + 1 / clock.frameRate);
    await tester.pump();
    await view.rastered();
  }

  scene.start();
  await tester.pump();
  await loadGlass(tester);
  for (var i = 0; !clock.isSettled; i++) {
    if (i > 600) fail('The islands do not rest before the change.');
    await frame();
  }
  scene.bring();
  await tester.pump();
  await view.rastered();
  for (var i = (moment.at * clock.frameRate).round(); i > 0; i--) {
    await frame();
  }
  return null;
}

/// Checks that the coming island stands where [moment] has it.
void _verifyHeld(WidgetTester tester, _Moment moment) {
  final probe = tester.probeGlassContainer();
  final coming = probe.island(_third)!;
  expect(coming.opacity, inExclusiveRange(0.05, 0.95), reason: '$coming');
  switch (moment) {
    case _Moment.matched:
      final partner = probe.unions.single.scaledRect.width;
      expect(
        (partner - (_island * 2 + _unionGap)).abs(),
        greaterThan(1),
        reason: 'the union it grew out of swells and settles: $partner',
      );
      final content = tester.getRect(
        find.descendant(of: _third, matching: find.byType(SizedBox)).first,
      );
      expect(
        content.width,
        lessThan(_island * 0.9),
        reason: "its content grows with its presence: $content",
      );
    case _Moment.materialize:
      expect(coming.swell, greaterThan(1.01), reason: 'settles: $coming');
    case _Moment.rest:
      break;
  }
}

void _verifyRest(WidgetTester tester) {
  final probe = tester.probeGlassContainer();
  expect(probe.unions, hasLength(1));
  final third = probe.island(_third)!;
  expect(third.opacity, 1);
  expect(third.swell, 1);
}

const _thirdKey = ValueKey('c');

final _third = find.descendant(
  of: find.byKey(_thirdKey),
  matching: find.byType(GlassIsland),
);

/// A union of two islands, A and B, and a third, C, close enough to fuse
/// with it, in a container; with [comes], the container is absent until
/// [_SceneState.start] and C's place empty until [_SceneState.bring] brings
/// it in by [transition], so only C and the union it grows out of move.
class const _Scene({
  required final GlassIslandTransition transition,
  required final bool comes,
}) extends StatefulWidget {
  @override
  State<_Scene> createState() => _SceneState();
}

class _SceneState() extends State<_Scene> {
  late bool _started = !widget.comes;
  late bool _third = !widget.comes;

  void start() => setState(() => _started = true);

  void bring() => setState(() => _third = true);

  @override
  Widget build(BuildContext context) {
    if (!_started) return const SizedBox.shrink();
    return GlassContainer(
      spacing: _spacing,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _Island('a', union: 'ab'),
          const SizedBox(width: _unionGap),
          const _Island('b', union: 'ab'),
          const SizedBox(width: _fusedGap),
          if (_third)
            _Island('c', key: _thirdKey, transition: widget.transition)
          else
            const SizedBox(width: _island),
        ],
      ),
    );
  }
}

class const _Island(
  final String name, {
  final Object? union,
  final GlassIslandTransition transition = GlassIslandTransition.matched,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassIsland(
    id: name,
    union: union,
    transition: transition,
    child: SizedBox.square(
      dimension: _island,
      child: Center(child: Text(name.toUpperCase())),
    ),
  );
}
