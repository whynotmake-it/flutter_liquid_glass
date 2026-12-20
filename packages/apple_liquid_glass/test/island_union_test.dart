// A union of glass islands comes into its container and leaves it as one
// body, and its members' content, which has no glass of its own, comes and
// goes with it (islands passport, per-change resolution: a union is one
// element; timing: what a match holds is its appearance).

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/surfaces/island.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart'
    show LiquidGlassLayer;
import 'package:liquid_glass_renderer/src/rendering/liquid_glass.dart'
    show RenderLiquidGlass;
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_blend_group.dart'
    show RenderLiquidGlassBlendGroup;

import 'motion_laws/support/onset.dart' show pumpedSeconds, springProgress;
import 'scenarios/scenario_support.dart';

const double _item = 44;
const double _height = 48;

/// Capsules in a row, each a union named by its first string of 44 x 48
/// items, 12 apart, or [gap] apart, in a container with a spacing of 12; in
/// a MotionLayout when [slides]. Each item's glass is regular, in its tint
/// in [tints].
class const _Bar({
  required final List<(String, List<String>)> capsules,
  final bool slides = false,
  final double gap = 12,
  final bool reduceMotion = false,
  final Map<String, Color> tints = const {},
  final GlassRenderer? renderer,
  final GlassIslandTransition transition = GlassIslandTransition.matched,
}) extends StatefulWidget {
  @override
  State<_Bar> createState() => _BarState();
}

class _BarState() extends State<_Bar> {
  late List<(String, List<String>)> capsules = widget.capsules;
  late Map<String, Color> tints = widget.tints;
  bool clear = false;

  void show(List<(String, List<String>)> next) =>
      setState(() => capsules = next);

  void restyle(Map<String, Color> next, {bool clear = false}) => setState(() {
    tints = next;
    this.clear = clear;
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final (index, (name, ids)) in capsules.indexed) ...[
        if (index > 0) SizedBox(key: ValueKey('gap-$name'), width: widget.gap),
        for (final id in ids)
          GlassIsland(
            key: ValueKey(id),
            id: id,
            union: name,
            glass: clear
                ? Glass.clear(tint: tints[id])
                : Glass.regular(tint: tints[id]),
            transition: widget.transition,
            child: SizedBox(
              key: ValueKey('content-$id'),
              width: _item,
              height: _height,
            ),
          ),
      ],
    ];
    return scenarioApp(
      GlassContainer(
        spacing: 12,
        child: widget.slides
            ? MotionLayout(
                layoutBuilder: (context, children) =>
                    Row(mainAxisSize: MainAxisSize.min, children: children),
                children: items,
              )
            : Row(mainAxisSize: MainAxisSize.min, children: items),
      ),
      reduceMotion: widget.reduceMotion,
      prefersCrossFade: false,
      renderer: widget.renderer,
    );
  }
}

_BarState _bar(WidgetTester tester) =>
    tester.state<_BarState>(find.byType(_Bar));

/// The union bodies the container builds, whether they show or not, left
/// to right as their bodies stand, in the container's coordinates.
List<GlassFrame> _unions(WidgetTester tester) => [
  for (final body in tester.probeGlassContainer().unions)
    if (body.frame.rect != Rect.zero) body.frame,
]..sort((a, b) => a.rect!.left.compareTo(b.rect!.left));

/// The bodies the container draws for islands leaving on their own glass.
List<GlassFrame> _ghosts(WidgetTester tester) => [
  for (final body in tester.probeGlassContainer().leaving)
    if (body.isShown) body.frame,
];

/// The island's own body as it draws now, while it draws one.
GlassFrame? _own(WidgetTester tester, String id) =>
    tester.probeGlassContainer().island(find.byKey(ValueKey(id)))?.frame;

