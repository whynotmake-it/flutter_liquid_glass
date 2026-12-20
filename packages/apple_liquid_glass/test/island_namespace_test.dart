import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _from = Rect.fromLTWH(40, 500, 120, 60);
const _to = Rect.fromLTWH(300, 40, 44, 44);

final _namespace = MotionNamespace(debugLabel: 'test');

class const _Two({
  final Object? from,
  final Object? to,
  // Whether a MotionLayout keeps the page's island built while it leaves.
  final bool held = false,
}) extends StatefulWidget {
  @override
  State<_Two> createState() => _TwoState();
}

class _TwoState() extends State<_Two> {
  bool below = true;

  void move() => setState(() => below = !below);

  Widget _island(Object? union) => GlassIsland(
    id: #card,
    namespace: _namespace,
    union: union,
    child: const SizedBox.expand(),
  );

  Widget _page() {
    if (!widget.held) {
      return Stack(
        children: [
          if (below)
            Positioned.fromRect(rect: _from, child: _island(widget.from)),
        ],
      );
    }
    return Padding(
      padding: EdgeInsets.only(left: _from.left, top: _from.top),
      child: Align(
        alignment: Alignment.topLeft,
        child: MotionLayout(
          layoutBuilder: (context, children) =>
              Column(mainAxisSize: MainAxisSize.min, children: children),
          children: [
            if (below)
              SizedBox.fromSize(
                key: const ValueKey('card'),
                size: _from.size,
                child: _island(widget.from),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: GlassContainer(key: const Key('page'), child: _page()),
      ),
      Positioned.fill(
        child: GlassContainer(
          key: const Key('bar'),
          child: Stack(
            children: [
              if (!below)
                Positioned.fromRect(rect: _to, child: _island(widget.to)),
            ],
          ),
        ),
      ),
    ],
  );
}

const _beside = Rect.fromLTWH(180, 500, 60, 60);

// A page whose union holds the card and another island, and a bar that
// shows an island of the card's identity once [taken]: the page itself
// does not change.
class const _Taken() extends StatefulWidget {
  @override
  State<_Taken> createState() => _TakenState();
}

class _TakenState() extends State<_Taken> {
  bool taken = false;

  void take() => setState(() => taken = true);

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: GlassContainer(
          key: const Key('page'),
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: _from,
                child: GlassIsland(
                  id: #card,
                  namespace: _namespace,
                  union: #pair,
                  child: const SizedBox.expand(),
                ),
              ),
              Positioned.fromRect(
                rect: _beside,
                child: GlassIsland(
                  id: #beside,
                  namespace: _namespace,
                  union: #pair,
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      ),
      Positioned.fill(
        child: GlassContainer(
          key: const Key('bar'),
          child: Stack(
            children: [
              if (taken)
                Positioned.fromRect(
                  rect: _to,
                  child: GlassIsland(
                    id: #card,
                    namespace: _namespace,
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}

// The bodies the container [key] draws, in its coordinates: an island's
// own and a union's alike.
List<Rect> _bodies(WidgetTester tester, String key) {
  final drawing = GlassContainer.debugDrawn(
    tester.element(find.byKey(Key(key))),
  );
  return [
    for (final MapEntry(key: island, value: frame) in drawing.islands.entries)
      if (frame.opacity > 0)
        (frame.rect ?? Offset.zero & island.size!).shift(
          (island.findRenderObject()! as RenderBox).localToGlobal(
            Offset.zero,
          ),
        ),
    for (final frame in drawing.unions)
      if (frame.opacity > 0 && frame.rect != null) frame.rect!,
  ];
}

void main() {
  for (final (from, to, held, name) in [
    (null, null, false, 'alone'),
    (null, #capsule, false, 'into the one member of a union'),
    (#card, #capsule, false, 'from and into the one member of a union'),
    (null, null, true, 'alone, kept built as it leaves'),
    (#card, #capsule, true, 'from a union, kept built as it leaves'),
  ]) {
    testWidgets('an island of a namespace flies into another container, '
        '$name', (
      tester,
    ) async {
      await tester.pumpWidget(
        GlassTestScope(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: _Two(from: from, to: to, held: held),
          ),
        ),
      );
      await tester.pump(glassPumpStep);
      withGlassContainerAnimation(
        tester.state<_TwoState>(find.byType(_Two)).move,
      );
      await tester.pump();
      expect(_bodies(tester, 'page'), isEmpty, reason: 'no ghost stays');
      await tester.pump(glassPumpStep);
      final start = _bodies(tester, 'bar');
      expect(start, hasLength(1), reason: 'the bar draws the island at once');
      expect(
        (start.single.center - _from.center).distance,
        lessThan(30),
        reason: 'it starts where it was: $start',
      );
      expect(_bodies(tester, 'page'), isEmpty, reason: 'no ghost stays');
      for (var i = 0; i < 6; i++) {
        await tester.pump(glassPumpStep);
      }
      final mid = _bodies(tester, 'bar').single;
      expect(mid.center.dy, inExclusiveRange(_to.center.dy, _from.center.dy));
      for (var i = 0; i < 120; i++) {
        await tester.pump(glassPumpStep);
      }
      final rest = _bodies(tester, 'bar').single;
      expect(rest.center.dx, moreOrLessEquals(_to.center.dx, epsilon: 0.01));
      expect(rest.center.dy, moreOrLessEquals(_to.center.dy, epsilon: 0.01));
    });
  }

  for (final (name, take, jumps) in [
    ('as the identity flies', withGlassContainerAnimation, false),
    ('at once in a change that jumps', withoutAnimation, true),
  ]) {
    testWidgets("a union whose member's identity another container takes "
        'lets the member go, though its own container did not change, $name', (
      tester,
    ) async {
      await tester.pumpWidget(
        const GlassTestScope(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: _Taken(),
          ),
        ),
      );
      await tester.pump(glassPumpStep);
      expect(
        _bodies(tester, 'page').single,
        rectMoreOrLessEquals(_from.expandToInclude(_beside)),
      );
      take(tester.state<_TakenState>(find.byType(_Taken)).take);
      await tester.pump();
      if (jumps) {
        expect(_bodies(tester, 'page').single, rectMoreOrLessEquals(_beside));
      }
      for (var i = 0; i < 90; i++) {
        await tester.pump(glassPumpStep);
      }
      expect(_bodies(tester, 'bar').single, rectMoreOrLessEquals(_to));
      expect(_bodies(tester, 'page').single, rectMoreOrLessEquals(_beside));
    });
  }
}
