// An app's floating action cluster on the public island API: one button
// that expands into a column of actions above it and folds back. Friction
// ids (F1, F2, ...) are the ranked list in the bars-on-public-islands plan.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scenario_support.dart';

const double _button = 48;
const _actions = ['camera', 'photo', 'file'];

/// The container's default spring spelled out by hand: response 0.5,
/// damping 0.7, critically damped under Reduce Motion.
const _containerSpring = Spring.response(
  0.5,
  dampingRatio: 0.7,
  reduced: Spring.response(0.5),
);

class const ActionCluster({
  /// The space between two buttons of the column.
  final double gap = 8,

  /// Whether the container wraps the column and sits at the bottom of the
  /// room, so it grows upward as the cluster opens, rather than filling the
  /// room with the column at its bottom.
  final bool wraps = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<ActionCluster> createState() => ActionClusterState();
}

class ActionClusterState() extends State<ActionCluster> {
  bool open = false;

  void toggle() => setState(() => open = !open);

  Widget _island(String id) => GlassIsland(
    key: ValueKey(id),
    id: id,
    interactive: true,
    child: SizedBox(
      key: ValueKey('content-$id'),
      width: _button,
      height: _button,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (open)
          for (final id in _actions) ...[
            _island(id),
            SizedBox(height: widget.gap),
          ],
        _island('main'),
      ],
    );
    const bottom = Alignment.bottomCenter;
    return scenarioApp(
      SizedBox(
        width: 128,
        height: 300,
        child: widget.wraps
            ? Align(
                alignment: bottom,
                child: GlassContainer(spacing: 12, child: column),
              )
            : GlassContainer(
                spacing: 12,
                child: Align(alignment: bottom, child: column),
              ),
      ),
    );
  }
}

ActionClusterState _cluster(WidgetTester tester) =>
    tester.state<ActionClusterState>(find.byType(ActionCluster));

