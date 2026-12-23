import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart'
    show debugLiquidGlassReadsCopies;
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart'
    show LiquidGlass, LiquidGlassLayer;
import 'package:liquid_glass_renderer/src/rendering/liquid_glass.dart'
    show RenderLiquidGlass;
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_blend_group.dart'
    show RenderLiquidGlassBlendGroup;

import 'motion_laws/support/onset.dart' show pumpedSeconds;
import 'scenarios/scenario_support.dart';
import 'support/islands.dart';

// Before Flutter 3.48 a proxy box whose child has no baseline asserts as it
// works out its dry baseline (flutter/flutter#189723), Flutter's own
// IgnorePointer over a SizedBox among them.
final bool _proxiesAssertOnDryBaseline = () {
  final [major, minor, ...] = (FlutterVersion.version ?? '4.0')
      .split('.')
      .take(2)
      .map(int.parse)
      .toList();
  return major == 3 && minor < 48;
}();

class const _Bar({
  required final List<String> ids,
  final GlassIslandTransition transition = GlassIslandTransition.matched,
  final double gap = 8,
  final bool reduceMotion = false,
  final bool? prefersCrossFade,
  final GlassRenderer? renderer,
  final GlassContainerController? controller,
}) extends StatefulWidget {
  @override
  State<_Bar> createState() => _BarState();
}

class _BarState() extends State<_Bar> {
  late List<String> ids = widget.ids;

  void change(List<String> next) => setState(() => ids = next);

  @override
  Widget build(BuildContext context) => scenarioApp(
    GlassContainer(
      spacing: 12,
      controller: widget.controller,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final id in ids) ...[
            if (id != ids.first) SizedBox(width: widget.gap),
            GlassIsland(
              key: ValueKey(id),
              id: id,
              transition: widget.transition,
              child: SizedBox(width: id.length * 20.0, height: 44),
            ),
          ],
        ],
      ),
    ),
    reduceMotion: widget.reduceMotion,
    prefersCrossFade: widget.prefersCrossFade,
    renderer: widget.renderer,
  );
}

class const _Tints({
  required final List<(String, Glass)> islands,
  final double gap = 8,
}) extends StatefulWidget {
  @override
  State<_Tints> createState() => _TintsState();
}

class _TintsState() extends State<_Tints> {
  late List<(String, Glass)> islands = widget.islands;

  void change(List<(String, Glass)> next) => setState(() => islands = next);

  @override
  Widget build(BuildContext context) => scenarioApp(
    GlassContainer(
      spacing: 12,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (id, glass) in islands) ...[
            if (id != islands.first.$1) SizedBox(width: widget.gap),
            GlassIsland(
              key: ValueKey(id),
              id: id,
              glass: glass,
              child: SizedBox(width: id.length * 20.0, height: 44),
            ),
          ],
        ],
      ),
    ),
  );
}

const _blue = Color(0xCC0088FF);
const _red = Color(0xCCFF3B30);

GlassFrame _frameOf(WidgetTester tester, String id) =>
    tester.probeGlassContainer().island(_island(id))!.frame;

Finder _island(String id) => find.descendant(
  of: find.byKey(ValueKey(id)),
  matching: find.byType(GlassIsland),
  matchRoot: true,
);

Rect _boxOf(WidgetTester tester, String id) =>
    tester.getRect(find.byKey(ValueKey(id)));

/// Where the content of the island [id] is drawn on screen.
Rect _contentOf(WidgetTester tester, String id) => tester.getRect(
  find.descendant(
    of: find.byKey(ValueKey(id)),
    matching: find.byType(SizedBox),
  ),
);

/// The sigma of the blur over the content of the island [id] alone.
double _contentBlurOf(WidgetTester tester, String id) => contentBlurOf(
  tester,
  find.descendant(
    of: find.byKey(ValueKey(id)),
    matching: find.byType(SizedBox),
  ),
);

/// The scale and blur the image of the one island leaving is painted with.
(double, double) _leavingContentOf(WidgetTester tester) {
  final painted = <TestRecordingCanvas>[];
  for (final object in tester.allRenderObjects.toSet().where(
    (object) => object.runtimeType.toString() == '_RenderLeavingContent',
  )) {
    final canvas = TestRecordingCanvas();
    object.paint(TestRecordingPaintingContext(canvas), Offset.zero);
    if (canvas.invocations.any(
      (call) => call.invocation.memberName == #drawImageRect,
    )) {
      painted.add(canvas);
    }
  }
  (double, double) drawn(TestRecordingCanvas canvas) {
    var scale = 1.0;
    var blur = 0.0;
    for (final call in canvas.invocations) {
      switch (call.invocation.memberName) {
        case #transform:
          scale = (call.invocation.positionalArguments[0] as List<double>)[0];
        case #saveLayer:
          final filter =
              (call.invocation.positionalArguments[1] as Paint).imageFilter;
          blur = double.parse(
            RegExp(r'blur\(([0-9.]+),').firstMatch('$filter')!.group(1)!,
          );
      }
    }
    return (scale, blur);
  }

  return drawn(painted.single);
}

// The bodies the container draws leaving now.
List<GlassFrame> _ghosts(WidgetTester tester) => [
  for (final body in tester.probeGlassContainer().leaving)
    if (body.isShown) body.frame,
];

GlassFrame _ghost(WidgetTester tester) => _ghosts(tester).single;

GlassSurface _surfaceDrawing(WidgetTester tester, GlassFrame frame) => tester
    .widgetList<GlassSurface>(find.byType(GlassSurface))
    .firstWhere((surface) => identical(surface.frame?.value, frame));

/// The blend groups that gather the glass of the island [id]: an island that
/// fuses with none of its neighbours shares none of theirs.
Set<RenderLiquidGlassBlendGroup> _gathering(WidgetTester tester, String id) {
  final shape = _shapeIn(tester, find.byKey(ValueKey(id)));
  return {
    for (final blend
        in tester.allRenderObjects.whereType<RenderLiquidGlassBlendGroup>())
      if (blend.gatheredShapes.contains(shape)) blend,
  };
}

RenderLiquidGlass _shapeIn(WidgetTester tester, Finder finder) {
  RenderLiquidGlass? found;
  void visit(RenderObject node) {
    if (found != null) return;
    if (node is RenderLiquidGlass) {
      found = node;
      return;
    }
    node.visitChildren(visit);
  }

  visit(
    tester.renderObject(
      find.descendant(of: finder, matching: find.byType(LiquidGlass)).first,
    ),
  );
  return found!;
}