/// The liquid glass shape of the union body [body] of [_unions].
RenderLiquidGlass _unionShape(WidgetTester tester, GlassFrame body) {
  final surface = tester
      .widgetList<GlassSurface>(find.byType(GlassSurface))
      .firstWhere((surface) => identical(surface.frame!.value, body));
  RenderLiquidGlass? found;
  void visit(RenderObject node) {
    if (found != null) return;
    if (node is RenderLiquidGlass) {
      found = node;
      return;
    }
    node.visitChildren(visit);
  }

  visit(tester.renderObject(find.byWidget(surface)));
  return found!;
}

Rect _content(WidgetTester tester, String id) =>
    tester.getRect(find.byKey(ValueKey('content-$id')));

/// The opacity at which the container paints each content of a union
/// member that left with no presence owner, read from its paint.
List<double> _memberContents(WidgetTester tester) {
  final canvas = TestRecordingCanvas();
  for (final leaves in tester.allRenderObjects.where(
    (object) => object.runtimeType.toString() == '_RenderMemberLeaves',
  )) {
    leaves.paint(TestRecordingPaintingContext(canvas), Offset.zero);
  }
  return [
    for (final call in canvas.invocations)
      if (call.invocation.memberName == #saveLayer)
        (call.invocation.positionalArguments[1] as Paint).color.a,
  ];
}

Offset _origin(WidgetTester tester) =>
    tester.getTopLeft(find.byType(GlassContainer));

/// The opacity and blur a member's content is drawn with, from the layers
/// right above its own: 1 and 0 where none is pushed, and no opacity where
/// it is not painted.
(double, double) _drawnContent(WidgetTester tester, String id) {
  var child = tester.renderObject(find.byKey(ValueKey('content-$id')));
  Layer? layer;
  for (var parent = child.parent; parent != null; parent = parent.parent) {
    if (!parent.paintsChild(child)) return (0, 0);
    layer ??= child.debugLayer;
    child = parent;
  }
  var opacity = 1.0;
  var blur = 0.0;
  for (var above = layer?.parent; above != null; above = above.parent) {
    switch (above) {
      case OpacityLayer(:final alpha):
        opacity = (alpha ?? 255) / 255;
      case ImageFilterLayer(:final imageFilter?):
        final description = imageFilter.toString();
        expect(description, endsWith(', decal)'), reason: 'a decal blur');
        blur = double.parse(
          RegExp(r'blur\(([0-9.]+),').firstMatch(description)!.group(1)!,
        );
      case TransformLayer():
        break;
      default:
        return (opacity, blur);
    }
  }
  return (opacity, blur);
}

/// The surface the container builds for the one union body.
GlassSurface _unionSurface(WidgetTester tester) => tester.widget<GlassSurface>(
  find.descendant(
    of: find.byType(GlassContainer),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is GlassSurface &&
          widget.frame is! MotionSelection<GlassFrame> &&
          widget.child is SizedBox,
    ),
  ),
);

const _blue = Color(0xFF0A84FF);
const _red = Color(0xFFFF453A);

