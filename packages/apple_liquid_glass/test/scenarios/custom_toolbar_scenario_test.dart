// An app's own toolbar that should look and move like GlassToolbar, written
// on the public island API only: items are islands, a capsule is a union of
// its items, a push swaps the item set. Friction ids (F1, F2, ...) are the
// ranked list in the bars-on-public-islands plan.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/surfaces/island.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../motion_laws/support/onset.dart' show pumpedSeconds;
import 'scenario_support.dart';

/// A capsule of the toolbar: its name is its union, its items its islands.
typedef Capsule = (String name, List<String> items);

/// GlassToolbar's metrics as an app copies them: 48 tall items, capsules 12
/// apart, glass fused at 12.
const double _itemWidth = 44;
const double _height = 48;
const double _capsuleGap = 12;

class const CustomToolbar({
  required final List<Capsule> capsules,

  /// Whether the items sit in a MotionLayout, so a change made inside
  /// withSpring slides them; in a plain Row they jump.
  final bool slides = false,

  /// The container's animation: GlassToolbar's is the toolbar's.
  final GlassContainerVariant variant = GlassContainerVariant.standard,
  super.key,
}) extends StatefulWidget {
  @override
  State<CustomToolbar> createState() => CustomToolbarState();
}

class CustomToolbarState() extends State<CustomToolbar> {
  late List<Capsule> capsules = widget.capsules;

  void show(List<Capsule> next) => setState(() => capsules = next);

  @override
  Widget build(BuildContext context) {
    // A gap is a child of its own: a MotionLayout keeps each child's size
    // and centers it on its sliding rect, so padding that moves between
    // children would shift their content by half of it.
    final items = [
      for (final (index, (name, ids)) in capsules.indexed) ...[
        if (index > 0) SizedBox(key: ValueKey('gap-$name'), width: _capsuleGap),
        for (final id in ids)
          GlassIsland(
            key: ValueKey(id),
            id: id,
            union: name,
            child: SizedBox(
              key: ValueKey('content-$id'),
              width: _itemWidth,
              height: _height,
            ),
          ),
      ],
    ];
    return scenarioApp(
      GlassContainer(
        spacing: _capsuleGap,
        variant: widget.variant,
        child: widget.slides
            ? MotionLayout(
                layoutBuilder: (context, children) =>
                    Row(mainAxisSize: MainAxisSize.min, children: children),
                children: items,
              )
            : Row(mainAxisSize: MainAxisSize.min, children: items),
      ),
    );
  }
}

CustomToolbarState _toolbar(WidgetTester tester) =>
    tester.state<CustomToolbarState>(find.byType(CustomToolbar));

/// The capsule bodies left to right.
List<Rect> _capsules(WidgetTester tester) => [
  for (final body in tester.probeGlassContainer().shownByContainer) body.rect,
]..sort((a, b) => a.left.compareTo(b.left));

/// The bodies the container builds that do not show now, as a union held
/// for its stagger: what [GlassContainerProbe.shownByContainer] leaves out.
List<GlassContainerBody> _hiddenBodies(WidgetTester tester) => [
  for (final union in tester.probeGlassContainer().unions)
    if (union.opacity <= 0 && union.frame.rect != Rect.zero) union,
];

/// The trailing capsule's body as it draws now, and how much it swells.
(Rect, double) _trailing(WidgetTester tester) {
  final bodies = tester.probeGlassContainer().shownByContainer
    ..sort((a, b) => a.rect.left.compareTo(b.rect.left));
  final last = bodies.last;
  return (last.rect, last.swell);
}

