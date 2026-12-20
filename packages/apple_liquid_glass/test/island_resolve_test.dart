import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/motion/widgets/matched.dart'
    show RenderMatched;
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'motion_laws/support/onset.dart' show pumpedSeconds;

final class const _Island(
  final String id,
  final Rect rect, {
  final Object? union,
  final LiquidShape shape = LiquidRoundedSuperellipse.capsule,
  final Glass glass = const Glass.regular(),
  final Widget child = const SizedBox.expand(),
}) {}

class const _Scene({
  required final List<_Island> islands,
  final bool reduceMotion = false,
  final bool reduceTransparency = false,
  final bool highContrast = false,
}) extends StatefulWidget {
  @override
  State<_Scene> createState() => _SceneState();
}

class _SceneState() extends State<_Scene> {
  late List<_Island> islands = widget.islands;

  void change(List<_Island> next) => setState(() => islands = next);

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: MotionTraitsOverride(
      reduceMotion: widget.reduceMotion,
      prefersCrossFade: false,
      child: MediaQuery(
        data: MediaQueryData(highContrast: widget.highContrast),
        child: GlassTraitsOverride(
          data: GlassTraitsOverrideData(
            reduceTransparency: widget.reduceTransparency,
          ),
          child: GlassTestScope(
            child: Align(
              alignment: Alignment.topLeft,
              child: GlassContainer(
                spacing: 40,
                child: SizedBox(
                  width: 600,
                  height: 400,
                  child: Stack(
                    children: [
                      for (final island in islands)
                        Positioned.fromRect(
                          key: ValueKey(island.id),
                          rect: island.rect,
                          child: GlassIsland(
                            id: island.id,
                            union: island.union,
                            shape: island.shape,
                            glass: island.glass,
                            child: island.child,
                          ),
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
}

_SceneState _scene(WidgetTester tester) =>
    tester.state<_SceneState>(find.byType(_Scene));

GlassFrame _frameOf(WidgetTester tester, String id) =>
    tester.probeGlassContainer().island(_island(id))!.frame;

Finder _island(String id) => find.descendant(
  of: find.byKey(ValueKey(id)),
  matching: find.byType(GlassIsland),
);

// Where an island's glass is seen, in the container's coordinates.
Rect _drawn(WidgetTester tester, String id) =>
    tester.probeGlassContainer().island(_island(id))!.scaledRect;

// The bodies the container draws leaving now, in the order their islands
// joined it.
List<GlassFrame> _ghosts(WidgetTester tester) => [
  for (final body in tester.probeGlassContainer().leaving)
    if (body.isShown) body.frame,
];

// The union bodies the container draws, with their glass.
List<(GlassFrame, Glass)> _unions(WidgetTester tester) => [
  for (final body in tester.widgetList<GlassSurface>(
    find.descendant(
      of: find.byType(GlassContainer),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is GlassSurface &&
            widget.frame is! MotionSelection<GlassFrame>,
      ),
    ),
  ))
    (body.frame!.value, body.glass),
];

// How fast the identity of an island flies now, in global coordinates.
RectVelocity _flightOf(WidgetTester tester, String id) => tester
    .renderObject<RenderMatched>(
      find
          .descendant(
            of: find.byKey(ValueKey(id)),
            matching: find.byType(Matched),
          )
          .first,
    )
    .participant
    .membership!
    .presented!
    .velocity;

// How fast [center] moves now: from its moves over the next two
// milliseconds, the change of speed between them taken out.
Future<Offset> _speed(WidgetTester tester, Offset Function() center) async {
  final at = [center()];
  for (var i = 0; i < 2; i++) {
    await tester.pump(const Duration(milliseconds: 1));
    at.add(center());
  }
  final first = (at[1] - at[0]) / 1e-3;
  final second = (at[2] - at[1]) / 1e-3;
  return first * 1.5 - second * 0.5;
}

void main() {
  testWidgets('islands that come in together all grow out of one partner, '
      'one reaching it through another that comes in with it, and shrink '
      'back into it as they leave together (islands passport, N to 1, iOS '
      '27.2 simulator: C 140 points from A and 30 beyond B)', (tester) async {
    const a = _Island('a', Rect.fromLTWH(0, 0, 80, 50));
    const b = _Island('b', Rect.fromLTWH(110, 0, 80, 50));
    const c = _Island('c', Rect.fromLTWH(220, 0, 80, 50));
    await tester.pumpWidget(const _Scene(islands: [a]));
    await tester.pump();
    _scene(tester).change(const [a, b, c]);
    await tester.pump();
    for (final id in ['b', 'c']) {
      final start = _drawn(tester, id);
      expect(start.center, a.rect.center, reason: id);
      expect(start.size, const Size(16, 10), reason: id);
    }
    await tester.pumpAndSettle();

    _scene(tester).change(const [a]);
    await tester.pump();
    expect(_ghosts(tester), hasLength(2));
    await tester.pumpMotionFrames(40);
    for (final ghost in _ghosts(tester)) {
      expect(
        (ghost.rect!.center - a.rect.center).distance,
        lessThan(10),
      );
      expect(ghost.rect!.width, lessThan(40));
    }
    await tester.pumpAndSettle();
  });

  testWidgets('a partner reacts once to the islands that grow out of it in '
      'one change: one swell about its center, pushed by the mean of their '
      'offsets, none for two on opposite sides alike (islands passport, '
      'partner pulse and kick, N to 1)', (tester) async {
    const a = _Island('a', Rect.fromLTWH(200, 100, 80, 50));
    const right = _Island('right', Rect.fromLTWH(310, 100, 80, 50));
    const left = _Island('left', Rect.fromLTWH(90, 100, 80, 50));
    const below = _Island('below', Rect.fromLTWH(200, 180, 80, 50));
    for (final (others, kick) in [
      (const [right, left], Offset.zero),
      (const [right, below], const Offset(55, 40) / 6),
    ]) {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const _Scene(islands: [a]));
      await tester.pump();
      _scene(tester).change([a, ...others]);
      await tester.pump();
      var widest = 0.0;
      var pushed = Offset.zero;
      for (var i = 0; i < 20; i++) {
        await tester.pump(glassPumpStep);
        final drawn = _drawn(tester, 'a');
        if (drawn.width > widest) widest = drawn.width;
        final shift = drawn.center - a.rect.center;
        if (shift.distance > pushed.distance) pushed = shift;
      }
      expect(widest / 80, inInclusiveRange(1.2, 1.26), reason: '$others');
      if (kick == Offset.zero) {
        expect(pushed.distance, lessThan(0.01));
      } else {
        expect(pushed.distance, greaterThan(kick.distance * 0.7));
        expect(
          pushed.dx / pushed.dy,
          moreOrLessEquals(kick.dx / kick.dy, epsilon: 1e-3),
        );
      }
      await tester.pumpAndSettle();
      expect(_frameOf(tester, 'a').rect, isNull);
      expect(_frameOf(tester, 'a').scaleX, 1);
    }
  });

  testWidgets('a partner swells toward the island that shrinks into it but '
      'is not pushed; under a spring of its own, without animation or under '
      'Reduce Motion it does not react (islands passport, partner pulse and '
      'kick: removal swells, the gate is the default animation)', (
    tester,
  ) async {
    const a = _Island('a', Rect.fromLTWH(200, 100, 80, 50));
    const b = _Island('b', Rect.fromLTWH(310, 100, 80, 50));
    await tester.pumpWidget(const _Scene(islands: [a, b]));
    await tester.pump();
    _scene(tester).change(const [a]);
    await tester.pump();
    var widest = 0.0;
    for (var i = 0; i < 20; i++) {
      await tester.pump(glassPumpStep);
      final drawn = _drawn(tester, 'a');
      expect(drawn.left, moreOrLessEquals(a.rect.left));
      if (drawn.width > widest) widest = drawn.width;
    }
    expect(widest / 80, inInclusiveRange(1.2, 1.26));
    await tester.pumpAndSettle();

    for (final reduceMotion in [false, true]) {
      for (final how in ['spring', 'none', 'default']) {
        if (how == 'default' && !reduceMotion) continue;
        MotionClock.debugReset();
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _Scene(islands: const [a], reduceMotion: reduceMotion),
        );
        await tester.pump();
        final scene = _scene(tester);
        void add() => scene.change(const [a, b]);
        switch (how) {
          case 'spring':
            withSpring(Spring.smooth, add);
          case 'none':
            withoutAnimation(add);
          default:
            add();
        }
        await tester.pump();
        for (var i = 0; i < 20; i++) {
          await tester.pump(glassPumpStep);
          expect(_drawn(tester, 'a'), a.rect, reason: '$how $reduceMotion');
        }
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets("a union's body is its first island's shape and corner curve "
      "on the members' bounds, an oval a circle of their shorter side about "
      'their center, however far apart and however many; a clear and a '
      'regular island are two unions (islands passport, union, iOS 27.2 '
      'simulator)', (tester) async {
    Future<List<(GlassFrame, Glass)>> show(List<_Island> islands) async {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_Scene(islands: islands));
      await tester.pump();
      await tester.pump();
      return _unions(tester);
    }

    const rect8 = LiquidRoundedRectangle(radius: 8);
    final three = await show(const [
      _Island('cap', Rect.fromLTWH(0, 0, 80, 50), union: #u),
      _Island('rect', Rect.fromLTWH(90, 0, 80, 50), union: #u, shape: rect8),
      _Island('far', Rect.fromLTWH(270, 0, 80, 50), union: #u),
    ]);
    expect(three, hasLength(1));
    expect(three.single.$1.shape, LiquidRoundedSuperellipse.capsule);
    expect(three.single.$1.rect, const Rect.fromLTWH(0, 0, 350, 50));

    final rectFirst = await show(const [
      _Island('rect', Rect.fromLTWH(0, 0, 80, 50), union: #u, shape: rect8),
      _Island('cap', Rect.fromLTWH(90, 0, 80, 50), union: #u),
    ]);
    expect(rectFirst.single.$1.shape, rect8);
    expect(rectFirst.single.$1.rect, const Rect.fromLTWH(0, 0, 170, 50));

    final circle = await show(const [
      _Island(
        'circle',
        Rect.fromLTWH(0, 0, 50, 50),
        union: #u,
        shape: LiquidOval(),
      ),
      _Island('cap', Rect.fromLTWH(60, 0, 120, 50), union: #u),
    ]);
    expect(circle.single.$1.shape, const LiquidOval());
    expect(circle.single.$1.rect, const Rect.fromLTWH(65, 0, 50, 50));

    final kinds = await show(const [
      _Island('regular', Rect.fromLTWH(0, 0, 80, 50), union: #u),
      _Island(
        'clear',
        Rect.fromLTWH(90, 0, 80, 50),
        union: #u,
        glass: Glass.clear(),
      ),
    ]);
    expect(kinds, hasLength(2));
    expect(
      {for (final (frame, glass) in kinds) glass.isClear: frame.rect},
      {
        false: const Rect.fromLTWH(0, 0, 80, 50),
        true: const Rect.fromLTWH(90, 0, 80, 50),
      },
    );
  });

  testWidgets('an island split off a union grows out of it from its own '
      'center while the union shrinks to the rest, swells and is pushed '
      'toward it; merged back, its glass shrinks into the union at its own '
      'center while the union grows and swells (islands passport, split and '
      'merge; iOS 27.2 simulator: 16 x 10 about its own center)', (
    tester,
  ) async {
    const a = _Island('a', Rect.fromLTWH(0, 0, 80, 50), union: #u);
    const b = _Island('b', Rect.fromLTWH(90, 0, 80, 50), union: #u);
    const alone = _Island('b', Rect.fromLTWH(90, 0, 80, 50));
    await tester.pumpWidget(const _Scene(islands: [a, b]));
    await tester.pump();
    await tester.pump();
    expect(_unions(tester).single.$1.rect, const Rect.fromLTWH(0, 0, 170, 50));

    _scene(tester).change(const [a, alone]);
    await tester.pump();
    final start = _drawn(tester, 'b');
    expect(start.center, b.rect.center);
    expect(start.size, const Size(16, 10));
    expect(_frameOf(tester, 'b').opacity, lessThan(0.01));
    var tallest = 0.0;
    var pushed = 0.0;
    final widths = <double>[];
    for (var i = 0; i < 20; i++) {
      await tester.pump(glassPumpStep);
      final body = _unions(tester).single.$1;
      widths.add(body.rect!.width);
      if (body.scaleY > tallest) tallest = body.scaleY;
      final left = body.rect!.center.dx - body.rect!.width * body.scaleX / 2;
      if (left > pushed) pushed = left;
    }
    expect(widths.first, greaterThan(120));
    expect(widths.last, lessThan(100));
    expect(tallest, greaterThan(1.15));
    expect(pushed, inInclusiveRange(4.5, 7));
    expect(_frameOf(tester, 'b').opacity, greaterThan(0.5));
    await tester.pumpAndSettle();
    expect(_unions(tester).single.$1.rect, a.rect);
    expect(_frameOf(tester, 'b').rect, isNull);

    _scene(tester).change(const [a, b]);
    await tester.pump();
    final ghost = _ghosts(tester).single;
    expect(ghost.rect, b.rect);
    expect(ghost.opacity, 1);
    var grew = 0.0;
    for (var i = 0; i < 12; i++) {
      await tester.pump(glassPumpStep);
      final width = _unions(tester).single.$1.rect!.width;
      if (width > grew) grew = width;
      expect(width, lessThan(171));
    }
    expect(grew, greaterThan(120));
    final shrunk = _ghosts(tester).single;
    expect(
      shrunk.rect!.center.dx,
      moreOrLessEquals(b.rect.center.dx, epsilon: 1),
    );
    expect(shrunk.rect!.width, lessThan(40));
    await tester.pumpAndSettle();
    expect(_ghosts(tester), isEmpty);
    expect(_unions(tester).single.$1.rect, const Rect.fromLTWH(0, 0, 170, 50));
  });

  testWidgets('an island that leaves the container from a union, or comes '
      'into one, has no glass of its own: the union moves its bounds and '
      'swells (islands passport, split and merge, iOS 27.2 simulator)', (
    tester,
  ) async {
    const a = _Island('a', Rect.fromLTWH(0, 0, 80, 50), union: #u);
    const b = _Island('b', Rect.fromLTWH(90, 0, 80, 50), union: #u);
    await tester.pumpWidget(const _Scene(islands: [a, b]));
    await tester.pump();
    await tester.pump();
    for (final (next, from, to) in [
      (const [a], 170.0, 80.0),
      (const [a, b], 80.0, 170.0),
    ]) {
      _scene(tester).change(next);
      await tester.pump();
      var tallest = 0.0;
      final widths = <double>[];
      for (var i = 0; i < 20; i++) {
        await tester.pump(glassPumpStep);
        expect(_ghosts(tester), isEmpty);
        final body = _unions(tester).single.$1;
        widths.add(body.rect!.width);
        if (body.scaleY > tallest) tallest = body.scaleY;
      }
      expect((widths.first - from).abs(), lessThan((to - from).abs() / 2));
      expect(widths.last, moreOrLessEquals(to, epsilon: 15));
      expect(tallest, greaterThan(1.1));
      await tester.pumpAndSettle();
      expect(_unions(tester).single.$1.rect!.width, to);
    }
  });

  testWidgets('Reduce Transparency and Increase Contrast leave the law as it '
      'is: the same start, hold, swell and leave frame by frame; Reduce '
      'Motion slides at full size with no hold and no swell (islands '
      'passport, Prefer Cross-Fade and Reduce Motion: the resolver reads '
      'only Reduce Motion and Prefer Cross-Fade)', (tester) async {
    const a = _Island('a', Rect.fromLTWH(200, 100, 80, 50));
    const b = _Island('b', Rect.fromLTWH(310, 100, 80, 50));
    Future<List<Object?>> run(_Scene scene) async {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(scene);
      await tester.pump();
      final seen = <Object?>[];
      _scene(tester).change(const [a, b]);
      await tester.pump();
      for (var i = 0; i < 30; i++) {
        seen.addAll([
          _drawn(tester, 'a'),
          _drawn(tester, 'b'),
          _frameOf(tester, 'b').opacity,
        ]);
        await tester.pump(glassPumpStep);
      }
      await tester.pumpAndSettle();
      _scene(tester).change(const [a]);
      await tester.pump();
      for (var i = 0; i < 30; i++) {
        seen.addAll([
          _drawn(tester, 'a'),
          for (final ghost in _ghosts(tester)) ...[ghost.rect, ghost.opacity],
        ]);
        await tester.pump(glassPumpStep);
      }
      await tester.pumpAndSettle();
      return seen;
    }

    final plain = await run(const _Scene(islands: [a]));
    expect(
      await run(const _Scene(islands: [a], reduceTransparency: true)),
      plain,
    );
    expect(await run(const _Scene(islands: [a], highContrast: true)), plain);

    final reduced = await run(const _Scene(islands: [a], reduceMotion: true));
    expect(reduced[1], isA<Rect>());
    final start = reduced[1]! as Rect;
    expect(start.size, b.rect.size);
    expect(start.center, a.rect.center);
    expect(reduced[2], 1);
    for (var i = 0; i < 30; i++) {
      expect(reduced[i * 3], a.rect);
    }
  });

  testWidgets('a match turned inside its hold leaves from its full size and '
      'presence, its content with it, though its glass never showed; turned '
      'after it, its body keeps moving and fading as it did (islands '
      'passport, interruption, iOS 27.2 simulator)', (tester) async {
    const a = _Island('a', Rect.fromLTWH(200, 100, 80, 50));
    const b = _Island('b', Rect.fromLTWH(310, 100, 80, 50));
    // Content that pushes a layer of its own and holds a repaint boundary,
    // none of it painted while the glass holds.
    const drawing = _Island(
      'b',
      Rect.fromLTWH(310, 100, 80, 50),
      child: Opacity(
        opacity: 0.5,
        child: RepaintBoundary(
          child: Center(child: Text('b', textDirection: TextDirection.ltr)),
        ),
      ),
    );
    await tester.pumpWidget(const _Scene(islands: [a]));
    await tester.pump();
    _scene(tester).change(const [a, drawing]);
    await tester.pump();
    await tester.pumpMotionFrames(3);
    expect(_frameOf(tester, 'b').opacity, lessThan(0.01));
    _scene(tester).change(const [a]);
    await tester.pump();
    final held = _ghosts(tester).single;
    expect(held.rect, b.rect);
    expect(held.opacity, 1);
    final content = find.descendant(
      of: find.byType(GlassContainer),
      matching: find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == '_LeavingContentImage',
      ),
    );
    expect(
      content.evaluate().map((element) => element.renderObject),
      contains(paints..drawImageRect(destination: b.rect)),
    );
    await tester.pumpAndSettle();

    _scene(tester).change(const [a, b]);
    await tester.pump();
    await tester.pumpMotionFrames(12);
    final coming = _frameOf(tester, 'b');
    expect(coming.opacity, inExclusiveRange(0.01, 0.5));
    final moving = _drawn(tester, 'b').center.dx;
    _scene(tester).change(const [a]);
    await tester.pump();
    final turned = _ghosts(tester).single;
    expect(turned.opacity, lessThan(0.6));
    expect(turned.rect!.center.dx, greaterThanOrEqualTo(moving));
    await tester.pump(glassPumpStep);
    expect(
      _ghosts(tester).single.rect!.center.dx,
      greaterThan(turned.rect!.center.dx),
    );
    await tester.pumpAndSettle();
    expect(_ghosts(tester), isEmpty);
  });

  testWidgets('an island back while its body shrinks into its partner grows '
      'again from where that body stands, as present as it was, with no '
      'hold, and its partner swells and is pushed again; one back while its '
      'body materializes out starts over and drops that body (islands '
      'passport, interruption, iOS 27.2 simulator)', (tester) async {
    const a = _Island('a', Rect.fromLTWH(200, 100, 80, 50));
    const b = _Island('b', Rect.fromLTWH(310, 100, 80, 50));
    await tester.pumpWidget(const _Scene(islands: [a, b]));
    await tester.pump();
    await tester.pumpAndSettle();
    _scene(tester).change(const [a]);
    await tester.pump();
    await tester.pumpMotionFrames(6);
    final ghost = _ghosts(tester).single;
    expect(ghost.opacity, inExclusiveRange(0.2, 0.9));
    await tester.pumpAndSettle();
    expect(_drawn(tester, 'a'), a.rect);

    _scene(tester).change(const [a, b]);
    await tester.pump();
    await tester.pumpMotionFrames(30);
    _scene(tester).change(const [a]);
    await tester.pump();
    await tester.pumpMotionFrames(6);
    final shrinking = _ghosts(tester).single;
    _scene(tester).change(const [a, b]);
    await tester.pump();
    expect(_ghosts(tester), isEmpty);
    final back = _drawn(tester, 'b');
    expect(
      (back.center - shrinking.rect!.center).distance,
      lessThan(20),
    );
    expect(
      _frameOf(tester, 'b').opacity,
      moreOrLessEquals(shrinking.opacity, epsilon: 0.1),
    );
    var faintest = 1.0;
    var pushed = 0.0;
    for (var i = 0; i < 20; i++) {
      await tester.pump(glassPumpStep);
      final opacity = _frameOf(tester, 'b').opacity;
      if (opacity < faintest) faintest = opacity;
      final shift = _drawn(tester, 'a').center.dx - a.rect.center.dx;
      if (shift > pushed) pushed = shift;
    }
    expect(faintest, greaterThan(0.2));
    expect(_frameOf(tester, 'b').opacity, greaterThan(0.9));
    expect(pushed, greaterThan(2));
    await tester.pumpAndSettle();

    const far = _Island('far', Rect.fromLTWH(450, 300, 80, 50));
    _scene(tester).change(const [a, b, far]);
    await tester.pump();
    await tester.pumpMotionFrames(3);
    _scene(tester).change(const [a, b]);
    await tester.pump();
    final out = _ghosts(tester).single;
    expect(out.opacity, 1);
    expect(out.scaleX, 1);
    await tester.pumpMotionFrames(6);
    expect(_ghosts(tester).single.opacity, lessThan(1));
    _scene(tester).change(const [a, b, far]);
    await tester.pump();
    expect(_ghosts(tester), isEmpty);
    expect(_frameOf(tester, 'far').opacity, lessThan(0.05));
    expect(_frameOf(tester, 'far').scaleX, greaterThan(1.15));
    await tester.pumpAndSettle();
  });

  testWidgets('a union is one partner over its bounds: an island beside it '
      'grows out of its facing corner and swells and pushes its body, not '
      'its member; shrinking back, it swells it again (islands passport, '
      'union)', (tester) async {
    const a = _Island('a', Rect.fromLTWH(0, 100, 80, 50), union: #u);
    const b = _Island('b', Rect.fromLTWH(90, 100, 80, 50), union: #u);
    const c = _Island('c', Rect.fromLTWH(200, 100, 80, 50));
    await tester.pumpWidget(const _Scene(islands: [a, b]));
    await tester.pump();
    await tester.pump();
    _scene(tester).change(const [a, b, c]);
    await tester.pump();
    final start = _drawn(tester, 'c');
    expect(start.center, const Offset(130, 125));
    expect(start.size, const Size(16, 10));
    for (final leaving in [false, true]) {
      if (leaving) {
        _scene(tester).change(const [a, b]);
        await tester.pump();
      }
      var widest = 1.0;
      var pushed = 0.0;
      for (var i = 0; i < 20; i++) {
        await tester.pump(glassPumpStep);
        final body = _unions(tester).single.$1;
        if (body.scaleX > widest) widest = body.scaleX;
        final left = body.rect!.center.dx - body.rect!.width * body.scaleX / 2;
        if (left > pushed) pushed = left;
      }
      expect(widest, greaterThan(1.05), reason: 'leaving: $leaving');
      expect(pushed, leaving ? lessThan(0.01) : greaterThan(3));
      await tester.pumpAndSettle();
      expect(
        _unions(tester).single.$1.rect,
        const Rect.fromLTWH(0, 100, 170, 50),
      );
    }
  });

  testWidgets("an island that joins a union later goes to its end, though "
      'declared first: the body keeps the shape of the union it joined '
      '(islands passport, union: existing entries first, new ones '
      'appended)', (tester) async {
    const rect8 = LiquidRoundedRectangle(radius: 8);
    const alone = _Island('p', Rect.fromLTWH(0, 0, 80, 50), shape: rect8);
    const joined = _Island(
      'p',
      Rect.fromLTWH(0, 0, 80, 50),
      shape: rect8,
      union: #u,
    );
    const q = _Island('q', Rect.fromLTWH(90, 0, 80, 50), union: #u);
    await tester.pumpWidget(const _Scene(islands: [alone, q]));
    await tester.pump();
    await tester.pump();
    expect(_unions(tester).single.$1.shape, LiquidRoundedSuperellipse.capsule);
    _scene(tester).change(const [joined, q]);
    await tester.pumpAndSettle();
    final body = _unions(tester).single.$1;
    expect(body.shape, LiquidRoundedSuperellipse.capsule);
    expect(body.rect, const Rect.fromLTWH(0, 0, 170, 50));
  });

  testWidgets('a match turned after its hold leaves at the velocity its '
      "flight has as it turns, not at the last two frames' average", (
    tester,
  ) async {
    const a = _Island('a', Rect.fromLTWH(200, 100, 80, 50));
    const b = _Island('b', Rect.fromLTWH(310, 100, 80, 50));
    await tester.pumpWidget(const _Scene(islands: [a]));
    await tester.pump();
    _scene(tester).change(const [a, b]);
    await tester.pump();
    await tester.pumpMotionFrames(11);
    final before = _drawn(tester, 'b').center;
    await tester.pump(glassPumpStep);
    final twoFrames = (_drawn(tester, 'b').center - before) / pumpedSeconds(1);
    final flight = _flightOf(tester, 'b').center;
    final apart = (twoFrames - flight).distance;
    expect(apart, greaterThan(5), reason: 'the case tells the two apart');
    _scene(tester).change(const [a]);
    await tester.pump();
    final leaves = await _speed(
      tester,
      () => _ghosts(tester).single.rect!.center,
    );
    expect((leaves - flight).distance, lessThan(apart / 4));
  });

  testWidgets('an island back while its body shrinks into its partner flies '
      'on at the velocity the body shrank at', (tester) async {
    const a = _Island('a', Rect.fromLTWH(200, 100, 80, 50));
    const b = _Island('b', Rect.fromLTWH(310, 100, 80, 50));
    await tester.pumpWidget(const _Scene(islands: [a, b]));
    await tester.pump();
    await tester.pumpAndSettle();
    _scene(tester).change(const [a]);
    await tester.pump();
    await tester.pumpMotionFrames(6);
    final shrinks = await _speed(
      tester,
      () => _ghosts(tester).single.rect!.center,
    );
    expect(shrinks.distance, greaterThan(50));
    _scene(tester).change(const [a, b]);
    await tester.pump();
    expect(_ghosts(tester), isEmpty);
    final back = await _speed(tester, () => _drawn(tester, 'b').center);
    expect((back - shrinks).distance, lessThan(shrinks.distance / 10));
  });
}