void main() {
  testWidgets("a union born in a cut, under Reduce Motion or in its "
      "container's first frame draws one body in that frame: the "
      'container builds one surface at its bounds, and its members none of '
      'their own', (tester) async {
    // The glass the container's subtree builds where it shows, in the
    // container's coordinates.
    List<Rect> built() => [
      for (final surface in tester.widgetList<GlassSurface>(
        find.descendant(
          of: find.byType(GlassContainer),
          matching: find.byType(GlassSurface),
        ),
      ))
        if (surface.frame!.value
            case GlassFrame(
              :final rect?,
              :final opacity,
            )
            when opacity > 0)
          rect,
    ];
    // The liquid glass shapes the container draws, by the size of each.
    List<Size> shapes() => [
      for (final shape in {
        ...tester.allRenderObjects.whereType<RenderLiquidGlass>(),
      })
        if (shape.visibility > 0) shape.size,
    ];
    const union = Rect.fromLTWH(0, 0, 2 * _item, _height);
    for (final (name, change, reduceMotion, first) in [
      ('first frame', (VoidCallback run) => run(), false, true),
      ('cut', withoutAnimation, false, false),
      ('Reduce Motion', (VoidCallback run) => run(), true, false),
    ]) {
      for (final renderer in const [
        FlatGlassRenderer(),
        LiquidGlassRenderer(),
      ]) {
        final reason = '$name, $renderer';
        await tester.pumpWidget(const SizedBox());
        if (first) {
          await tester.pumpWidget(
            _Bar(
              capsules: const [
                ('a', ['x', 'y']),
              ],
              renderer: renderer,
            ),
          );
        } else {
          await tester.pumpWidget(
            _Bar(
              capsules: const [
                ('a', ['w']),
              ],
              gap: 100,
              reduceMotion: reduceMotion,
              renderer: renderer,
            ),
          );
          await tester.pumpAndSettle();
          change(
            () => _bar(tester).show(const [
              ('b', ['x', 'y']),
            ]),
          );
          await tester.pump();
        }
        expect(_own(tester, 'x'), isNull, reason: reason);
        expect(_own(tester, 'y'), isNull, reason: reason);
        final drawn = GlassContainer.debugDrawn(
          tester.element(find.byType(GlassContainer)),
        );
        expect(drawn.islands, isEmpty, reason: reason);
        if (reduceMotion) continue;
        expect(built(), [union], reason: reason);
        expect(
          [
            for (final frame in drawn.unions)
              if (frame.opacity > 0) frame.rect,
          ],
          [union],
          reason: reason,
        );
        if (renderer is LiquidGlassRenderer) {
          expect(shapes(), [union.size], reason: reason);
        }
      }
    }
  });

  testWidgets('a union materializing out draws apart from the first frame '
      "of its leave: a blend group of its own gathers its body on the group's "
      'layer to its last frame, and its content blurs', (
    tester,
  ) async {
    int layers() => find.byType(LiquidGlassLayer).evaluate().length;
    await tester.pumpWidget(
      const _Bar(
        capsules: [
          ('a', ['x', 'y']),
          ('b', ['z']),
        ],
        gap: 100,
        renderer: LiquidGlassRenderer(),
        transition: GlassIslandTransition.materialize,
      ),
    );
    await tester.pumpAndSettle();
    final kept = _unionShape(tester, _unions(tester).last);
    _bar(tester).show(const [
      ('b', ['z']),
    ]);
    await tester.pump();
    final leaving = _unions(tester).first;
    expect(leaving.apart, isTrue);
    expect(layers(), 1);
    final shape = _unionShape(tester, leaving);
    final gathering = {
      for (final blend
          in tester.allRenderObjects.whereType<RenderLiquidGlassBlendGroup>())
        if (blend.gatheredShapes.contains(shape)) blend,
    };
    expect(gathering, hasLength(1));
    expect(gathering.single.gatheredShapes, isNot(contains(kept)));
    for (var i = 0; i < 8; i++) {
      await tester.pump(glassPumpStep);
      expect(layers(), 1);
      expect(gathering.single.gatheredShapes, contains(shape));
      expect(gathering.single.gatheredShapes, isNot(contains(kept)));
    }
  });

  testWidgets("under its container's Reduce Motion a union born whole and "
      'one leaving whole take the reduced appearance from their first frame: '
      'no blur, whatever the platform says', (tester) async {
    addTearDown(() => MotionTraits.debugPlatformOverride = null);
    MotionTraits.debugPlatformOverride = const MotionTraits();
    await tester.pumpWidget(
      const _Bar(
        capsules: [
          ('a', ['w']),
        ],
        gap: 100,
        reduceMotion: true,
        transition: GlassIslandTransition.materialize,
      ),
    );
    await tester.pumpAndSettle();
    _bar(tester).show(const [
      ('a', ['w']),
      ('b', ['x', 'y']),
    ]);
    await tester.pump();
    for (var frame = 0; frame < 12; frame++) {
      expect(_unions(tester), hasLength(2), reason: 'frame $frame');
      expect(_unions(tester).last.blur, 0, reason: 'frame $frame');
      await tester.pump(glassPumpStep);
    }
    await tester.pumpAndSettle();
    _bar(tester).show(const [
      ('a', ['w']),
    ]);
    await tester.pump();
    for (var frame = 0; frame < 12; frame++) {
      for (final union in _unions(tester)) {
        expect(union.blur, 0, reason: 'frame $frame');
      }
      await tester.pump(glassPumpStep);
    }
  });

  testWidgets('members joining a union inside the layout of a lazy list or '
      'a layout builder draw one body', (tester) async {
    for (final lazy in [true, false]) {
      final members = [
        for (final id in ['x', 'y'])
          GlassIsland(
            key: ValueKey(id),
            union: 'u',
            child: const SizedBox(width: _item, height: _height),
          ),
      ];
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 2 * _item,
                height: 200,
                child: GlassContainer(
                  child: lazy
                      ? ListView.builder(
                          itemCount: 1,
                          itemBuilder: (context, _) => Row(children: members),
                        )
                      : LayoutBuilder(
                          builder: (context, _) => Row(children: members),
                        ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'lazy: $lazy');
      expect(_own(tester, 'x'), isNull, reason: 'lazy: $lazy');
      expect(_unions(tester), hasLength(1), reason: 'lazy: $lazy');
    }
  });

  testWidgets('a union whose members all come in together grows out of the '
      'neighbour beside it as one body, from a fifth of the smaller size at '
      "that neighbour's center, held for the stagger, while the neighbour "
      "swells and is pushed toward it; the members' own glass never shows, "
      'and their content grows from a fifth of its size at its own center, '
      'blurred 10, held with the body', (tester) async {
    await tester.pumpWidget(
      const _Bar(
        capsules: [
          ('a', ['x']),
        ],
      ),
    );
    await tester.pump();
    final x = _content(tester, 'x');
    _bar(tester).show(const [
      ('a', ['x']),
      ('b', ['y', 'z']),
    ]);
    await tester.pump();
    for (final id in ['y', 'z']) {
      expect(_own(tester, id)?.opacity ?? 0, lessThan(0.01), reason: id);
    }
    await tester.pump(glassPumpStep);
    final y = _content(tester, 'y');
    expect(y.width, moreOrLessEquals(_item / 5));
    expect(y.height, moreOrLessEquals(_height / 5));
    expect(y.center.dx, moreOrLessEquals(x.right + 12 + _item / 2));
    expect(y.center.dy, moreOrLessEquals(x.center.dy));
    final unions = _unions(tester);
    expect(unions, hasLength(2));
    final born = unions.last;
    expect(born.opacity, 0);
    expect(born.rect!.width, lessThan(_item / 2));
    expect(born.rect!.center.dx, lessThan(x.right - _origin(tester).dx + 12));
    expect(_drawnContent(tester, 'y').$1, 0);
    final hold = GlassContainerVariant.standard.stagger(
      const Offset(_item + 12 + _item - _item / 2, 0),
      const Size(_item + 12 + 2 * _item, _height),
    );
    expect(hold, moreOrLessEquals(0.3));
    var widest = 1.0;
    var pushed = 0.0;
    var shownAt = double.nan;
    var blurred = 0.0;
    for (var i = 2; i < 50; i++) {
      await tester.pump(glassPumpStep);
      final [a, b] = _unions(tester);
      if (a.scaleX > widest) widest = a.scaleX;
      final left = a.rect!.center.dx - a.rect!.width * a.scaleX / 2;
      if (left > pushed) pushed = left;
      if (shownAt.isNaN && b.opacity > 0.01) {
        shownAt = pumpedSeconds(i);
        blurred = _drawnContent(tester, 'y').$2;
      }
    }
    expect(shownAt, inInclusiveRange(hold, hold + 0.05));
    expect(blurred, inInclusiveRange(8, 10));
    expect(widest, greaterThan(1.05));
    expect(pushed, greaterThan(1));
    await tester.pumpAndSettle();
    expect(_content(tester, 'y').size, const Size(_item, _height));
    expect(_drawnContent(tester, 'y'), (1.0, 0.0));
    expect(
      _unions(tester).last.rect!.shift(_origin(tester)),
      _content(tester, 'y').expandToInclude(_content(tester, 'z')),
    );
  });

  testWidgets('a union whose members all come in beyond the spacing '
      'materializes as one body: from nothing, 16 points larger on each side '
      'and blurred 10, apart from its neighbours, its content fading in with '
      'it; a change that cuts unmatched islands shows it at once, as does one '
      'without animation', (tester) async {
    for (final (index, change) in <void Function(VoidCallback)>[
      (changes) => changes(),
      (changes) => withGlassContainerAnimation(
        changes,
        change: const GlassContainerChange(cutsUnmatchedInserts: true),
      ),
      withoutAnimation,
    ].indexed) {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const _Bar(
          gap: 40,
          capsules: [
            ('a', ['x']),
          ],
        ),
      );
      await tester.pump();
      change(
        () => _bar(tester).show(const [
          ('a', ['x']),
          ('b', ['y', 'z']),
        ]),
      );
      await tester.pump();
      await tester.pump(glassPumpStep);
      final born = _unions(tester).last;
      if (index > 0) {
        expect(born.opacity, 1, reason: '$index');
        expect(born.scaleX, 1, reason: '$index');
        expect(_content(tester, 'y').width, _item, reason: '$index');
        continue;
      }
      expect(born.opacity, lessThan(0.2));
      expect(born.apart, isTrue);
      expect(born.scaleX, greaterThan(1 + 14 / (2 * _item)));
      expect(born.scaleX, lessThan(1 + 16 / (2 * _item) + 1e-9));
      expect(born.blur, greaterThan(8));
      final (opacity, blur) = _drawnContent(tester, 'y');
      expect(opacity, lessThan(0.2));
      expect(blur, greaterThan(8));
      expect(_content(tester, 'y').width, greaterThan(_item));
      await tester.pumpAndSettle();
      final rest = _unions(tester).last;
      expect(rest.opacity, 1);
      expect(rest.apart, isFalse);
      expect(_content(tester, 'y').width, _item);
    }
  });

  testWidgets('the last members of a union leave as one body: it shrinks '
      'into the neighbour beside it, which swells; with no presence owner '
      'their content leaves as images the container draws, with no glass of '
      'their own, and the union goes once its body has gone', (tester) async {
    await tester.pumpWidget(
      const _Bar(
        capsules: [
          ('a', ['x']),
          ('b', ['y', 'z']),
        ],
      ),
    );
    await tester.pump();
    final before = _unions(tester).last;
    final snapshots = debugGlassIslandSnapshots;
    _bar(tester).show(const [
      ('a', ['x']),
    ]);
    await tester.pump();
    expect(debugGlassIslandSnapshots, snapshots + 2);
    var widest = 1.0;
    for (var i = 0; i < 12; i++) {
      await tester.pump(glassPumpStep);
      expect(_ghosts(tester), isEmpty);
      final unions = _unions(tester);
      expect(unions, hasLength(2));
      if (unions.first.scaleX > widest) widest = unions.first.scaleX;
    }
    final leaving = _unions(tester).last;
    expect(leaving.rect!.width, lessThan(before.rect!.width / 2));
    expect(leaving.rect!.center.dx, lessThan(before.rect!.center.dx));
    expect(leaving.opacity, lessThan(0.5));
    expect(widest, greaterThan(1.05));
    await tester.pumpAndSettle();
    expect(_unions(tester), hasLength(1));
  });

  testWidgets("the content of a union's last members leaving with no "
      "presence owner fades on the container's traits, whatever the "
      "platform's setting", (tester) async {
    addTearDown(() => MotionTraits.debugPlatformOverride = null);
    Future<List<double>> fades({
      required bool reduceMotion,
      required bool platformReduces,
    }) async {
      MotionTraits.debugPlatformOverride = MotionTraits(
        reduceMotion: platformReduces,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _Bar(
          capsules: const [
            ('a', ['x']),
            ('b', ['y', 'z']),
          ],
          reduceMotion: reduceMotion,
        ),
      );
      await tester.pump();
      _bar(tester).show(const [
        ('a', ['x']),
      ]);
      await tester.pump();
      final opacities = <double>[];
      for (var i = 0; i < 12; i++) {
        await tester.pump(glassPumpStep);
        opacities.addAll(_memberContents(tester));
      }
      return opacities;
    }

    final reduced = await fades(reduceMotion: true, platformReduces: false);
    expect(reduced, isNotEmpty);
    expect(
      await fades(reduceMotion: true, platformReduces: true),
      reduced,
    );
    final full = await fades(reduceMotion: false, platformReduces: false);
    expect(full, isNot(reduced));
    expect(await fades(reduceMotion: false, platformReduces: true), full);
  });

  testWidgets('the last members of a union in a MotionLayout leave as one '
      'body with their content live, shrinking with it, and the layout keeps '
      'them built until the body has gone', (tester) async {
    await tester.pumpWidget(
      const _Bar(
        slides: true,
        capsules: [
          ('a', ['x']),
          ('b', ['y', 'z']),
        ],
      ),
    );
    await tester.pump();
    final y = _content(tester, 'y');
    final snapshots = debugGlassIslandSnapshots;
    withGlassContainerAnimation(
      () => _bar(tester).show(const [
        ('a', ['x']),
      ]),
    );
    await tester.pump();
    await tester.pumpMotionFrames(6);
    final shrinking = _content(tester, 'y');
    expect(shrinking.width, inExclusiveRange(_item / 5, _item));
    expect(shrinking.center.dx, lessThan(y.center.dx));
    expect(_drawnContent(tester, 'y').$1, inExclusiveRange(0, 1));
    await tester.pumpMotionFrames(30);
    expect(find.byKey(const ValueKey('y')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('y')), findsNothing);
    expect(_unions(tester), hasLength(1));
    expect(debugGlassIslandSnapshots, snapshots);
  });

  testWidgets("a container's only union leaving whole from a MotionLayout "
      'lets its members go once their content has gone, also under Reduce '
      'Motion', (tester) async {
    for (final reduceMotion in [false, true]) {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _Bar(
          slides: true,
          reduceMotion: reduceMotion,
          capsules: const [
            ('b', ['y', 'z']),
          ],
        ),
      );
      await tester.pump();
      withGlassContainerAnimation(() => _bar(tester).show(const []));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('y')),
        findsNothing,
        reason: 'reduceMotion: $reduceMotion',
      );
      expect(_unions(tester), isEmpty, reason: 'reduceMotion: $reduceMotion');
    }
  });

  testWidgets('a union that leaves whole and one born whole in its place in '
      'the same change cross-morph as two islands do: the new body grows out '
      'of the leaving one, from its own center with no hold, and swells as '
      'the leaving body shrinks into it; the union beside them does not '
      'react, with a presence owner and without', (tester) async {
    for (final slides in [false, true]) {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _Bar(
          slides: slides,
          capsules: const [
            ('a', ['x']),
            ('b', ['y', 'z']),
          ],
        ),
      );
      await tester.pump();
      final before = _unions(tester).last.rect!;
      withGlassContainerAnimation(
        () => _bar(tester).show(const [
          ('a', ['x']),
          ('c', ['p', 'q']),
        ]),
      );
      await tester.pump();
      await tester.pump(glassPumpStep);
      final bodies = _unions(tester);
      expect(bodies, hasLength(3), reason: 'slides: $slides');
      final born = bodies.firstWhere(
        (body) => body.rect!.width < before.width / 2 && body.opacity < 0.5,
      );
      expect(
        born.rect!.center.dx,
        moreOrLessEquals(before.center.dx, epsilon: 1),
        reason: 'slides: $slides',
      );
      var swell = 1.0;
      var neighbour = 1.0;
      var shown = false;
      for (var i = 0; i < 30; i++) {
        await tester.pump(glassPumpStep);
        final frames = _unions(tester);
        if (frames.first.scaleX > neighbour) neighbour = frames.first.scaleX;
        final last = frames.where((body) => body.opacity > 0.9).lastOrNull;
        if (last != null && last.rect!.left > frames.first.rect!.right) {
          shown = true;
          if (last.scaleX > swell) swell = last.scaleX;
        }
        if (i == 5) {
          expect(
            frames.any((body) => body.opacity > 0.2 && body != frames.first),
            isTrue,
            reason: 'no hold, slides: $slides',
          );
        }
      }
      expect(shown, isTrue, reason: 'slides: $slides');
      expect(swell, greaterThan(1.01), reason: 'slides: $slides');
      expect(neighbour, 1, reason: 'slides: $slides');
      await tester.pumpAndSettle();
      expect(_unions(tester), hasLength(2), reason: 'slides: $slides');
    }
  });

  testWidgets('a member that joins in a change that matches nothing '
      'materializes its content in place, larger and blurred, with no hold; '
      'one that also cuts unmatched islands shows it at once', (tester) async {
    for (final cuts in [false, true]) {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const _Bar(
          capsules: [
            ('b', ['y']),
          ],
        ),
      );
      await tester.pump();
      final y = _content(tester, 'y');
      withGlassContainerAnimation(
        () => _bar(tester).show(const [
          ('b', ['y', 'z']),
        ]),
        change: GlassContainerChange(
          matches: false,
          cutsUnmatchedInserts: cuts,
        ),
      );
      await tester.pump();
      await tester.pump(glassPumpStep);
      final z = _content(tester, 'z');
      final (opacity, blur) = _drawnContent(tester, 'z');
      if (cuts) {
        expect(z.size, const Size(_item, _height));
        expect((opacity, blur), (1.0, 0.0));
        continue;
      }
      expect(z.width, greaterThan(_item));
      expect(z.center.dx, moreOrLessEquals(y.right + _item / 2, epsilon: 1));
      expect(opacity, inExclusiveRange(0, 0.5));
      expect(blur, greaterThan(5));
      await tester.pumpAndSettle();
      expect(_content(tester, 'z').size, const Size(_item, _height));
    }
  });

  testWidgets('a member back while its union leaves whole turns the body '
      'around from where it stands, and its content grows again', (
    tester,
  ) async {
    await tester.pumpWidget(
      const _Bar(
        slides: true,
        capsules: [
          ('a', ['x']),
          ('b', ['y']),
        ],
      ),
    );
    await tester.pump();
    final rest = _unions(tester).last.rect!;
    withGlassContainerAnimation(
      () => _bar(tester).show(const [
        ('a', ['x']),
      ]),
    );
    await tester.pump();
    await tester.pumpMotionFrames(6);
    final leaving = _unions(tester).last;
    expect(leaving.rect!.width, lessThan(rest.width - 2));
    final shrunk = _content(tester, 'y').width;
    withGlassContainerAnimation(
      () => _bar(tester).show(const [
        ('a', ['x']),
        ('b', ['y']),
      ]),
    );
    await tester.pump();
    final back = _unions(tester).last;
    expect(back.rect!.width, moreOrLessEquals(leaving.rect!.width, epsilon: 4));
    expect(_content(tester, 'y').width, moreOrLessEquals(shrunk, epsilon: 4));
    await tester.pumpAndSettle();
    expect(_unions(tester).last.rect, rest);
    expect(_unions(tester).last.opacity, 1);
    expect(_content(tester, 'y').width, _item);
  });

  testWidgets('a member back while its content shrinks into its union grows '
      'again from where it is, with no jump', (tester) async {
    await tester.pumpWidget(
      const _Bar(
        slides: true,
        capsules: [
          ('b', ['y', 'z']),
        ],
      ),
    );
    await tester.pump();
    final z = _content(tester, 'z');
    withGlassContainerAnimation(
      () => _bar(tester).show(const [
        ('b', ['y']),
      ]),
    );
    await tester.pump();
    await tester.pumpMotionFrames(8);
    final shrinking = _content(tester, 'z');
    expect(shrinking.width, lessThan(_item - 2));
    withGlassContainerAnimation(
      () => _bar(tester).show(const [
        ('b', ['y', 'z']),
      ]),
    );
    await tester.pump();
    final back = _content(tester, 'z');
    expect(back.width, moreOrLessEquals(shrinking.width, epsilon: 2));
    await tester.pumpAndSettle();
    expect(_content(tester, 'z'), z);
    expect(_drawnContent(tester, 'z'), (1.0, 0.0));
  });

  testWidgets('under Reduce Motion a member that joins shows its content at '
      "its full size, opaque and sharp, sliding in from the union's end with "
      'no hold', (tester) async {
    await tester.pumpWidget(
      const _Bar(
        reduceMotion: true,
        capsules: [
          ('b', ['y']),
        ],
      ),
    );
    await tester.pump();
    final y = _content(tester, 'y');
    _bar(tester).show(const [
      ('b', ['y', 'z']),
    ]);
    await tester.pump();
    final start = _content(tester, 'z');
    expect(start.size, const Size(_item, _height));
    expect(start.left, lessThan(y.right));
    expect(_drawnContent(tester, 'z'), (1.0, 0.0));
    await tester.pumpAndSettle();
    expect(_content(tester, 'z').left, moreOrLessEquals(y.right));
  });

  testWidgets("a tint that changes alone on a union's first member mixes the "
      "union's body to it frame by frame on the container's spring, with no "
      'new body; without animation, or with the glass turning clear, it '
      'snaps in the frame of the change', (tester) async {
    const capsules = [
      ('a', ['a', 'b']),
    ];
    await tester.pumpWidget(
      const _Bar(capsules: capsules, tints: {'a': _blue}),
    );
    await tester.pump();
    expect(_unions(tester).single.tint, _blue);
    final body = _unionSurface(tester);

    _bar(tester).restyle(const {'a': _red});
    await tester.pump();
    expect(_unions(tester).single.tint, _blue);
    final spring = GlassContainerVariant.standard.spring;
    for (var i = 1; i <= 12; i++) {
      await tester.pump(glassPumpStep);
      final p = springProgress(spring, pumpedSeconds(i)).clamp(0.0, 1.0);
      final expected = Color.lerp(_blue, _red, p)!;
      final tint = _unions(tester).single.tint!;
      expect(tint.r, moreOrLessEquals(expected.r, epsilon: 1e-6), reason: '$i');
      expect(tint.b, moreOrLessEquals(expected.b, epsilon: 1e-6), reason: '$i');
      expect(identical(_unionSurface(tester), body), isTrue, reason: '$i');
    }
    await tester.pumpAndSettle();
    expect(_unions(tester).single.tint, _red);

    withoutAnimation(() => _bar(tester).restyle(const {'a': _blue}));
    await tester.pump();
    expect(_unions(tester).single.tint, _blue);

    _bar(tester).restyle(const {'a': _red}, clear: true);
    await tester.pump();
    expect(_unions(tester).single.tint, _red);
    expect(_unionSurface(tester).glass.isClear, isTrue);
  });
}