void main() {
  const start = <Capsule>[
    ('leading', ['back']),
    ('trailing', ['share', 'plus']),
  ];

  testWidgets('a capsule is a union of its items: one body over them, no '
      'glass of their own', (tester) async {
    await tester.pumpWidget(const CustomToolbar(capsules: start));
    await tester.pump();
    final capsules = _capsules(tester);
    expect(capsules, hasLength(2));
    expect(
      capsules.last,
      contentOf(tester, 'share').expandToInclude(
        contentOf(tester, 'plus'),
      ),
    );
    expect(islandOf(tester, 'share'), isNull);
  });

  testWidgets('an item added to a capsule: the capsule grows to take it in '
      'and swells on the default container animation; the new item has no '
      'glass of its own, and its content grows from a fifth of its size at '
      "the capsule's end, held for the stagger, sharpening as it comes", (
    tester,
  ) async {
    await tester.pumpWidget(const CustomToolbar(capsules: start));
    await tester.pump();
    final before = _capsules(tester).last;
    _toolbar(tester).show([
      ('leading', ['back']),
      ('trailing', ['share', 'plus', 'edit']),
    ]);
    await tester.pump();
    expect(_trailing(tester).$1.width, moreOrLessEquals(before.width));
    expect(islandOf(tester, 'edit'), isNull);
    final grows = contentOf(tester, 'edit');
    expect(grows.width, moreOrLessEquals(_itemWidth / 5));
    expect(grows.center.dx, lessThan(before.right));
    expect(paintsContent(tester, 'edit'), isFalse, reason: 'held');
    var swell = 1.0;
    var shown = 0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
      final (_, s) = _trailing(tester);
      if (s > swell) swell = s;
      if (shown == 0 && paintsContent(tester, 'edit')) shown = i + 1;
    }
    expect(swell, greaterThan(1.01));
    expect(
      pumpedSeconds(shown),
      greaterThan(0.1),
      reason: 'the stagger holds it',
    );
    await tester.pumpAndSettle();
    expect(_trailing(tester).$1.width, moreOrLessEquals(3 * _itemWidth));
    expect(contentOf(tester, 'edit').left, moreOrLessEquals(before.right));
    expect(contentOf(tester, 'edit').width, moreOrLessEquals(_itemWidth));
  });

  testWidgets('an item removed from a capsule: the capsule shrinks to its '
      'new bounds and swells; the item leaves the tree at once, its content '
      'shrinking into the capsule as an image, with no glass of its own', (
    tester,
  ) async {
    await tester.pumpWidget(const CustomToolbar(capsules: start));
    await tester.pump();
    final snapshots = debugGlassIslandSnapshots;
    _toolbar(tester).show([
      ('leading', ['back']),
      ('trailing', ['share']),
    ]);
    await tester.pump();
    expect(showsContent('plus'), isFalse);
    expect(debugGlassIslandSnapshots, snapshots + 1);
    expect(tester.probeGlassContainer().shownByContainer, hasLength(2));
    expect(_trailing(tester).$1.width, moreOrLessEquals(2 * _itemWidth));
    var swell = 1.0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
      final (_, s) = _trailing(tester);
      if (s > swell) swell = s;
    }
    expect(swell, greaterThan(1.01));
    await tester.pumpAndSettle();
    expect(_trailing(tester).$1.width, moreOrLessEquals(_itemWidth));
  });

  testWidgets('an item regrouped into the other capsule: both bodies move to '
      'their new bounds on the container animation, and the item content, '
      'which layout moved, slides there from where it stood', (tester) async {
    await tester.pumpWidget(
      const CustomToolbar(
        capsules: [
          ('leading', ['back', 'share']),
          ('trailing', ['plus']),
        ],
      ),
    );
    await tester.pump();
    final shareBefore = contentOf(tester, 'share');
    _toolbar(tester).show([
      ('leading', ['back']),
      ('trailing', ['share', 'plus']),
    ]);
    await tester.pump();
    expect(contentOf(tester, 'share').left, moreOrLessEquals(shareBefore.left));
    final first = _capsules(tester);
    expect(first.first.width, moreOrLessEquals(2 * _itemWidth));
    await tester.pumpMotionFrames(4);
    expect(
      contentOf(tester, 'share').left,
      inExclusiveRange(shareBefore.left, shareBefore.left + _capsuleGap),
    );
    await tester.pumpAndSettle();
    expect(
      contentOf(tester, 'share').left,
      moreOrLessEquals(shareBefore.left + _capsuleGap),
    );
    final settled = _capsules(tester);
    expect(settled.first.width, moreOrLessEquals(_itemWidth));
    expect(settled.last.width, moreOrLessEquals(2 * _itemWidth));
  });

  testWidgets('in a MotionLayout inside withGlassContainerAnimation that '
      'names the toolbar variant the regrouped content slides with the '
      'bodies, and both capsules swell', (tester) async {
    await tester.pumpWidget(
      const CustomToolbar(
        slides: true,
        variant: GlassContainerVariant.toolbar,
        capsules: [
          ('leading', ['back', 'share']),
          ('trailing', ['plus']),
        ],
      ),
    );
    await tester.pump();
    final shareBefore = contentOf(tester, 'share');
    withGlassContainerAnimation(
      () => _toolbar(tester).show([
        ('leading', ['back']),
        ('trailing', ['share', 'plus']),
      ]),
      change: const GlassContainerChange(
        variant: GlassContainerVariant.toolbar,
      ),
    );
    await tester.pump();
    expect(
      contentOf(tester, 'share').left,
      moreOrLessEquals(shareBefore.left, epsilon: 0.5),
    );
    final swells = <double>[1, 1];
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
      final bodies = tester.probeGlassContainer().shownByContainer
        ..sort((a, b) => a.rect.left.compareTo(b.rect.left));
      for (final (index, body) in bodies.indexed) {
        if (body.swell > swells[index]) swells[index] = body.swell;
      }
    }
    expect(swells, everyElement(greaterThan(1.01)));
    expect(
      contentOf(tester, 'share').left,
      moreOrLessEquals(shareBefore.left + _capsuleGap, epsilon: 0.5),
    );
  });

  testWidgets('inside withGlassContainerAnimation a capsule an item joins '
      'swells, as it does for an insert; the container spring spelled out in '
      'withSpring is an app spring, with no swell', (tester) async {
    for (final containers in [true, false]) {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const CustomToolbar(capsules: start));
      await tester.pump();
      void add() => _toolbar(tester).show([
        ('leading', ['back']),
        ('trailing', ['share', 'plus', 'edit']),
      ]);
      if (containers) {
        withGlassContainerAnimation(add);
      } else {
        withSpring(
          const Spring.response(
            0.5,
            dampingRatio: 0.7,
            reduced: Spring.response(0.5),
          ),
          add,
        );
      }
      await tester.pump();
      var swell = 1.0;
      for (var i = 0; i < 40; i++) {
        await tester.pump(glassPumpStep);
        final (_, s) = _trailing(tester);
        if (s > swell) swell = s;
      }
      expect(swell, containers ? greaterThan(1.01) : 1);
    }
  });

  testWidgets('in a MotionLayout an item removed inside withSpring leaves '
      'its capsule at once: the layout keeps it built while its live content '
      'shrinks into the capsule, with no glass of its own, and the capsule '
      'moves to its new bounds', (tester) async {
    await tester.pumpWidget(const CustomToolbar(slides: true, capsules: start));
    await tester.pump();
    final before = _capsules(tester).last;
    final plus = contentOf(tester, 'plus');
    final snapshots = debugGlassIslandSnapshots;
    withSpring(Spring.smooth, () {
      _toolbar(tester).show([
        ('leading', ['back']),
        ('trailing', ['share']),
      ]);
    });
    await tester.pump();
    await tester.pumpMotionFrames(5);
    expect(showsContent('plus'), isTrue);
    expect(paintsContent(tester, 'plus'), isTrue);
    final shrinking = contentOf(tester, 'plus');
    expect(shrinking.width, inExclusiveRange(_itemWidth / 5, _itemWidth));
    expect(shrinking.center.dx, lessThan(plus.center.dx));
    expect(paintsContent(tester, 'share'), isTrue);
    final moving = _capsules(tester).last;
    expect(moving.width, lessThan(before.width - 4));
    expect(moving.width, greaterThan(_itemWidth));
    expect(tester.probeGlassContainer().shownByContainer, hasLength(2));
    await tester.pumpAndSettle();
    expect(showsContent('plus'), isFalse);
    expect(_capsules(tester).last.width, moreOrLessEquals(_itemWidth));
    expect(debugGlassIslandSnapshots, snapshots);
  });

  testWidgets('a push swaps the trailing items: the back capsule stays, the '
      "trailing capsule's body morphs to the new set with no glass of the "
      "items' own, the old items' content shrinks into it as images and the "
      'new content grows from a fifth of its size', (tester) async {
    await tester.pumpWidget(const CustomToolbar(capsules: start));
    await tester.pump();
    final back = contentOf(tester, 'back');
    final before = _capsules(tester).last;
    final snapshots = debugGlassIslandSnapshots;
    _toolbar(tester).show([
      ('leading', ['back']),
      ('trailing', ['edit']),
    ]);
    await tester.pump();
    expect(contentOf(tester, 'back'), back);
    expect(showsContent('share'), isFalse);
    expect(debugGlassIslandSnapshots, snapshots + 2);
    expect(contentOf(tester, 'edit').width, lessThan(_itemWidth / 2));
    final bodies = tester.probeGlassContainer().shownByContainer;
    expect(bodies, hasLength(2), reason: 'no leaving glass of its own');
    expect(_trailing(tester).$1, before);
    await tester.pumpAndSettle();
    expect(_trailing(tester).$1.width, moreOrLessEquals(_itemWidth));
    expect(contentOf(tester, 'edit').width, moreOrLessEquals(_itemWidth));
  });

  testWidgets('a new capsule of two items comes in as one body: it grows out '
      'of the capsule beside it from a fifth of their smaller size, held for '
      'the stagger, while that capsule swells and is pushed toward it, and '
      "the items' own glass never shows", (tester) async {
    await tester.pumpWidget(
      const CustomToolbar(
        capsules: [
          ('leading', ['back']),
        ],
      ),
    );
    await tester.pump();
    final leading = _capsules(tester).single;
    _toolbar(tester).show(start);
    await tester.pump();
    for (final id in ['share', 'plus']) {
      expect(islandOf(tester, id)?.opacity ?? 0, lessThan(0.01));
    }
    await tester.pump(glassPumpStep);
    expect(
      tester.probeGlassContainer().shownByContainer,
      hasLength(1),
      reason: 'held unseen',
    );
    final born = _hiddenBodies(tester).single;
    expect(born.rect.width, lessThan(2 * _itemWidth / 3));
    expect(born.rect.center.dx, lessThan(leading.right + 12));
    var widest = 1.0;
    var pushed = 0.0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
      final frames = tester.probeGlassContainer().shownByContainer
        ..sort((a, b) => a.rect.left.compareTo(b.rect.left));
      final first = frames.first;
      if (first.scaleX > widest) widest = first.scaleX;
      final left = first.rect.center.dx - first.rect.width * first.scaleX / 2;
      if (left - leading.left > pushed) pushed = left - leading.left;
    }
    expect(widest, greaterThan(1.01));
    expect(pushed, greaterThan(1));
    await tester.pumpAndSettle();
    final (body, swell) = _trailing(tester);
    expect(
      body,
      contentOf(tester, 'share').expandToInclude(contentOf(tester, 'plus')),
    );
    expect(swell, 1);
  });

  testWidgets('pressing an interactive item of a capsule lifts the whole '
      "capsule by the press of a body its size, the items' content with it, "
      'and the item draws no glass of its own; a button beside it in a '
      'capsule of its own lifts alone, the capsule unmoved (GlassToolbar '
      'B22; as observed on iOS 27)', (tester) async {
    Widget item(String id, {String? union}) => GlassIsland(
      key: ValueKey(id),
      id: id,
      union: union,
      interactive: true,
      child: SizedBox(
        key: ValueKey('content-$id'),
        width: _itemWidth,
        height: _height,
      ),
    );
    await tester.pumpWidget(
      scenarioApp(
        GlassContainer(
          spacing: _capsuleGap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              item('back'),
              const SizedBox(width: _capsuleGap),
              for (final id in ['share', 'plus']) item(id, union: 'trailing'),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    final before = _capsules(tester).single;
    final content = contentOf(tester, 'plus');
    final back = tester.getRect(find.byKey(const ValueKey('back')));
    var finger = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('share'))),
    );
    await tester.pumpMotionFrames(60);
    expect(islandOf(tester, 'share'), isNull);
    final (pressed, swell) = _trailing(tester);
    final lifted = GlassPressMotion(size: before.size).liftedScale;
    expect(swell, moreOrLessEquals(lifted, epsilon: 0.005));
    expect(pressed.center, before.center);
    final riding = contentOf(tester, 'plus');
    expect(riding.width, moreOrLessEquals(content.width * swell, epsilon: 0.5));
    expect(
      riding.center.dx - before.center.dx,
      moreOrLessEquals(
        (content.center.dx - before.center.dx) * swell,
        epsilon: 0.5,
      ),
    );
    expect(islandOf(tester, 'back')!.swell, 1);
    expect(islandOf(tester, 'back')?.rect, back);
    await finger.up();
    await tester.pumpAndSettle();
    expect(_trailing(tester).$2, 1);
    expect(contentOf(tester, 'plus'), content);

    finger = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('back'))),
    );
    await tester.pumpMotionFrames(60);
    final alone = islandOf(tester, 'back')!;
    expect(
      alone.swell,
      moreOrLessEquals(
        GlassPressMotion(size: back.size).liftedScale,
        epsilon: 0.005,
      ),
    );
    expect(_trailing(tester), (before, 1.0));
    expect(contentOf(tester, 'plus'), content);
    expect(contentOf(tester, 'back').width, greaterThan(back.width));
    await finger.up();
    await tester.pumpAndSettle();
    expect(islandOf(tester, 'back')!.swell, 1);
  });

  testWidgets('native: on a push the old items leave drawn, shrinking into '
      'their survivor, while the new ones grow', (tester) async {
    await tester.pumpWidget(const CustomToolbar(slides: true, capsules: start));
    await tester.pump();
    withGlassContainerAnimation(
      () => _toolbar(tester).show([
        ('leading', ['back']),
        ('trailing', ['edit']),
      ]),
    );
    await tester.pump();
    await tester.pumpMotionFrames(2);
    for (final id in ['share', 'plus']) {
      expect(paintsContent(tester, id), isTrue, reason: id);
      expect(
        contentOf(tester, id).width,
        inExclusiveRange(_itemWidth / 5, _itemWidth),
        reason: id,
      );
    }
    expect(contentOf(tester, 'edit').width, lessThan(_itemWidth / 2));
    expect(tester.probeGlassContainer().shownByContainer, hasLength(2));
    await tester.pumpAndSettle();
    expect(showsContent('share'), isFalse);
    expect(contentOf(tester, 'edit').width, moreOrLessEquals(_itemWidth));
  });

  testWidgets('native: an item that joins a capsule grows out of it from 0.2', (
    tester,
  ) async {
    await tester.pumpWidget(const CustomToolbar(capsules: start));
    await tester.pump();
    _toolbar(tester).show([
      ('leading', ['back']),
      ('trailing', ['share', 'plus', 'edit']),
    ]);
    await tester.pump();
    expect(contentOf(tester, 'edit').width, lessThan(_itemWidth / 2));
  });
}