void main() {
  testWidgets('expanding on the default container animation: every action '
      'grows out of the main button, the farthest through the ones between '
      '(transitive), and the main button swells and is kicked toward them', (
    tester,
  ) async {
    await tester.pumpWidget(const ActionCluster());
    await tester.pump();
    final main = tester.getRect(find.byKey(const ValueKey('main')));
    _cluster(tester).toggle();
    await tester.pump();
    for (final id in _actions) {
      final body = islandOf(tester, id)!.rect;
      expect(body.width, lessThan(_button / 2), reason: id);
      expect(main.inflate(_button).contains(body.center), isTrue, reason: id);
    }
    var swell = 1.0;
    var lift = 0.0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
      final body = islandOf(tester, 'main')!;
      if (body.swell > swell) swell = body.swell;
      final box = tester.getRect(find.byKey(const ValueKey('main')));
      final drawn = body.rect;
      if (box.center.dy - drawn.center.dy > lift) {
        lift = box.center.dy - drawn.center.dy;
      }
    }
    expect(swell, greaterThan(1.05));
    expect(lift, greaterThan(1));
    expect(tester.getRect(find.byKey(const ValueKey('main'))), main);
    await tester.pumpAndSettle();
    for (final id in _actions) {
      expect(islandOf(tester, id)!.frame.rect, isNull);
    }
  });

  testWidgets('inside withGlassContainerAnimation an insert holds for its '
      'stagger and the main button swells; the container spring spelled out '
      'in withSpring is an app spring, with neither', (tester) async {
    for (final containers in [true, false]) {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const ActionCluster());
      await tester.pump();
      if (containers) {
        withGlassContainerAnimation(() => _cluster(tester).toggle());
      } else {
        withSpring(_containerSpring, () => _cluster(tester).toggle());
      }
      await tester.pump();
      var swell = 1.0;
      for (var i = 0; i < 40; i++) {
        await tester.pump(glassPumpStep);
        if (i == 8) {
          final opacity = islandOf(tester, 'file')!.opacity;
          expect(opacity, containers ? 0 : greaterThan(0), reason: '$i');
        }
        final body = islandOf(tester, 'main')!;
        if (body.swell > swell) swell = body.swell;
      }
      expect(swell, containers ? greaterThan(1.05) : 1);
    }
  });

  testWidgets('folding: every action shrinks into the main button, drawn by '
      'the container from an image of its content (one snapshot per action)', (
    tester,
  ) async {
    await tester.pumpWidget(const ActionCluster());
    await tester.pump();
    _cluster(tester).toggle();
    await tester.pumpAndSettle();
    final main = tester.getRect(find.byKey(const ValueKey('main')));
    _cluster(tester).toggle();
    await tester.pump();
    await tester.pumpMotionFrames(2);
    final leaving = tester.probeGlassContainer().shownByContainer;
    expect(leaving, hasLength(_actions.length));
    await tester.pumpMotionFrames(20);
    for (final body in tester.probeGlassContainer().shownByContainer) {
      expect(main.inflate(8).contains(body.rect.center), isTrue);
    }
    await tester.pumpAndSettle();
    expect(tester.probeGlassContainer().shownByContainer, isEmpty);
  });

  testWidgets('folding while it expands: an action already showing turns '
      'around from where it is drawn, with no jump', (tester) async {
    await tester.pumpWidget(const ActionCluster());
    await tester.pump();
    _cluster(tester).toggle();
    await tester.pump();
    await tester.pumpMotionFrames(14);
    final drawn = islandOf(tester, 'file')!.rect;
    final shown = islandOf(tester, 'file')!.opacity;
    expect(shown, greaterThan(0.1));
    _cluster(tester).toggle();
    await tester.pump();
    final leaving = tester.probeGlassContainer().shownByContainer.where(
      (body) => (body.rect.center - drawn.center).distance < 1,
    );
    expect(leaving.single.opacity, moreOrLessEquals(shown, epsilon: 0.05));
  });

  testWidgets('folding while an action still holds for its stagger, unseen: '
      'as on iOS, it snaps to its full state where it rests and shrinks '
      'into the main button from there (islands passport, interruption, iOS '
      '27.2 simulator)', (tester) async {
    await tester.pumpWidget(const ActionCluster());
    await tester.pump();
    final main = tester.getRect(find.byKey(const ValueKey('main')));
    _cluster(tester).toggle();
    await tester.pump();
    await tester.pumpMotionFrames(14);
    expect(islandOf(tester, 'camera')!.opacity, 0);
    final rest = tester.getRect(find.byKey(const ValueKey('camera')));
    _cluster(tester).toggle();
    await tester.pump();
    final full = tester.probeGlassContainer().shownByContainer.where(
      (body) => body.rect == rest,
    );
    expect(full.single.opacity, 1);
    await tester.pumpMotionFrames(20);
    final shrunk = tester.probeGlassContainer().shownByContainer.reduce(
      (a, b) => a.rect.top < b.rect.top ? a : b,
    );
    expect(main.inflate(8).contains(shrunk.rect.center), isTrue);
    expect(shrunk.opacity, lessThan(0.5));
  });

  testWidgets('actions placed beyond the spacing, so their glass does not '
      'fuse at rest, no longer grow out of the main button: the reach to '
      'grow from and the distance to fuse at are one knob (F9)', (
    tester,
  ) async {
    await tester.pumpWidget(const ActionCluster(gap: 16));
    await tester.pump();
    _cluster(tester).toggle();
    await tester.pump();
    final camera = tester.getRect(find.byKey(const ValueKey('camera')));
    final body = islandOf(tester, 'camera')!.rect;
    expect(body.center, camera.center);
    expect(body.width, greaterThanOrEqualTo(_button));
    expect(islandOf(tester, 'camera')!.opacity, lessThan(0.2));
  });

  testWidgets('a container that wraps the cluster, growing upward as it '
      'opens and shrinking as it folds, draws its glass where one that fills '
      'the room does: the actions grow out of the main button where it '
      'stands and shrink back into it, turning back where they are drawn, '
      'and the main button, which stays on screen, does not slide', (
    tester,
  ) async {
    // Each frame's drawn bodies, globally: the islands' own, then the
    // container's, top to bottom.
    Future<List<List<Rect?>>> run({required bool wraps}) async {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(ActionCluster(wraps: wraps));
      await tester.pump();
      final frames = <List<Rect?>>[];
      void record() => frames.add([
        for (final id in ['main', ..._actions])
          if (find.byKey(ValueKey(id)).evaluate().isNotEmpty)
            islandOf(tester, id)?.rect,
        ...<Rect>[
          for (final body in tester.probeGlassContainer().shownByContainer)
            body.rect,
        ]..sort((a, b) => a.top.compareTo(b.top)),
      ]);
      // Open, fold, open again, then fold and open once more while the
      // actions still shrink.
      for (final (frameCount, settles) in [
        (30, true),
        (30, true),
        (0, true),
        (8, false),
        (30, true),
      ]) {
        _cluster(tester).toggle();
        await tester.pump();
        record();
        for (var i = 0; i < frameCount; i++) {
          await tester.pump(glassPumpStep);
          record();
        }
        if (settles) await tester.pumpAndSettle();
      }
      return frames;
    }

    final fills = await run(wraps: false);
    final wraps = await run(wraps: true);
    expect(wraps, hasLength(fills.length));
    for (var i = 0; i < fills.length; i++) {
      expect(wraps[i], hasLength(fills[i].length), reason: 'frame $i');
      for (var j = 0; j < fills[i].length; j++) {
        final (a, b) = (wraps[i][j]!, fills[i][j]!);
        expect(
          (a.center - b.center).distance +
              (a.width - b.width).abs() +
              (a.height - b.height).abs(),
          lessThan(0.01),
          reason: 'frame $i, body $j: $a, filling $b',
        );
      }
    }
  });
}