void main() {
  testWidgets("a container's first frame shows its islands in place", (
    tester,
  ) async {
    await tester.pumpWidget(const _Bar(ids: ['ab', 'cdef']));
    for (final id in ['ab', 'cdef']) {
      final frame = _frameOf(tester, id);
      expect(frame.rect, isNull);
      expect(frame.opacity, 1);
    }
    expect(_ghosts(tester), isEmpty);
  });

  testWidgets('an island added beside another grows out of it where the '
      'standard appearance starts it, fading in, on the default container '
      'spring, which overshoots', (tester) async {
    await tester.pumpWidget(const _Bar(ids: ['ab']));
    await tester.pump();
    tester.state<_BarState>(find.byType(_Bar)).change(['ab', 'cdef']);
    await tester.pump();
    final neighbour = _boxOf(tester, 'ab');
    final box = _boxOf(tester, 'cdef');
    final drawn = _frameOf(tester, 'cdef').rect!.shift(box.topLeft);
    expect(
      drawn,
      rectMoreOrLessEquals(
        GlassIslandAppearance.standard.grownFrom(box, neighbour),
      ),
    );
    expect(_frameOf(tester, 'cdef').opacity, lessThan(0.05));
    var widest = 0.0;
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
      final rect = _frameOf(tester, 'cdef').rect;
      if (rect != null && rect.width > widest) widest = rect.width;
    }
    expect(widest, greaterThan(box.width + 1));
    await tester.pumpAndSettle();
    expect(_frameOf(tester, 'cdef').rect, isNull);
    expect(_frameOf(tester, 'cdef').opacity, 1);
  });

  testWidgets("an island added beside another holds its content's "
      'appearance with its presence while its body grows from the first '
      "frame: drawn at a fifth of its size about its body's center and "
      'blurred 10 until the hold ends, then growing and sharpening with its '
      'presence; it shrinks and blurs back as it shrinks into its '
      'neighbour', (tester) async {
    await tester.pumpWidget(const _Bar(ids: ['ab']));
    await tester.pump();
    final bar = tester.state<_BarState>(find.byType(_Bar));
    bar.change(['ab', 'cdef']);
    await tester.pump();
    final box = _boxOf(tester, 'cdef');
    void expectContentAt(double presence, String reason) {
      final body = _frameOf(tester, 'cdef');
      final drawn = (body.rect ?? Offset.zero & box.size).shift(box.topLeft);
      final content = _contentOf(tester, 'cdef');
      final scale = 0.2 + 0.8 * presence.clamp(0.0, 1.0);
      expect(
        content.center.dx,
        moreOrLessEquals(drawn.center.dx),
        reason: reason,
      );
      expect(
        content.center.dy,
        moreOrLessEquals(drawn.center.dy),
        reason: reason,
      );
      expect(
        content.width,
        moreOrLessEquals(box.width * scale, epsilon: 1e-6),
        reason: reason,
      );
      expect(
        content.height,
        moreOrLessEquals(box.height * scale, epsilon: 1e-6),
        reason: reason,
      );
      if (body.opacity <= 0) return;
      expect(
        _contentBlurOf(tester, 'cdef'),
        moreOrLessEquals(
          GlassFrame.visibleBlur(10 * (1 - presence.clamp(0.0, 1.0))),
          epsilon: 1e-3,
        ),
        reason: reason,
      );
    }

    expect(_frameOf(tester, 'cdef').opacity, 0);
    expectContentAt(0, 'first frame');
    var held = 0;
    var growing = 0;
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
      final presence = _frameOf(tester, 'cdef').opacity;
      if (presence <= 0) held++;
      if (presence > 0.2 && presence < 0.8) growing++;
      expectContentAt(presence, 'frame $i, presence $presence');
    }
    expect(held, greaterThan(3), reason: 'the appearance is held');
    expect(growing, greaterThan(1), reason: 'it was seen growing');
    await tester.pumpAndSettle();
    expect(_contentOf(tester, 'cdef'), rectMoreOrLessEquals(box));
    expect(_contentBlurOf(tester, 'cdef'), 0);

    bar.change(['ab']);
    await tester.pump();
    var shrinking = 0;
    for (var i = 0; i < 40 && _ghosts(tester).isNotEmpty; i++) {
      await tester.pump(glassPumpStep);
      final ghosts = _ghosts(tester);
      if (ghosts.isEmpty) break;
      final presence = ghosts.single.opacity.clamp(0.0, 1.0);
      if (presence <= 0 || presence >= 1) continue;
      shrinking++;
      final (scale, blur) = _leavingContentOf(tester);
      expect(
        scale,
        moreOrLessEquals(0.2 + 0.8 * presence, epsilon: 1e-6),
        reason: 'frame $i',
      );
      expect(
        blur,
        moreOrLessEquals(
          GlassFrame.visibleBlur(10 * (1 - presence)),
          epsilon: 1e-3,
        ),
      );
    }
    expect(shrinking, greaterThan(3));
  });

  testWidgets('under Reduce Motion an island added beside another slides '
      'its content at its size, sharp, with its body', (tester) async {
    await tester.pumpWidget(
      const _Bar(ids: ['ab'], reduceMotion: true, prefersCrossFade: false),
    );
    await tester.pump();
    tester.state<_BarState>(find.byType(_Bar)).change(['ab', 'cdef']);
    await tester.pump();
    final box = _boxOf(tester, 'cdef');
    var slid = 0;
    for (var i = 0; i < 30; i++) {
      final body = _frameOf(tester, 'cdef');
      final drawn = (body.rect ?? Offset.zero & box.size).shift(box.topLeft);
      if (body.rect != null && body.rect!.topLeft != Offset.zero) slid++;
      expect(
        _contentOf(tester, 'cdef'),
        rectMoreOrLessEquals(drawn),
        reason: 'frame $i',
      );
      expect(_contentBlurOf(tester, 'cdef'), 0, reason: 'frame $i');
      await tester.pump(glassPumpStep);
    }
    expect(slid, greaterThan(3), reason: 'the body slides');
  });

  testWidgets('an island added beside another grows out of it as it stood '
      'before the change, though it moves in the same change (iOS 27.2 '
      'simulator: the partner as it was before the transaction)', (
    tester,
  ) async {
    await tester.pumpWidget(const _Bar(ids: ['cdef']));
    await tester.pump();
    final before = _boxOf(tester, 'cdef');
    tester.state<_BarState>(find.byType(_Bar)).change(['ab', 'cdef']);
    await tester.pump();
    expect(_boxOf(tester, 'cdef').left, moreOrLessEquals(48));
    final box = _boxOf(tester, 'ab');
    final drawn = _frameOf(tester, 'ab').rect!.shift(box.topLeft);
    expect(drawn.center.dx, moreOrLessEquals(before.left + box.width / 2));
    expect(drawn.center.dy, moreOrLessEquals(before.center.dy));
    expect(drawn.width, moreOrLessEquals(box.width / 5));
  });

  testWidgets('an island added as its container scrolls finds its neighbour '
      'where it stood in the container, carried by the scroll', (
    tester,
  ) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final ids = ValueNotifier(['cdef']);
    addTearDown(ids.dispose);
    await tester.pumpWidget(
      scenarioApp(
        SizedBox(
          width: 300,
          height: 300,
          child: ListView(
            controller: scroll,
            children: [
              const SizedBox(height: 200),
              Align(
                alignment: Alignment.topLeft,
                child: ValueListenableBuilder(
                  valueListenable: ids,
                  builder: (context, ids, _) => GlassContainer(
                    spacing: 12,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final id in ids) ...[
                          if (id != ids.first) const SizedBox(width: 8),
                          GlassIsland(
                            key: ValueKey(id),
                            id: id,
                            child: SizedBox(
                              width: id.length * 20.0,
                              height: 44,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 400),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    final before = _boxOf(tester, 'cdef');
    scroll.jumpTo(50);
    ids.value = ['ab', 'cdef'];
    await tester.pump();
    final box = _boxOf(tester, 'ab');
    final drawn = _frameOf(tester, 'ab').rect!.shift(box.topLeft);
    expect(drawn.center.dx, moreOrLessEquals(before.left + box.width / 2));
    expect(drawn.center.dy, moreOrLessEquals(before.center.dy - 50));
  });

  testWidgets('an island added where one of another id leaves grows out of '
      'it while that one shrinks into it: a cross-morph (iOS 27.2 '
      'simulator)', (tester) async {
    await tester.pumpWidget(const _Bar(ids: ['ab']));
    await tester.pump();
    final leaving = _boxOf(tester, 'ab');
    final container = tester.getRect(find.byType(GlassContainer));
    tester.state<_BarState>(find.byType(_Bar)).change(['cdef']);
    await tester.pump();
    final box = _boxOf(tester, 'cdef');
    final drawn = _frameOf(tester, 'cdef').rect!.shift(box.topLeft);
    expect(drawn.center.dx, moreOrLessEquals(leaving.center.dx));
    expect(drawn.center.dy, moreOrLessEquals(leaving.center.dy));
    expect(drawn.width, moreOrLessEquals(leaving.width / 5));
    expect(_frameOf(tester, 'cdef').opacity, lessThan(0.05));
    expect(_ghost(tester).rect!.shift(container.topLeft), leaving);
    await tester.pumpMotionFrames(12);
    // It shrinks into the side of the new one facing it, where it stood.
    final shrunk = _ghost(tester).rect!.shift(container.topLeft);
    expect(shrunk.width, lessThan(leaving.width / 2));
    expect(
      shrunk.center.dx,
      moreOrLessEquals(box.left + leaving.width / 2, epsilon: 1),
    );
    expect(box.contains(shrunk.center), isTrue);
    final grown = _frameOf(tester, 'cdef').rect!.shift(box.topLeft);
    expect(grown.width, greaterThan(box.width / 2));
    await tester.pumpAndSettle();
    expect(_ghosts(tester), isEmpty);
    expect(_frameOf(tester, 'cdef').rect, isNull);
  });

  testWidgets('an island growing out of a neighbour under the container '
      "animation holds its opacity for the stagger while its shape moves; "
      'under a spring of its own it does not', (tester) async {
    for (final spring in [null, Spring.smooth]) {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const _Bar(ids: ['ab']));
      await tester.pump();
      final bar = tester.state<_BarState>(find.byType(_Bar));
      if (spring == null) {
        bar.change(['ab', 'cdef']);
      } else {
        withSpring(spring, () => bar.change(['ab', 'cdef']));
      }
      await tester.pump();
      final start = _frameOf(tester, 'cdef').rect!;
      final box = _boxOf(tester, 'cdef');
      final container = tester.getSize(find.byType(GlassContainer));
      final hold =
          0.1 +
          math.min(
            0.2,
            0.4 *
                (box.center - start.shift(box.topLeft).center).distance /
                math.sqrt(
                  container.width * container.width +
                      container.height * container.height,
                ),
          );
      await tester.pumpMotionFrames(6);
      final moved = _frameOf(tester, 'cdef').rect!;
      expect(moved.width, greaterThan(start.width + 1), reason: '$spring');
      if (spring == null) {
        expect(hold, greaterThan(0.1));
        expect(_frameOf(tester, 'cdef').opacity, lessThan(0.01));
        await tester.pumpMotionFrames((hold / pumpedSeconds(1)).ceil() - 6 + 8);
        expect(_frameOf(tester, 'cdef').opacity, greaterThan(0.05));
      } else {
        expect(_frameOf(tester, 'cdef').opacity, greaterThan(0.05));
      }
    }
  });

  testWidgets("an island's tint comes in by p^2 as it materializes, by p as "
      'it grows out of a neighbour, and goes by (1 - p)^2 as it materializes '
      'out (iOS 27.2 simulator)', (tester) async {
    void expectTint(GlassFrame frame, double alpha) {
      expect(frame.tint, isNotNull);
      expect(frame.tint!.r, moreOrLessEquals(_blue.r));
      expect(frame.tint!.a, moreOrLessEquals(alpha, epsilon: 1e-6));
    }

    for (final (gap, materializes) in [(100.0, true), (8.0, false)]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _Tints(islands: const [('ab', Glass.regular())], gap: gap),
      );
      await tester.pump();
      tester.state<_TintsState>(find.byType(_Tints)).change(const [
        ('ab', Glass.regular()),
        ('cdef', Glass.regular(tint: _blue)),
      ]);
      await tester.pump();
      var seen = false;
      for (var i = 0; i < 40 && !seen; i++) {
        await tester.pump(glassPumpStep);
        final frame = _frameOf(tester, 'cdef');
        final p = frame.opacity;
        if (p <= 0.05 || p >= 0.95) continue;
        expectTint(frame, _blue.a * (materializes ? p * p : p));
        seen = true;
      }
      expect(seen, isTrue, reason: 'gap $gap');
      await tester.pumpAndSettle();
      expect(_frameOf(tester, 'cdef').tint, isNull);
    }

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const _Tints(
        islands: [
          ('ab', Glass.regular()),
          ('cdef', Glass.regular(tint: _blue)),
        ],
        gap: 100,
      ),
    );
    await tester.pump();
    tester.state<_TintsState>(find.byType(_Tints)).change(const [
      ('ab', Glass.regular()),
    ]);
    await tester.pump();
    var seen = false;
    for (var i = 0; i < 40 && !seen; i++) {
      await tester.pump(glassPumpStep);
      final ghosts = _ghosts(tester);
      if (ghosts.isEmpty) break;
      final p = ghosts.single.opacity;
      if (p <= 0.05 || p >= 0.95) continue;
      expectTint(ghosts.single, _blue.a * p * p);
      seen = true;
    }
    expect(seen, isTrue, reason: 'leaving');
  });

  testWidgets("an island's tint mixes to a new one frame by frame on the "
      "change's spring; with the glass turning clear, or without "
      'animation, it snaps', (tester) async {
    await tester.pumpWidget(
      const _Tints(islands: [('ab', Glass.regular(tint: _blue))]),
    );
    await tester.pump();
    final tints = tester.state<_TintsState>(find.byType(_Tints));
    tints.change(const [('ab', Glass.regular(tint: _red))]);
    await tester.pump();
    await tester.pumpMotionFrames(5);
    final mixed = _frameOf(tester, 'ab').tint!;
    expect(mixed.r, inExclusiveRange(_blue.r, _red.r));
    expect(mixed.b, inExclusiveRange(_red.b, _blue.b));
    expect(_frameOf(tester, 'ab').opacity, 1);
    await tester.pumpAndSettle();
    expect(_frameOf(tester, 'ab').tint, isNull);

    tints.change(const [('ab', Glass.clear(tint: _blue))]);
    await tester.pump();
    await tester.pumpMotionFrames(2);
    expect(_frameOf(tester, 'ab').tint, isNull);

    withoutAnimation(
      () => tints.change(const [('ab', Glass.clear(tint: _red))]),
    );
    await tester.pump();
    await tester.pumpMotionFrames(2);
    expect(_frameOf(tester, 'ab').tint, isNull);
  });

  testWidgets('an island added far from any other materializes: it fades '
      'in settling from a little larger', (tester) async {
    await tester.pumpWidget(const _Bar(ids: ['ab'], gap: 100));
    await tester.pump();
    tester.state<_BarState>(find.byType(_Bar)).change(['ab', 'cdef']);
    await tester.pump();
    final appearing = _frameOf(tester, 'cdef');
    expect(appearing.opacity, lessThan(0.05));
    expect(appearing.scaleX, moreOrLessEquals(1 + 16 / 80, epsilon: 0.01));
    expect(appearing.scaleY, moreOrLessEquals(1 + 0.2, epsilon: 0.01));
    await tester.pumpAndSettle();
    expect(_frameOf(tester, 'cdef').opacity, 1);
    expect(_frameOf(tester, 'cdef').scaleX, 1);
  });

  testWidgets('an island not there yet takes no touch and shows its content '
      'to no screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    Widget bar(List<String> ids) => scenarioApp(
      GlassContainer(
        spacing: 12,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final id in ids)
              GlassIsland(
                key: ValueKey(id),
                id: id,
                transition: GlassIslandTransition.materialize,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => taps++,
                  child: Semantics(
                    label: id,
                    child: const SizedBox(width: 60, height: 44),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(bar(['ab']));
    await tester.pump();
    await tester.pumpWidget(bar(['ab', 'cd']));
    await tester.pump();
    expect(_frameOf(tester, 'cd').opacity, 0);
    await tester.tapAt(_boxOf(tester, 'cd').center);
    expect(taps, 0);
    expect(find.bySemanticsLabel('cd'), findsNothing);
    await tester.pumpAndSettle();
    await tester.tapAt(_boxOf(tester, 'cd').center);
    expect(taps, 1);
    expect(find.bySemanticsLabel('cd'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a union member not there yet takes no touch and shows its '
      'content to no screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    Widget bar(List<String> ids) => scenarioApp(
      GlassContainer(
        spacing: 12,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final id in ids)
              GlassIsland(
                key: ValueKey(id),
                id: id,
                union: 'u',
                transition: GlassIslandTransition.materialize,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => taps++,
                  child: Semantics(
                    label: id,
                    child: const SizedBox(width: 60, height: 44),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(bar(['ab']));
    await tester.pumpAndSettle();
    await tester.pumpWidget(bar(['ab', 'cd']));
    await tester.pump();
    await tester.tapAt(_boxOf(tester, 'cd').center);
    expect(taps, 0);
    expect(find.bySemanticsLabel('cd'), findsNothing);
    await tester.pumpAndSettle();
    await tester.tapAt(_boxOf(tester, 'cd').center);
    expect(taps, 1);
    expect(find.bySemanticsLabel('cd'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('an island materializing out draws apart from its first '
      "frame to its last: a blend group of its own gathers its body on the "
      "group's layer, and its content blurs", (tester) async {
    int layers() => find.byType(LiquidGlassLayer).evaluate().length;
    await tester.pumpWidget(
      const _Bar(
        ids: ['ab', 'cdef'],
        transition: GlassIslandTransition.materialize,
        renderer: LiquidGlassRenderer(),
      ),
    );
    await tester.pumpAndSettle();
    final kept = _shapeIn(tester, find.byKey(const ValueKey('ab')));
    tester.state<_BarState>(find.byType(_Bar)).change(['ab']);
    await tester.pump();
    expect(_ghost(tester).apart, isTrue);
    expect(layers(), 1);
    final ghost = _shapeIn(
      tester,
      find.byWidget(_surfaceDrawing(tester, _ghost(tester))),
    );
    final gathering = {
      for (final blend
          in tester.allRenderObjects.whereType<RenderLiquidGlassBlendGroup>())
        if (blend.gatheredShapes.contains(ghost)) blend,
    };
    expect(gathering, hasLength(1));
    expect(gathering.single.gatheredShapes, isNot(contains(kept)));
    for (var i = 0; i < 8; i++) {
      await tester.pump(glassPumpStep);
      expect(layers(), 1);
      expect(gathering.single.gatheredShapes, contains(ghost));
      expect(gathering.single.gatheredShapes, isNot(contains(kept)));
    }
  });

  testWidgets('a Reduce Motion override between a container and one of its '
      'islands reduces that island alone: it materializes sharp, its '
      'neighbour with a blur', (tester) async {
    Widget bar(List<String> ids) => scenarioApp(
      GlassContainer(
        spacing: 12,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const GlassIsland(
              key: ValueKey('ab'),
              id: 'ab',
              child: SizedBox(width: 40, height: 44),
            ),
            for (final id in ids) ...[
              const SizedBox(width: 120),
              MotionTraitsOverride(
                key: ValueKey('traits-$id'),
                reduceMotion: id == 'reduced',
                child: GlassIsland(
                  key: ValueKey(id),
                  id: id,
                  transition: GlassIslandTransition.materialize,
                  child: const SizedBox(width: 60, height: 44),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    await tester.pumpWidget(bar(const []));
    await tester.pump();
    await tester.pumpWidget(bar(const ['reduced', 'full']));
    var blurred = false;
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(glassPumpStep);
      expect(_frameOf(tester, 'reduced').blur, 0, reason: 'frame $frame');
      if (_frameOf(tester, 'full').blur > 0) blurred = true;
    }
    expect(blurred, isTrue);
  });

  testWidgets('a container taken down with its islands starts no motion: '
      'nothing asks for a frame once the tree is gone', (tester) async {
    for (final union in [null, #pair]) {
      await tester.pumpWidget(
        scenarioApp(
          GlassContainer(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final id in ['a', 'b', 'c'])
                  GlassIsland(
                    id: id,
                    union: id == 'c' ? null : union,
                    child: const SizedBox(width: 40, height: 44),
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(const SizedBox());
      expect(tester.binding.transientCallbackCount, 0, reason: '$union');
    }
  });

  testWidgets('a container lays out in a baseline row under an intrinsic '
      'height, with a union and while an island leaves', (tester) async {
    Widget row(List<String> ids) => scenarioApp(
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            GlassContainer(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final id in ids)
                    GlassIsland(
                      key: ValueKey(id),
                      id: id,
                      union: id == 'cd' ? null : 'u',
                      child: const SizedBox(width: 40, height: 44),
                    ),
                ],
              ),
            ),
            const Text('label'),
          ],
        ),
      ),
    );
    await tester.pumpWidget(row(['ab', 'b', 'cd']));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(row(['ab', 'b']));
    await tester.pump();
    expect(_ghosts(tester), isNotEmpty);
    await tester.pump(glassPumpStep);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
  }, skip: _proxiesAssertOnDryBaseline);

  testWidgets('a materializing island draws as a group of its own on its '
      "neighbours' layer until it is fully there, then fuses with them; one "
      'materializing out draws apart as it leaves, and one growing out of a '
      'neighbour fuses with it throughout', (tester) async {
    int layers() => find.byType(LiquidGlassLayer).evaluate().length;
    RenderObject content() => tester.renderObject(
      find.descendant(
        of: find.byKey(const ValueKey('cdef')),
        matching: find.byType(SizedBox),
      ),
    );
    await tester.pumpWidget(
      const _Bar(
        ids: ['ab'],
        transition: GlassIslandTransition.materialize,
        renderer: LiquidGlassRenderer(),
      ),
    );
    await tester.pump();
    expect(layers(), 1);
    final bar = tester.state<_BarState>(find.byType(_Bar));
    bar.change(['ab', 'cdef']);
    await tester.pump();
    expect(_frameOf(tester, 'cdef').apart, isTrue);
    expect(_frameOf(tester, 'cdef').opacity, 0);
    await tester.pump(glassPumpStep);
    expect(layers(), 1);
    final kept = content();
    var frames = 0;
    while (_frameOf(tester, 'cdef').opacity < 1) {
      expect(layers(), 1);
      expect(_frameOf(tester, 'cdef').apart, isTrue);
      expect(
        _gathering(tester, 'cdef').intersection(_gathering(tester, 'ab')),
        isEmpty,
      );
      await tester.pump(glassPumpStep);
      expect(++frames, lessThan(60));
    }
    // It joins in the frame it is fully there, and stays joined through
    // the spring's settle.
    expect(_frameOf(tester, 'cdef').apart, isFalse);
    expect(layers(), 1);
    await tester.pumpAndSettle();
    expect(layers(), 1);
    expect(content(), same(kept));

    bar.change(['ab']);
    await tester.pump();
    expect(_ghost(tester).apart, isTrue);
    await tester.pump(glassPumpStep);
    expect(layers(), 1);
    await tester.pumpAndSettle();
    expect(_ghosts(tester), isEmpty);
    expect(layers(), 1);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const _Bar(ids: ['ab'], renderer: LiquidGlassRenderer()),
    );
    await tester.pump();
    final matched = tester.state<_BarState>(find.byType(_Bar));
    matched.change(['ab', 'cdef']);
    await tester.pump();
    for (var i = 0; i < 40; i++) {
      expect(_frameOf(tester, 'cdef').apart, isFalse);
      expect(layers(), 1);
      await tester.pump(glassPumpStep);
    }
    matched.change(['ab']);
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
      expect(layers(), 1);
    }
  });

  testWidgets('under Reduce Motion a materializing island fuses with none of '
      'its neighbours on their layer, reading what they read, until it is '
      'fully there; one materializing out likewise; on real and fake glass', (
    tester,
  ) async {
    int layers() => find.byType(LiquidGlassLayer).evaluate().length;
    // The blend groups that gather each shape: a shape gathered by two
    // would fuse with the shapes of both.
    Map<RenderLiquidGlass, Set<RenderLiquidGlassBlendGroup>> groups() {
      final blends = tester.allRenderObjects
          .whereType<RenderLiquidGlassBlendGroup>()
          .toSet();
      return {
        for (final shape
            in tester.allRenderObjects.whereType<RenderLiquidGlass>().toSet())
          shape: {
            for (final blend in blends)
              if (blend.gatheredShapes.contains(shape)) blend,
          },
      };
    }

    RenderLiquidGlass shapeOf(String id) {
      RenderLiquidGlass? found;
      void visit(RenderObject node) {
        if (found != null) return;
        if (node is RenderLiquidGlass) {
          found = node;
          return;
        }
        node.visitChildren(visit);
      }

      visit(
        tester.renderObject(
          find
              .descendant(
                of: find.byKey(ValueKey(id)),
                matching: find.byType(LiquidGlass),
              )
              .first,
        ),
      );
      return found!;
    }

    // The shapes [shape] fuses with, itself included.
    Set<RenderLiquidGlass> fusedWith(RenderLiquidGlass shape) {
      final all = groups();
      final blend = all[shape]!.single;
      return {
        for (final MapEntry(key: other, value: blends) in all.entries)
          if (blends.contains(blend)) other,
      };
    }

    // No shape is gathered by two blend groups, and [apart] is alone in its.
    void expectApart(RenderLiquidGlass apart, String reason) {
      for (final blends in groups().values) {
        expect(blends.length, lessThanOrEqualTo(1), reason: reason);
      }
      expect(fusedWith(apart), {apart}, reason: reason);
    }

    for (final renderer in const [
      LiquidGlassRenderer(),
      FakeGlassRenderer(),
    ]) {
      final reason = '$renderer';
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _Bar(
          ids: const ['ab'],
          transition: GlassIslandTransition.materialize,
          reduceMotion: true,
          renderer: renderer,
        ),
      );
      await tester.pump();
      expect(layers(), 1, reason: reason);
      final bar = tester.state<_BarState>(find.byType(_Bar));
      bar.change(['ab', 'cdef']);
      await tester.pump();
      await tester.pump(glassPumpStep);
      var frames = 0;
      while (_frameOf(tester, 'cdef').opacity < 1) {
        expect(_frameOf(tester, 'cdef').apart, isTrue, reason: reason);
        expect(_frameOf(tester, 'cdef').blur, 0, reason: reason);
        expect(layers(), 1, reason: reason);
        expectApart(shapeOf('cdef'), reason);
        expect(fusedWith(shapeOf('ab')), contains(shapeOf('ab')));
        await tester.pump(glassPumpStep);
        expect(++frames, lessThan(60), reason: reason);
      }
      await tester.pumpAndSettle();
      expect(layers(), 1, reason: reason);
      expect(fusedWith(shapeOf('ab')), contains(shapeOf('cdef')));

      final kept = shapeOf('ab');
      bar.change(['ab']);
      await tester.pump();
      expect(_ghost(tester).apart, isTrue, reason: reason);
      await tester.pump(glassPumpStep);
      expect(layers(), 1, reason: reason);
      final leaving = [
        for (final MapEntry(key: shape, value: blends) in groups().entries)
          if (blends.isNotEmpty && !blends.contains(groups()[kept]!.single))
            shape,
      ];
      expect(leaving, hasLength(1), reason: reason);
      expectApart(leaving.single, reason);
      await tester.pumpAndSettle();
      expect(_ghosts(tester), isEmpty, reason: reason);
      expect(layers(), 1, reason: reason);
    }
  });

  testWidgets('a materializing island blurs with its content by 10 (1 - p) '
      'as it comes in and as it leaves, on the liquid and the flat '
      'renderers; under Reduce Motion, and with Prefer Cross-Fade '
      'Transitions, it fades with no blur', (tester) async {
    debugLiquidGlassReadsCopies = true;
    // Whether a blur stands over the island's content, and so over its
    // glass, which draws under the content.
    bool contentBlurred() {
      RenderObject? box = tester.renderObject(
        find.descendant(
          of: find.byKey(const ValueKey('cdef')),
          matching: find.byType(SizedBox),
        ),
      );
      while (box != null && !box.isRepaintBoundary) {
        box = box.parent;
      }
      for (
        Layer? layer = box?.debugLayer;
        layer != null;
        layer = layer.parent
      ) {
        if (layer is ImageFilterLayer) return true;
      }
      return false;
    }

    for (final renderer in [
      const LiquidGlassRenderer(),
      const FlatGlassRenderer(),
    ]) {
      final reason = '$renderer';
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _Bar(
          ids: const ['ab'],
          transition: GlassIslandTransition.materialize,
          renderer: renderer,
        ),
      );
      await tester.pump();
      final bar = tester.state<_BarState>(find.byType(_Bar));
      bar.change(['ab', 'cdef']);
      await tester.pump();
      expect(_frameOf(tester, 'cdef').blur, 10, reason: reason);
      await tester.pump(glassPumpStep);
      expect(
        _frameOf(tester, 'cdef').blur,
        moreOrLessEquals(10 * (1 - _frameOf(tester, 'cdef').opacity)),
        reason: reason,
      );
      await tester.pump(glassPumpStep);
      var frames = 0;
      while (_frameOf(tester, 'cdef').opacity < 1) {
        final frame = _frameOf(tester, 'cdef');
        expect(
          frame.blur,
          moreOrLessEquals(10 * (1 - frame.opacity)),
          reason: reason,
        );
        expect(contentBlurred(), isTrue, reason: reason);
        await tester.pump(glassPumpStep);
        expect(++frames, lessThan(60));
      }
      expect(_frameOf(tester, 'cdef').blur, 0, reason: reason);
      await tester.pumpAndSettle();
      expect(contentBlurred(), isFalse, reason: reason);

      bar.change(['ab']);
      await tester.pump();
      await tester.pump(glassPumpStep);
      for (var i = 0; i < 8; i++) {
        final ghost = _ghost(tester);
        expect(
          ghost.blur,
          moreOrLessEquals(10 * (1 - ghost.opacity)),
          reason: reason,
        );
        await tester.pump(glassPumpStep);
      }
      expect(tester.layers.whereType<ImageFilterLayer>(), isNotEmpty);
      await tester.pumpAndSettle();
      expect(tester.layers.whereType<ImageFilterLayer>(), isEmpty);
    }

    for (final prefersCrossFade in [false, true]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _Bar(
          ids: const ['ab'],
          transition: GlassIslandTransition.materialize,
          reduceMotion: true,
          prefersCrossFade: prefersCrossFade,
          renderer: const LiquidGlassRenderer(),
        ),
      );
      await tester.pump();
      tester.state<_BarState>(find.byType(_Bar)).change(['ab', 'cdef']);
      await tester.pump();
      for (var i = 0; i < 20; i++) {
        final frame = _frameOf(tester, 'cdef');
        expect(frame.blur, 0);
        expect(frame.scaleX, 1);
        await tester.pump(glassPumpStep);
      }
      expect(tester.layers.whereType<ImageFilterLayer>(), isEmpty);
    }
  });

  testWidgets('the island another grows out of or shrinks into blurs its '
      'content by 10 [S(t) - S(t - 0.16)] as it pulses, its glass staying '
      'in its group; several islands in one change pulse it once; none '
      'under Reduce Motion', (tester) async {
    // The partner's content blur, frame by frame, from the change on.
    Future<List<double>> sample() async {
      await tester.pump();
      final blurs = <double>[];
      for (var i = 0; i < 45; i++) {
        blurs.add(_frameOf(tester, 'ab').contentBlur);
        await tester.pump(glassPumpStep);
      }
      return blurs;
    }

    Future<List<double>> pulse(List<String> next) {
      tester.state<_BarState>(find.byType(_Bar)).change(next);
      return sample();
    }

    // Islands that stand where they stand whichever others show: one on
    // each side of 'ab', within the spacing.
    Widget fixed(List<String> ids, GlassRenderer renderer) => scenarioApp(
      GlassContainer(
        spacing: 12,
        child: SizedBox(
          width: 136,
          height: 44,
          child: Stack(
            children: [
              for (final id in ids)
                Positioned(
                  key: ValueKey(id),
                  left: const {'x': 0.0, 'ab': 48.0, 'cd': 96.0}[id],
                  top: 0,
                  width: 40,
                  height: 44,
                  child: GlassIsland(
                    id: id,
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        ),
      ),
      renderer: renderer,
    );

    void expectPulse(List<double> blurs, String reason) {
      final peak = blurs.reduce(math.max);
      final at = blurs.indexOf(peak) * glassPumpStep.inMicroseconds / 1e6;
      expect(peak, inInclusiveRange(7, 8), reason: reason);
      expect(at, inInclusiveRange(0.17, 0.26), reason: reason);
      expect(blurs[1], greaterThan(0), reason: reason);
      // Gone by about 0.47 s.
      expect(
        blurs.skip(32).every((blur) => blur < 0.05),
        isTrue,
        reason: reason,
      );
    }

    for (final renderer in [
      const LiquidGlassRenderer(),
      const FlatGlassRenderer(),
    ]) {
      final reason = '$renderer';
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_Bar(ids: const ['ab'], renderer: renderer));
      await tester.pump();
      final bar = tester.state<_BarState>(find.byType(_Bar));
      bar.change(['ab', 'cdef']);
      await tester.pump();
      final blurs = <double>[];
      for (var i = 0; i < 45; i++) {
        final blur = _frameOf(tester, 'ab').contentBlur;
        blurs.add(blur);
        expect(_frameOf(tester, 'cdef').contentBlur, 0, reason: reason);
        if (blur > 1) {
          expect(
            tester.layers.whereType<ImageFilterLayer>(),
            isNotEmpty,
            reason: reason,
          );
          if (renderer is LiquidGlassRenderer) {
            expect(find.byType(LiquidGlassLayer), findsOneWidget);
          }
        }
        await tester.pump(glassPumpStep);
      }
      expectPulse(blurs, reason);
      await tester.pumpAndSettle();
      expect(tester.layers.whereType<ImageFilterLayer>(), isEmpty);
      expectPulse(await pulse(['ab']), '$reason, removal');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(fixed(['ab'], renderer));
      await tester.pump();
      await tester.pumpWidget(fixed(['x', 'ab', 'cd'], renderer));
      expectPulse(await sample(), '$reason, two islands');
    }

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const _Bar(ids: ['ab'], reduceMotion: true));
    await tester.pump();
    final reduced = await pulse(['ab', 'cdef']);
    expect(reduced.every((blur) => blur == 0), isTrue);
  });

  testWidgets('under Reduce Motion an island with no neighbour fades in and '
      "out on its container's reduced spring, whatever the platform's "
      'setting', (
    tester,
  ) async {
    await tester.pumpWidget(
      const _Bar(ids: ['ab'], gap: 120, reduceMotion: true),
    );
    await tester.pump();
    tester.state<_BarState>(find.byType(_Bar)).change(['ab', 'cdef']);
    final reduced = MotionValue<double>(0)
      ..retarget(0, 1, spring: const Spring.response(0.5));
    for (var i = 0; i < 20; i++) {
      await tester.pump(glassPumpStep);
      final frame = _frameOf(tester, 'cdef');
      expect(frame.blur, 0);
      expect(
        frame.opacity,
        moreOrLessEquals(reduced.valueAt(pumpedSeconds(i)), epsilon: 1e-3),
        reason: 'frame $i',
      );
    }

    await tester.pump(const Duration(seconds: 2));
    tester.state<_BarState>(find.byType(_Bar)).change(['ab']);
    for (var i = 0; i < 20; i++) {
      await tester.pump(glassPumpStep);
      final leaving = [
        for (final body in tester.probeGlassContainer().leaving) body.opacity,
      ].reduce(math.max);
      expect(
        leaving,
        moreOrLessEquals(1 - reduced.valueAt(pumpedSeconds(i)), epsilon: 1e-3),
        reason: 'leaving, frame $i',
      );
    }
  });

  testWidgets('an identity transition, or a change without animation, '
      'shows and removes an island at once', (tester) async {
    await tester.pumpWidget(
      const _Bar(ids: ['ab'], transition: GlassIslandTransition.identity),
    );
    await tester.pump();
    final bar = tester.state<_BarState>(find.byType(_Bar));
    bar.change(['ab', 'cdef']);
    await tester.pump();
    expect(_frameOf(tester, 'cdef').rect, isNull);
    expect(_frameOf(tester, 'cdef').opacity, 1);
    bar.change(['ab']);
    await tester.pump();
    expect(_ghosts(tester), isEmpty);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const _Bar(ids: ['ab']));
    await tester.pump();
    final plain = tester.state<_BarState>(find.byType(_Bar));
    withoutAnimation(() => plain.change(['ab', 'cdef']));
    await tester.pump();
    expect(_frameOf(tester, 'cdef').rect, isNull);
    expect(_frameOf(tester, 'cdef').opacity, 1);
    withoutAnimation(() => plain.change(['ab']));
    await tester.pump();
    expect(_ghosts(tester), isEmpty);
  });

  testWidgets('under Reduce Motion with Prefer Cross-Fade Transitions off '
      'an island slides out of its neighbour at full size and opaque, '
      'critically damped, and slides back as it leaves', (tester) async {
    await tester.pumpWidget(
      const _Bar(ids: ['ab'], reduceMotion: true, prefersCrossFade: false),
    );
    await tester.pump();
    final bar = tester.state<_BarState>(find.byType(_Bar));
    bar.change(['ab', 'cdef']);
    await tester.pump();
    final neighbour = _boxOf(tester, 'ab');
    final box = _boxOf(tester, 'cdef');
    final start = _frameOf(tester, 'cdef');
    final drawn = start.rect!.shift(box.topLeft);
    expect(drawn.size, box.size);
    expect(drawn.center.dx, moreOrLessEquals(neighbour.center.dx));
    expect(start.opacity, 1);
    var furthest = 0.0;
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
      final rect = _frameOf(tester, 'cdef').rect;
      if (rect != null) {
        final left = rect.shift(box.topLeft).left;
        if (left > furthest) furthest = left;
      }
    }
    expect(furthest, lessThanOrEqualTo(box.left + 0.01));
    await tester.pumpAndSettle();
    expect(_frameOf(tester, 'cdef').rect, isNull);

    final container = tester.getRect(find.byType(GlassContainer));
    bar.change(['ab']);
    await tester.pump();
    final leaving = _ghost(tester);
    expect(leaving.opacity, 1);
    expect(leaving.scaleX, 1);
    await tester.pumpMotionFrames(10);
    final sliding = _ghost(tester).rect!.shift(container.topLeft);
    expect(sliding.size, box.size);
    expect(sliding.left, lessThan(box.left));
    await tester.pumpAndSettle();
    expect(_ghosts(tester), isEmpty);
  });

  testWidgets('an island that leaves shrinks into its neighbour, drawn by '
      'its container', (tester) async {
    await tester.pumpWidget(const _Bar(ids: ['ab', 'cdef']));
    await tester.pump();
    final leaving = _boxOf(tester, 'cdef');
    final neighbour = _boxOf(tester, 'ab');
    final container = tester.getRect(find.byType(GlassContainer));
    tester.state<_BarState>(find.byType(_Bar)).change(['ab']);
    await tester.pump();
    final ghost = _ghost(tester);
    expect(ghost.opacity, 1);
    expect(ghost.rect!.shift(container.topLeft), leaving);
    await tester.pumpMotionFrames(6);
    expect(_ghost(tester).opacity, inExclusiveRange(0, 1));
    await tester.pumpMotionFrames(6);
    final shrunk = _ghost(tester).rect!.shift(container.topLeft);
    expect(shrunk.width, lessThan(leaving.width / 2));
    expect(
      (shrunk.center - _boxOf(tester, 'ab').center).distance,
      lessThan((leaving.center - neighbour.center).distance / 2),
    );
    await tester.pumpAndSettle();
    expect(_ghosts(tester), isEmpty);
  });

  testWidgets('an island its controller lets leave at once leaves no glass '
      'under a change that animates', (tester) async {
    final controller = GlassContainerController();
    await tester.pumpWidget(
      _Bar(ids: const ['ab', 'cdef'], controller: controller),
    );
    await tester.pump();
    controller.leavesAtOnce = {'cdef'};
    tester.state<_BarState>(find.byType(_Bar)).change(['ab']);
    await tester.pump();
    expect(_ghosts(tester), isEmpty);
    await tester.pumpMotionFrames(6);
    expect(_ghosts(tester), isEmpty);
  });

  testWidgets('a leaving island that has faded out does not come back as '
      'its spring rings past nothing', (tester) async {
    await tester.pumpWidget(const _Bar(ids: ['ab', 'cdef']));
    await tester.pump();
    tester.state<_BarState>(find.byType(_Bar)).change(['ab']);
    await tester.pump();
    expect(_ghosts(tester), hasLength(1));
    var faded = false;
    for (var i = 0; i < 120; i++) {
      await tester.pump(glassPumpStep);
      final shown = _ghosts(tester);
      if (shown.isEmpty) {
        faded = true;
      } else {
        expect(faded, isFalse, reason: 'shown again at frame $i: $shown');
      }
    }
    expect(faded, isTrue);
  });

  testWidgets("a leaving island's content leaves with its glass, as it "
      'last drew, and is let go once the glass rests', (tester) async {
    await tester.pumpWidget(const _Bar(ids: ['ab', 'cdef'], gap: 100));
    await tester.pump();
    await tester.pump();
    final leaving = _boxOf(tester, 'cdef');
    tester.state<_BarState>(find.byType(_Bar)).change(['ab']);
    await tester.pump();
    expectLeavingContentOver(tester, leaving);
    await tester.pumpAndSettle();
    for (final painter in tester.renderObjectList(leavingContents)) {
      expect(painter, paintsNothing);
    }
  });

  testWidgets('the content of an island that leaves from the end of its '
      'container is seen to go, alone or as another comes in its place', (
    tester,
  ) async {
    const ink = Color(0xFF000000);
    final boundary = GlobalKey();
    Widget bar(String? id) => scenarioApp(
      RepaintBoundary(
        key: boundary,
        child: SizedBox(
          width: 300,
          height: 60,
          child: GlassContainer(
            spacing: 8,
            child: Align(
              alignment: Alignment.centerRight,
              child: id == null
                  ? null
                  : GlassIsland(
                      key: ValueKey(id),
                      id: id,
                      child: SizedBox.square(
                        dimension: 60,
                        child: id == 'inked'
                            ? const Center(
                                child: ColoredBox(
                                  color: ink,
                                  child: SizedBox.square(dimension: 20),
                                ),
                              )
                            : null,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
    Future<int> inked() async => (await tester.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final bytes = (await image.toByteData())!;
      image.dispose();
      var count = 0;
      for (var at = 0; at < bytes.lengthInBytes; at += 4) {
        if (bytes.getUint32(at) == 0x000000FF) count++;
      }
      return count;
    }))!;
    for (final next in [null, 'plain']) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(bar('inked'));
      await tester.pumpAndSettle();
      expect(await inked(), 400);
      await tester.pumpWidget(bar(next));
      expect(await inked(), greaterThan(300), reason: 'as it turns to $next');
      await tester.pumpAndSettle();
      expect(await inked(), 0);
    }
  });

  testWidgets('islands leaving in one frame, or while another leaves, each '
      'leave on their own, in their own glass', (tester) async {
    await tester.pumpWidget(const _Bar(ids: ['a', 'bb', 'ccc', 'dddd']));
    await tester.pump();
    await tester.pump();
    final bar = tester.state<_BarState>(find.byType(_Bar));
    bar.change(['a']);
    await tester.pump();
    expect(_ghosts(tester), hasLength(3));
    await tester.pumpMotionFrames(3);
    expect(_ghosts(tester), hasLength(3));
    await tester.pumpAndSettle();
    expect(_ghosts(tester), isEmpty);

    bar.change(['a', 'bb', 'ccc']);
    await tester.pumpAndSettle();
    bar.change(['a', 'bb']);
    await tester.pumpMotionFrames(3);
    bar.change(['a']);
    await tester.pump();
    expect(_ghosts(tester), hasLength(2));
    await tester.pumpAndSettle();
    expect(_ghosts(tester), isEmpty);
  });

  testWidgets('a clear island leaves in clear glass', (tester) async {
    await tester.pumpWidget(
      scenarioApp(
        const _ClearPair(both: true),
      ),
    );
    await tester.pump();
    await tester.pump();
    tester.state<_ClearPairState>(find.byType(_ClearPair)).drop();
    await tester.pump();
    final leaving = _surfaceDrawing(tester, _ghost(tester));
    expect(leaving.glass, const Glass.clear());
    await tester.pumpAndSettle();
  });

  testWidgets('islands of one union draw one body over their bounding box, '
      "in the first one's shape, and only their content", (tester) async {
    Widget union({required bool joins, Glass glass = const Glass.regular()}) =>
        scenarioApp(
          GlassContainer(
            spacing: 12,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassIsland(
                  key: const ValueKey('a'),
                  union: #pair,
                  glass: glass,
                  shape: const LiquidRoundedSuperellipse(radius: 10),
                  child: const SizedBox(width: 60, height: 44),
                ),
                const SizedBox(width: 20),
                GlassIsland(
                  key: const ValueKey('b'),
                  union: joins ? #pair : null,
                  glass: glass,
                  child: const SizedBox(width: 80, height: 44),
                ),
                const SizedBox(width: 20),
                const GlassIsland(
                  key: ValueKey('c'),
                  child: SizedBox(width: 40, height: 44),
                ),
              ],
            ),
          ),
        );
    GlassFrame body() => tester.probeGlassContainer().unions.single.frame;
    bool ownGlass(String id) => find
        .descendant(
          of: find.byKey(ValueKey(id)),
          matching: find.byType(GlassSurface),
        )
        .evaluate()
        .isNotEmpty;

    await tester.pumpWidget(union(joins: true));
    await tester.pump();
    await tester.pump();
    final container = tester.getRect(find.byType(GlassContainer));
    final a = tester.getRect(find.byKey(const ValueKey('a')));
    final b = tester.getRect(find.byKey(const ValueKey('b')));
    final drawn = body();
    expect(drawn.rect!.shift(container.topLeft), a.expandToInclude(b));
    expect(drawn.shape, const LiquidRoundedSuperellipse(radius: 10));
    expect(drawn.opacity, 1);
    expect(ownGlass('a'), isFalse);
    expect(ownGlass('b'), isFalse);
    expect(ownGlass('c'), isTrue);

    await tester.pumpWidget(union(joins: false));
    await tester.pumpAndSettle();
    expect(body().rect!.shift(container.topLeft), a);
    expect(ownGlass('b'), isTrue);

    await tester.pumpWidget(union(joins: true, glass: const Glass.clear()));
    await tester.pump();
    await tester.pump();
    final unionBody = tester.widget<GlassSurface>(
      find.descendant(
        of: find.byType(GlassContainer),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is GlassSurface &&
              widget.frame is! MotionSelection<GlassFrame>,
        ),
      ),
    );
    expect(unionBody.glass, const Glass.clear());
  });

  testWidgets("the kit's container probe lists the bodies the container "
      "builds, each as the kind that built it: islands' own, a union's and "
      'one leaving', (tester) async {
    Widget scene(List<String> ids) => scenarioApp(
      GlassContainer(
        spacing: 12,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final id in ids) ...[
              if (id != ids.first) const SizedBox(width: 8),
              GlassIsland(
                key: ValueKey(id),
                id: id,
                union: id.startsWith('u') ? 'pair' : null,
                child: SizedBox(width: id.length * 20.0, height: 44),
              ),
            ],
          ],
        ),
      ),
    );
    void expectProbeIsBuilt(String moment) {
      final probe = tester.probeGlassContainer();
      final kinds = Map<GlassFrame, GlassContainerBodyKind>.identity();
      for (final body in probe.bodies) {
        kinds[body.frame] = body.kind;
      }
      final built = find
          .descendant(
            of: find.byType(GlassContainer),
            matching: find.byType(GlassSurface),
          )
          .evaluate();
      expect(built, hasLength(probe.bodies.length), reason: moment);
      for (final element in built) {
        final surface = element.widget as GlassSurface;
        final kind =
            element.findAncestorWidgetOfExactType<GlassIsland>() != null
            ? GlassContainerBodyKind.island
            : surface.frame is MotionSelection<GlassFrame>
            ? GlassContainerBodyKind.leaving
            : GlassContainerBodyKind.union;
        expect(kinds[surface.frame!.value], kind, reason: moment);
      }
    }

    await tester.pumpWidget(scene(['abc', 'u1', 'u22', 'de']));
    await tester.pump();
    expectProbeIsBuilt('at rest');
    expect(tester.probeGlassContainer().unions, hasLength(1));
    await tester.pumpWidget(scene(['u1', 'u22', 'de']));
    for (var i = 0; i < 12; i++) {
      await tester.pump(glassPumpStep);
      expectProbeIsBuilt('frame $i of a leave');
    }
    expect(tester.probeGlassContainer().leaving, isNotEmpty);
  });

  testWidgets('clear and regular islands of one union draw a body each, '
      'each over its own islands', (tester) async {
    Widget union({required Glass middle}) => scenarioApp(
      GlassContainer(
        spacing: 12,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const GlassIsland(
              key: ValueKey('a'),
              union: #pair,
              child: SizedBox(width: 60, height: 44),
            ),
            const SizedBox(width: 20),
            GlassIsland(
              key: const ValueKey('b'),
              union: #pair,
              glass: middle,
              child: const SizedBox(width: 80, height: 44),
            ),
            const SizedBox(width: 20),
            const GlassIsland(
              key: ValueKey('c'),
              union: #pair,
              child: SizedBox(width: 40, height: 44),
            ),
          ],
        ),
      ),
    );
    List<GlassSurface> bodies() => tester
        .widgetList<GlassSurface>(
          find.descendant(
            of: find.byType(GlassContainer),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is GlassSurface &&
                  widget.frame is! MotionSelection<GlassFrame>,
            ),
          ),
        )
        .toList();
    Rect box(String id) => tester.getRect(find.byKey(ValueKey(id)));

    await tester.pumpWidget(union(middle: const Glass.clear()));
    await tester.pump();
    await tester.pump();
    final container = tester.getRect(find.byType(GlassContainer));
    final drawn = {
      for (final body in bodies())
        body.glass.isClear: body.frame!.value.rect!.shift(container.topLeft),
    };
    expect(bodies(), hasLength(2));
    expect(drawn[false], box('a').expandToInclude(box('c')));
    expect(drawn[true], box('b'));

    await tester.pumpWidget(union(middle: const Glass.regular()));
    await tester.pump();
    await tester.pump();
    expect(bodies(), hasLength(1));
    expect(
      bodies().single.frame!.value.rect!.shift(container.topLeft),
      box('a').expandToInclude(box('c')),
    );
  });

  testWidgets('an island whose id another island takes in the same build '
      'flies there, and no ghost is drawn', (tester) async {
    await tester.pumpWidget(scenarioApp(const _Swap()));
    await tester.pump();
    final from = tester.getRect(find.byKey(const ValueKey('left')));
    tester.state<_SwapState>(find.byType(_Swap)).swap();
    await tester.pump();
    final box = tester.getRect(find.byKey(const ValueKey('right')));
    final frame = tester
        .widget<GlassSurface>(
          find.descendant(
            of: find.byKey(const ValueKey('right')),
            matching: find.byType(GlassSurface),
          ),
        )
        .frame!
        .value;
    expect(frame.rect!.shift(box.topLeft), rectMoreOrLessEquals(from));
    expect(_ghosts(tester), isEmpty);
    await tester.pumpAndSettle();
  });

  testWidgets('under Reduce Motion an island whose id another island takes '
      'in the same build refuses the match: it fades in at its own place '
      'and the old one fades out at its own, neither growing', (tester) async {
    await tester.pumpWidget(scenarioApp(const _Swap(), reduceMotion: true));
    await tester.pump();
    await tester.pump();
    tester.state<_SwapState>(find.byType(_Swap)).swap();
    await tester.pump();
    GlassFrame arriving() => tester
        .widget<GlassSurface>(
          find.descendant(
            of: find.byKey(const ValueKey('right')),
            matching: find.byType(GlassSurface),
          ),
        )
        .frame!
        .value;
    await tester.pumpMotionFrames(3);
    expect(arriving().rect, isNull);
    expect(arriving().opacity, inExclusiveRange(0, 1));
    expect(arriving().scaleX, 1);
    final leaving = _ghost(tester);
    expect(leaving.opacity, inExclusiveRange(0, 1));
    expect(leaving.scaleX, 1);
    expect(leaving.rect!.left, 0);
    await tester.pumpAndSettle();
    expect(arriving().opacity, 1);
    expect(_ghosts(tester), isEmpty);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}

class const _ClearPair({required final bool both}) extends StatefulWidget {
  @override
  State<_ClearPair> createState() => _ClearPairState();
}

class _ClearPairState() extends State<_ClearPair> {
  late bool both = widget.both;

  void drop() => setState(() => both = false);

  @override
  Widget build(BuildContext context) => GlassContainer(
    spacing: 12,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GlassIsland(
          key: ValueKey('stays'),
          id: #stays,
          child: SizedBox(width: 44, height: 44),
        ),
        if (both) ...[
          const SizedBox(width: 100),
          const GlassIsland(
            key: ValueKey('clear'),
            id: #clear,
            glass: Glass.clear(),
            child: SizedBox(width: 44, height: 44),
          ),
        ],
      ],
    ),
  );
}

class const _Swap() extends StatefulWidget {
  @override
  State<_Swap> createState() => _SwapState();
}

class _SwapState() extends State<_Swap> {
  bool right = false;

  void swap() => setState(() => right = !right);

  @override
  Widget build(BuildContext context) => GlassContainer(
    spacing: 12,
    child: SizedBox(
      width: 400,
      height: 100,
      child: Stack(
        children: [
          if (!right)
            const Positioned(
              left: 0,
              top: 0,
              child: GlassIsland(
                key: ValueKey('left'),
                id: #moving,
                child: SizedBox(width: 60, height: 44),
              ),
            )
          else
            const Positioned(
              left: 300,
              top: 40,
              child: GlassIsland(
                key: ValueKey('right'),
                id: #moving,
                child: SizedBox(width: 90, height: 44),
              ),
            ),
        ],
      ),
    ),
  );
}
