import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion/widgets/matched.dart'
    show RenderMatched;
import 'package:apple_liquid_glass/src/motion/widgets/matched_identity.dart'
    show debugMatchedIdentities;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/described.dart';
import 'fixtures/frames.dart';

Widget _box(Key key, double size, {VoidCallback? onTap}) => GestureDetector(
  key: key,
  behavior: HitTestBehavior.opaque,
  onTap: onTap,
  child: SizedBox.square(
    dimension: size,
    child: const ColoredBox(color: Color(0xFF2060FF)),
  ),
);

Widget _at(Offset at, Widget child) => Positioned(
  key: ValueKey(at),
  left: at.dx,
  top: at.dy,
  child: child,
);

Widget _stage(Widget child, {MotionTraits traits = const MotionTraits()}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: MotionTraitsOverride(
        reduceMotion: traits.reduceMotion,
        prefersCrossFade: traits.prefersCrossFade,
        child: child,
      ),
    );

RenderMatched _matched(WidgetTester tester, Key key) =>
    tester.renderObject<RenderMatched>(
      find.ancestor(of: find.byKey(key), matching: find.byType(Matched)).first,
    );

extension on RenderMatched {
  double get opacity => participant.membership!.opacity;
}

const _a = Key('a');
const _b = Key('b');
const _c = Key('c');

class const _Swap({
  required final Widget Function(int step) builder,
  final MotionTraits traits = const MotionTraits(),
}) extends StatefulWidget {
  @override
  State<_Swap> createState() => _SwapState();
}

class _SwapState() extends State<_Swap> {
  int step = 0;

  void go(int next) => setState(() => step = next);

  @override
  Widget build(BuildContext context) =>
      _stage(widget.builder(step), traits: widget.traits);
}

void main() {
  for (final newFirst in [false, true]) {
    testWidgets('a new owner in the same build flies from where the old one '
        'was presented to where it is laid out, and is hit at its own place '
        '(new owner ${newFirst ? 'before' : 'after'} the old one)', (
      tester,
    ) async {
      var taps = 0;
      Widget old() => _at(
        const Offset(10, 20),
        Matched(id: #card, child: _box(_a, 40)),
      );
      Widget next() => _at(
        const Offset(200, 300),
        Matched(
          id: #card,
          child: _box(_b, 80, onTap: () => taps++),
        ),
      );
      await tester.pumpWidget(
        _Swap(
          builder: (step) => Stack(
            children: [
              if (step == 1 && newFirst) next(),
              if (step == 0) old(),
              if (step == 1 && !newFirst) next(),
            ],
          ),
        ),
      );
      tester.state<_SwapState>(find.byType(_Swap)).go(1);
      await tester.pump();
      final first = _matched(tester, _b).debugPresented!.rect;
      expect(first, const Rect.fromLTWH(10, 20, 40, 40));
      await pumpFrames(tester, 6);
      final mid = _matched(tester, _b).debugPresented!.rect;
      expect(mid.left, inExclusiveRange(10, 200));
      expect(mid.width, inExclusiveRange(40, 80));
      await tester.tapAt(const Offset(240, 340));
      expect(taps, 1);
      await tester.pumpAndSettle();
      expect(_matched(tester, _b).debugPresented, isNull);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  }

  testWidgets('an owner scrolled since its last layout flies from where it '
      'was scrolled to', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _Swap(
        builder: (step) => step == 0
            ? ListView(
                controller: controller,
                children: [
                  for (var i = 0; i < 30; i++)
                    if (i == 6)
                      Matched(id: #row, child: _box(_a, 50))
                    else
                      const SizedBox(height: 50),
                ],
              )
            : Stack(
                children: [
                  _at(
                    const Offset(100, 500),
                    Matched(id: #row, child: _box(_b, 60)),
                  ),
                ],
              ),
      ),
    );
    controller.jumpTo(120);
    await tester.pump();
    final scrolled = tester.getRect(find.byKey(_a));
    expect(scrolled.top, 6 * 50 - 120);
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    expect(
      _matched(tester, _b).debugPresented!.rect,
      rectMoreOrLessEquals(scrolled),
    );
  });

  testWidgets('a participant moved with a global key keeps the identity '
      'without a flight', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            _at(
              Offset.zero,
              Column(
                children: [
                  if (step == 0)
                    Matched(key: key, id: #moved, child: _box(_a, 40)),
                ],
              ),
            ),
            _at(
              const Offset(300, 300),
              Column(
                children: [
                  if (step == 1)
                    Matched(key: key, id: #moved, child: _box(_a, 40)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    expect(_matched(tester, _a).debugPresented, isNull);
    expect(tester.getTopLeft(find.byKey(_a)), const Offset(300, 300));
  });

  testWidgets('an owner arriving beside the one it displaces takes the '
      'identity and hides it; when it leaves, the identity flies back from '
      'where it was', (tester) async {
    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            _at(const Offset(10, 10), Matched(id: #x, child: _box(_a, 40))),
            if (step == 1)
              _at(
                const Offset(200, 400),
                Matched(id: #x, child: _box(_b, 100)),
              ),
          ],
        ),
      ),
    );
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    expect(find.byKey(_a), paints..rect());
    swap.go(1);
    await tester.pump();
    expect(
      _matched(tester, _b).debugPresented!.rect,
      const Rect.fromLTWH(
        10,
        10,
        40,
        40,
      ),
    );
    expect(_matched(tester, _a), paintsNothing);
    await tester.pumpAndSettle();
    expect(_matched(tester, _b).debugPresented, isNull);
    swap.go(0);
    await tester.pump();
    expect(
      _matched(tester, _a).debugPresented!.rect,
      const Rect.fromLTWH(200, 400, 100, 100),
    );
    await tester.pumpAndSettle();
    expect(_matched(tester, _a).debugPresented, isNull);
    expect(find.byKey(_a), paints..rect());
  });

  testWidgets('a third owner mid-flight takes the flight from where it is '
      'drawn, with no jump', (tester) async {
    Widget at(Offset offset, Key key, double size) =>
        _at(offset, Matched(id: #hop, child: _box(key, size)));
    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            if (step == 0) at(Offset.zero, _a, 40),
            if (step == 1) at(const Offset(300, 0), _b, 40),
            if (step == 2) at(const Offset(0, 500), _c, 40),
          ],
        ),
      ),
    );
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    swap.go(1);
    await tester.pump();
    await pumpFrames(tester, 5);
    final before = _matched(tester, _b).debugPresented!.rect;
    swap.go(2);
    await tester.pump();
    final after = _matched(tester, _c).debugPresented!.rect;
    expect(after.left, moreOrLessEquals(before.left, epsilon: 1e-6));
    expect(after.top, moreOrLessEquals(before.top, epsilon: 1e-6));
    await tester.pump(frame);
    final next = _matched(tester, _c).debugPresented!.rect;
    expect(
      next.left,
      greaterThan(after.left),
      reason: 'the flight keeps its rightward velocity a frame',
    );
  });

  testWidgets('a participant that decides its flight animation flies on '
      "it, not on the change's: none cuts", (tester) async {
    RectAnimation? decided = const RectAnimation.all(Spring.response(2));
    final decides = _Decides(() => decided);
    Widget stage(int step) => Stack(
      children: [
        if (step.isEven)
          _at(Offset.zero, Matched(id: #own, child: _box(_a, 40)))
        else
          _at(
            const Offset(200, 200),
            Matched(id: #own, participant: decides, child: _box(_b, 40)),
          ),
      ],
    );
    await tester.pumpWidget(_Swap(builder: stage));
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    withSpring(const Spring.response(0.1), () => swap.go(1));
    await tester.pump();
    await pumpFrames(tester, 6);
    final slow = _matched(tester, _b).debugPresented!.rect;
    expect(slow.left, lessThan(100));
    swap.go(2);
    await tester.pumpAndSettle();
    decided = null;
    swap.go(3);
    await tester.pump();
    expect(_matched(tester, _b).debugPresented, isNull);
  });

  testWidgets('a participant that draws its flight hears where the identity '
      'is in its box and how fast it moves, while its child stays; it lands '
      'at its own place', (tester) async {
    final draws = _Draws();
    Widget stage(int step) => Stack(
      children: [
        if (step == 0)
          _at(Offset.zero, Matched(id: #drawn, child: _box(_a, 40)))
        else
          _at(
            const Offset(200, 200),
            Matched(id: #drawn, participant: draws, child: _box(_b, 40)),
          ),
      ],
    );
    await tester.pumpWidget(_Swap(builder: stage));
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    withSpring(Spring.smooth, () => swap.go(1));
    await tester.pump();
    await pumpFrames(tester, 4);
    expect(tester.getTopLeft(find.byKey(_b)), const Offset(200, 200));
    expect(_matched(tester, _b).debugPresented, isNull);
    final local = draws.heard.last!;
    final global = draws.membership!.presented!;
    expect(local.rect, rectMoreOrLessEquals(global.rect.shift(-_at200)));
    expect(local.rect.left, inExclusiveRange(-200, 0));
    expect(local.velocity.center.dx, greaterThan(0));
    expect(
      local.velocity.center.dx,
      moreOrLessEquals(global.velocity.center.dx, epsilon: 1e-6),
    );
    await tester.pump(const Duration(microseconds: 100));
    final moved = draws.heard.last!.rect.center - local.rect.center;
    expect(
      moved.dx / 1e-4,
      moreOrLessEquals(local.velocity.center.dx, epsilon: 1),
    );
    await tester.pumpAndSettle();
    expect(draws.heard.last, isNull);
  });

  testWidgets('an identity no participant held flies in from where the '
      'participant answers, at the velocity it answers; one that leaves '
      "owning it hears the flight's place and velocity, and that another "
      'took it', (tester) async {
    final draws = _Draws()
      ..appear = const SourceGeometry(
        rect: Rect.fromLTWH(0, 0, 20, 20),
        velocity: RectVelocity(center: Offset(-500, 0)),
      );
    Widget stage(int step) => Stack(
      children: [
        if (step == 1)
          _at(
            const Offset(200, 200),
            Matched(id: #fresh, participant: draws, child: _box(_a, 40)),
          ),
        if (step == 2)
          _at(const Offset(300, 0), Matched(id: #fresh, child: _box(_b, 40))),
      ],
    );
    await tester.pumpWidget(_Swap(builder: stage));
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    withSpring(Spring.smooth, () => swap.go(1));
    await tester.pump();
    expect(
      draws.heard.first!.velocity.center.dx,
      moreOrLessEquals(-500, epsilon: 1e-6),
    );
    await pumpFrames(tester, 5);
    final before = draws.membership!.presented!;
    withSpring(Spring.smooth, () => swap.go(2));
    await tester.pump();
    final (presented, animation) = draws.departures.single;
    expect(presented, before);
    expect(animation, isNotNull);
    expect(draws.takes, 1);
    final next = _matched(tester, _b).participant.membership!.presented!;
    expect(next.rect, rectMoreOrLessEquals(before.rect));
    expect(next.velocity, before.velocity);
  });

  testWidgets('one that leaves still built, as its layout item goes, hears '
      'that another took its identity; under Prefer Cross-Fade it does not', (
    tester,
  ) async {
    for (final prefersCrossFade in [false, true]) {
      final draws = _Draws();
      Widget stage(int step) => Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            child: MotionLayout(
              layoutBuilder: (context, children) =>
                  Column(mainAxisSize: MainAxisSize.min, children: children),
              children: [
                if (step == 0)
                  Matched(
                    key: const ValueKey('item'),
                    id: #going,
                    participant: draws,
                    child: _box(_a, 40),
                  ),
              ],
            ),
          ),
          if (step == 1) _at(_at200, Matched(id: #going, child: _box(_b, 40))),
        ],
      );
      await tester.pumpWidget(
        _Swap(
          builder: stage,
          traits: MotionTraits(reduceMotion: prefersCrossFade),
        ),
      );
      withSpring(
        Spring.smooth,
        () => tester.state<_SwapState>(find.byType(_Swap)).go(1),
      );
      await tester.pump();
      expect(find.byKey(_a), findsOneWidget, reason: 'it leaves still built');
      expect(draws.takes, prefersCrossFade ? 0 : 1);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a participant kept across builds keeps its flight; another '
      'one takes it from where it flies', (tester) async {
    final first = _Draws();
    final second = _Draws();
    var participant = first;
    Widget stage(int step) => Stack(
      children: [
        if (step == 0)
          _at(Offset.zero, Matched(id: #kept, child: _box(_a, 40)))
        else
          _at(
            const Offset(200, 200),
            Matched(id: #kept, participant: participant, child: _box(_b, 40)),
          ),
      ],
    );
    await tester.pumpWidget(_Swap(builder: stage));
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    withSpring(Spring.smooth, () => swap.go(1));
    await tester.pump();
    await pumpFrames(tester, 3);
    final flying = first.heard.last!;
    swap.go(2);
    await tester.pump(frame);
    expect(first.departures, isEmpty);
    expect(first.heard.last!.rect.left, greaterThan(flying.rect.left));
    final kept = first.heard.last!;
    participant = second;
    swap.go(3);
    await tester.pump();
    expect(first.departures, hasLength(1));
    expect(first.takes, 1);
    expect(second.heard.single!.rect, rectMoreOrLessEquals(kept.rect));
    expect(
      second.heard.single!.velocity.center.dx,
      moreOrLessEquals(kept.velocity.center.dx, epsilon: 1e-6),
    );
    await tester.pumpAndSettle();
    expect(second.heard.last, isNull);
  });

  testWidgets('a delayed withSpring flies the identity once its delay has '
      'passed', (tester) async {
    Widget stage(int step) => Stack(
      children: [
        if (step == 0)
          _at(Offset.zero, Matched(id: #late, child: _box(_a, 40)))
        else
          _at(const Offset(200, 200), Matched(id: #late, child: _box(_b, 40))),
      ],
    );
    await tester.pumpWidget(_Swap(builder: stage));
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    withSpring(Spring.smooth, () => swap.go(1), delay: 0.1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(
      _matched(tester, _b).debugPresented!.rect,
      const Rect.fromLTWH(0, 0, 40, 40),
    );
    await tester.pump(const Duration(milliseconds: 64));
    expect(
      _matched(tester, _b).debugPresented!.rect.left,
      inExclusiveRange(0, 200),
    );
  });

  testWidgets('a change inside withAnimation on a curve flies the identity '
      'on that curve, arriving as it ends', (tester) async {
    Widget stage(int step) => Stack(
      children: [
        if (step == 0)
          _at(Offset.zero, Matched(id: #eased, child: _box(_a, 40)))
        else
          _at(const Offset(200, 100), Matched(id: #eased, child: _box(_b, 40))),
      ],
    );
    await tester.pumpWidget(_Swap(builder: stage));
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    withAnimation(
      const TimingCurve.easeInOut(duration: 0.5),
      () => swap.go(1),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final eased = Curves.easeInOut.transform(0.2);
    expect(
      _matched(tester, _b).debugPresented!.rect.topLeft,
      offsetMoreOrLessEquals(Offset(200 * eased, 100 * eased), epsilon: 1e-6),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      _matched(tester, _b).debugPresented!.rect.topLeft,
      offsetMoreOrLessEquals(const Offset(100, 50), epsilon: 1e-6),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.getTopLeft(find.byKey(_b)), const Offset(200, 100));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a change inside withoutAnimation cuts; under Reduce Motion '
      'without Prefer Cross-Fade a flight takes the reduced form of its '
      'spring, flies on the spring itself where it has none, and cuts where '
      'that form is immediate', (tester) async {
    Widget stage(int step, {MatchPolicy policy = const MatchPolicy()}) => Stack(
      children: [
        if (step == 0)
          _at(
            Offset.zero,
            Matched(id: #cut, policy: policy, child: _box(_a, 40)),
          )
        else
          _at(
            const Offset(200, 200),
            Matched(id: #cut, policy: policy, child: _box(_b, 40)),
          ),
      ],
    );
    await tester.pumpWidget(_Swap(builder: stage));
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    withoutAnimation(() => swap.go(1));
    await tester.pump();
    expect(_matched(tester, _b).debugPresented, isNull);

    const reduced = MotionTraits(reduceMotion: true, prefersCrossFade: false);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_Swap(builder: stage, traits: reduced));
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    await pumpFrames(tester, 4);
    expect(
      _matched(tester, _b).debugPresented!.rect.left,
      inExclusiveRange(0, 200),
      reason: 'Spring.smooth has no reduced form: the flight moves on it',
    );

    const cut = MatchPolicy(animation: .all(Spring(reduced: Spring.immediate)));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _Swap(
        builder: (step) => stage(step, policy: cut),
        traits: reduced,
      ),
    );
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    expect(_matched(tester, _b).debugPresented, isNull);
    expect(_matched(tester, _b).opacity, 1);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _Swap(builder: (step) => stage(step, policy: cut)),
    );
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    await pumpFrames(tester, 4);
    expect(
      _matched(tester, _b).debugPresented!.rect.left,
      inExclusiveRange(0, 200),
      reason: 'without Reduce Motion the same policy flies',
    );
  });

  test('a MatchedParticipant outside a Matched says so when asked about its '
      'identity', () {
    final participant = MatchedParticipant();
    expect(() => participant.id, throwsFlutterError);
    expect(participant.restGeometry, throwsFlutterError);
    expect(participant.membership, isNull);
  });

  test('a participant of an identity nobody holds yet is not hidden: no '
      'owner displaced it', () {
    final owner = PipelineOwner();
    addTearDown(owner.dispose);
    final membership = MatchMembership.join(owner, _Bare());
    addTearDown(membership.leave);
    expect(membership.hidden, isFalse);
  });

  test("a participant that names no traits follows the platform's", () {
    MotionTraits.debugPlatformOverride = const MotionTraits(
      reduceMotion: true,
    );
    addTearDown(() => MotionTraits.debugPlatformOverride = null);
    expect(_Bare().traits, const MotionTraits(reduceMotion: true));
  });

  testWidgets("under Prefer Cross-Fade the new owner fades in at its own "
      "place instead of flying, on the change's spring", (tester) async {
    Widget stage(int step) => Stack(
      children: [
        if (step == 0)
          _at(Offset.zero, Matched(id: #fade, child: _box(_a, 40)))
        else
          _at(const Offset(200, 200), Matched(id: #fade, child: _box(_b, 40))),
      ],
    );
    await tester.pumpWidget(
      _Swap(
        builder: stage,
        traits: const MotionTraits(reduceMotion: true),
      ),
    );
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    final fading = _matched(tester, _b);
    expect(fading.debugPresented, isNull);
    expect(fading.opacity, 0);
    await pumpFrames(tester, 6);
    expect(fading.opacity, inExclusiveRange(0, 1));
    expect(fading.debugPresented, isNull);
    expect(debugDrawnClocks(fading), [same(MotionClock.instance)]);
    await tester.pumpAndSettle();
    expect(fading.opacity, 1);
    expect(debugDrawnClocks(fading), isEmpty);
    expect(tester.binding.hasScheduledFrame, isFalse);

    withoutAnimation(() => tester.state<_SwapState>(find.byType(_Swap)).go(0));
    await tester.pump();
    expect(
      _matched(tester, _a).opacity,
      1,
      reason: 'withoutAnimation cuts',
    );
  });

  testWidgets('under Prefer Cross-Fade an owner that still shows fades out '
      'as the new one fades in, and takes no touch meanwhile', (tester) async {
    var taps = 0;
    Widget stage(int step) => Stack(
      children: [
        _at(
          Offset.zero,
          Matched(
            id: #both,
            child: _box(_a, 40, onTap: () => taps++),
          ),
        ),
        if (step == 1)
          _at(const Offset(200, 200), Matched(id: #both, child: _box(_b, 40))),
      ],
    );
    await tester.pumpWidget(
      _Swap(
        builder: stage,
        traits: const MotionTraits(reduceMotion: true),
      ),
    );
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    await pumpFrames(tester, 6);
    final old = _matched(tester, _a);
    final next = _matched(tester, _b);
    expect(next.opacity, inExclusiveRange(0, 1));
    expect(old.opacity, moreOrLessEquals(1 - next.opacity));
    await tester.tapAt(const Offset(20, 20));
    expect(taps, 0);
    await tester.pumpAndSettle();
    expect(old.opacity, 0);
    expect(next.opacity, 1);
  });

  testWidgets('under Prefer Cross-Fade a participant that decides its flight '
      'animation fades in on its center, and shows at once where it '
      'decides none', (tester) async {
    RectAnimation? decided = const RectAnimation.all(
      TimingCurve.linear(duration: 1),
    );
    final decides = _Decides(() => decided);
    Widget stage(int step) => Stack(
      children: [
        if (step.isEven)
          _at(Offset.zero, Matched(id: #decided, child: _box(_a, 40)))
        else
          _at(
            const Offset(200, 200),
            Matched(id: #decided, participant: decides, child: _box(_b, 40)),
          ),
      ],
    );
    await tester.pumpWidget(
      _Swap(
        builder: stage,
        traits: const MotionTraits(reduceMotion: true),
      ),
    );
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    swap.go(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      _matched(tester, _b).opacity,
      moreOrLessEquals(0.5, epsilon: 0.05),
      reason: 'half way along the linear second it decided',
    );
    await tester.pumpAndSettle();
    swap.go(2);
    await tester.pumpAndSettle();

    decided = null;
    swap.go(3);
    await tester.pump();
    expect(_matched(tester, _b).opacity, 1);
    expect(_matched(tester, _b).debugPresented, isNull);
  });

  testWidgets('under Prefer Cross-Fade the fade takes the reduced form of '
      'its animation once, as a flight does', (tester) async {
    const twice = MatchPolicy(
      animation: .all(
        Spring.response(
          0.4,
          reduced: Spring.response(0.3, reduced: Spring.immediate),
        ),
      ),
    );
    Widget stage(int step) => Stack(
      children: [
        if (step == 0)
          _at(
            Offset.zero,
            Matched(id: #once, policy: twice, child: _box(_a, 40)),
          )
        else
          _at(
            const Offset(200, 200),
            Matched(id: #once, policy: twice, child: _box(_b, 40)),
          ),
      ],
    );
    await tester.pumpWidget(
      _Swap(
        builder: stage,
        traits: const MotionTraits(reduceMotion: true),
      ),
    );
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    await tester.pump(frame);
    expect(
      _matched(tester, _b).opacity,
      inExclusiveRange(0, 1),
      reason: "it fades on the spring's reduced form, not that form's own",
    );
  });

  testWidgets('a follower paints at its owner, flight included', (
    tester,
  ) async {
    await tester.pumpWidget(
      _stage(
        Stack(
          children: [
            _at(
              const Offset(20, 30),
              Matched(id: #lead, child: _box(_a, 60)),
            ),
            _at(
              const Offset(300, 600),
              Matched(
                id: #lead,
                role: MatchRole.follower,
                child: _box(_b, 10),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(
      _matched(tester, _b).debugPresented!.rect,
      const Rect.fromLTWH(20, 30, 60, 60),
    );
    expect(_matched(tester, _a), paints..rect());
  });

  testWidgets('a flight moves at paint: no build and no layout', (
    tester,
  ) async {
    var builds = 0;
    var layouts = 0;
    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            if (step == 0)
              _at(Offset.zero, Matched(id: #paint, child: _box(_a, 40)))
            else
              _at(
                const Offset(100, 100),
                Matched(
                  id: #paint,
                  child: Builder(
                    builder: (context) {
                      builds++;
                      return _CountLayouts(
                        onLayout: () => layouts++,
                        child: _box(_b, 40),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    final (b, l) = (builds, layouts);
    await pumpFrames(tester, 8);
    expect(_matched(tester, _b).debugPresented, isNotNull);
    expect((builds, layouts), (b, l));
  });

  testWidgets('a flying participant is a repaint boundary: its flight '
      'updates its own layer and repaints nothing above it', (tester) async {
    var paints = 0;
    Widget stage(int step) => Stack(
      children: [
        CustomPaint(painter: _CountingPainter(() => paints++)),
        if (step == 0)
          _at(Offset.zero, Matched(id: #layer, child: _box(_a, 40)))
        else
          _at(const Offset(200, 100), Matched(id: #layer, child: _box(_b, 40))),
      ],
    );
    await tester.pumpWidget(_Swap(builder: stage));
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    expect(_matched(tester, _a).isRepaintBoundary, isFalse);
    withSpring(Spring.smooth, () => swap.go(1));
    await tester.pump();
    await tester.pump(frame);
    final matched = _matched(tester, _b);
    expect(matched.isRepaintBoundary, isTrue);
    expect(matched.debugLayer, isA<MotionTransitionLayer>());
    paints = 0;
    await pumpFrames(tester, 5);
    expect(paints, 0);
    await tester.pumpAndSettle();
    expect(matched.isRepaintBoundary, isFalse);
    expect(tester.getTopLeft(find.byKey(_b)), const Offset(200, 100));
  });

  testWidgets('an owner the identity cross-fades into, moved by a transform '
      'above it while it draws on its own layer, leaves from where it shows', (
    tester,
  ) async {
    Widget stage(int step) => Stack(
      children: [
        if (step == 0)
          _at(Offset.zero, Matched(id: #moved, child: _box(_a, 40))),
        if (step == 1 || step == 2)
          _at(
            const Offset(100, 0),
            Transform.translate(
              offset: Offset(step == 2 ? 50 : 0, 0),
              child: MotionTraitsOverride(
                reduceMotion: true,
                prefersCrossFade: true,
                child: Matched(id: #moved, child: _box(_b, 40)),
              ),
            ),
          ),
        if (step == 3)
          _at(const Offset(300, 0), Matched(id: #moved, child: _box(_c, 40))),
      ],
    );
    await tester.pumpWidget(_Swap(builder: stage));
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    withSpring(Spring.smooth, () => swap.go(1));
    await tester.pump();
    await tester.pump(frame);
    expect(_matched(tester, _b).isRepaintBoundary, isTrue);
    swap.go(2);
    await tester.pump(frame);
    expect(tester.getTopLeft(find.byKey(_b)), const Offset(150, 0));
    withSpring(Spring.smooth, () => swap.go(3));
    await tester.pump();
    expect(
      _matched(tester, _c).debugPresented?.rect.topLeft,
      offsetMoreOrLessEquals(const Offset(150, 0), epsilon: 0.5),
    );
  });

  testWidgets('an owner flies on the clock of the scope it was last built '
      'under', (tester) async {
    final stopped = ManualMotionClock();
    Widget stage(int step) => MotionClockScope(
      clock: step < 2 ? stopped : MotionClock.instance,
      child: Stack(
        children: [
          _at(Offset.zero, Matched(id: #clocked, child: _box(_a, 40))),
          if (step == 1)
            _at(
              const Offset(200, 0),
              Matched(id: #clocked, child: _box(_b, 40)),
            ),
        ],
      ),
    );
    await tester.pumpWidget(_Swap(builder: stage));
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    withoutAnimation(() => swap.go(1));
    await tester.pump();
    withSpring(Spring.smooth, () => swap.go(2));
    await tester.pump();
    final from = _matched(tester, _a).debugPresented!.rect.left;
    expect(from, moreOrLessEquals(200, epsilon: 0.5));
    await pumpFrames(tester, 5);
    expect(_matched(tester, _a).debugPresented!.rect.left, lessThan(from - 1));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(_a)), Offset.zero);
  });

  testWidgets('a flight on a driven clock moves as that clock is advanced, '
      'lands when it rests, and is drawn on that clock meanwhile', (
    tester,
  ) async {
    final driven = ManualMotionClock();
    Widget stage(int step) => MotionClockScope(
      clock: driven,
      child: Stack(
        children: [
          if (step == 0)
            _at(Offset.zero, Matched(id: #driven, child: _box(_a, 40))),
          if (step == 1)
            _at(
              const Offset(200, 0),
              Matched(id: #driven, child: _box(_b, 40)),
            ),
        ],
      ),
    );
    await tester.pumpWidget(_Swap(builder: stage));
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    withSpring(Spring.smooth, () => swap.go(1));
    await tester.pump();
    final flying = _matched(tester, _b);
    expect(flying.debugPresented!.rect.left, moreOrLessEquals(0, epsilon: 0.5));
    expect(debugDrawnClocks(flying), [same(driven)]);
    driven.advanceTo(0.1);
    await tester.pump();
    final mid = flying.debugPresented!.rect.left;
    expect(mid, greaterThan(1));
    expect(mid, lessThan(199));
    driven.advanceTo(5);
    await tester.pump();
    expect(flying.debugPresented, isNull);
    expect(tester.getTopLeft(find.byKey(_b)), const Offset(200, 0));
    expect(debugDrawnClocks(flying), isEmpty);
  });

  testWidgets('an owner that moves during the flight is flown to where it '
      'is now', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            if (step == 0)
              _at(Offset.zero, Matched(id: #target, child: _box(_a, 40))),
            Positioned.fill(
              top: 200,
              child: ListView(
                controller: controller,
                children: [
                  for (var i = 0; i < 30; i++)
                    if (i == 3 && step == 1)
                      Matched(id: #target, child: _box(_b, 40))
                    else
                      const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    await pumpFrames(tester, 3);
    controller.jumpTo(60);
    await pumpFrames(tester, 26);
    expect(
      _matched(tester, _b).debugPresented?.rect.top ?? 260,
      moreOrLessEquals(200 + 3 * 40 - 60, epsilon: 15),
      reason: 'the flight heads for the scrolled place, not the old one',
    );
    await tester.pumpAndSettle();
    expect(_matched(tester, _b).debugPresented, isNull);
    expect(tester.getTopLeft(find.byKey(_b)).dy, 200 + 3 * 40 - 60);
  });

  testWidgets('an owner moved by a change inside withoutAnimation lands its '
      'running flight at once; moved by a change with none, the flight '
      'heads for its new place', (tester) async {
    Widget stage(int step) => Stack(
      children: [
        if (step == 0)
          _at(Offset.zero, Matched(id: #moved, child: _box(_a, 40)))
        else
          Positioned(
            key: const ValueKey('owner'),
            left: 200,
            top: 200.0 + 50 * (step - 1),
            child: Matched(id: #moved, child: _box(_b, 40)),
          ),
      ],
    );
    await tester.pumpWidget(_Swap(builder: stage));
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    swap.go(1);
    await tester.pump();
    await pumpFrames(tester, 4);
    final owner = _matched(tester, _b);
    expect(owner.debugPresented, isNotNull);

    swap.go(2);
    await tester.pump();
    await pumpFrames(tester, 2);
    expect(_matched(tester, _b), same(owner));
    expect(owner.debugPresented, isNotNull, reason: 'it keeps flying');

    withoutAnimation(() => swap.go(3));
    await tester.pump();
    expect(_matched(tester, _b), same(owner));
    expect(owner.debugPresented, isNull, reason: 'withoutAnimation cuts');
    expect(tester.getTopLeft(find.byKey(_b)), const Offset(200, 300));
  });

  testWidgets('participants at rest resolve in no frame, a hundred of them '
      'while something else animates', (tester) async {
    final spin = MotionValue<double>(0);
    await tester.pumpWidget(
      _stage(
        Column(
          children: [
            MotionTransition(opacity: spin, child: const SizedBox(height: 1)),
            for (var i = 0; i < 100; i++)
              Matched(id: 'row $i', child: const SizedBox(height: 2)),
          ],
        ),
      ),
    );
    final before = RenderMatched.debugResolves;
    spin.retarget(MotionClock.instance.now, 1);
    await pumpFrames(tester, 10);
    expect(RenderMatched.debugResolves, before);
  });

  testWidgets('a participant off stage, as in a hidden child of an '
      'IndexedStack, never takes the identity from one on stage, and a '
      'change of stage hands it over in place', (tester) async {
    Widget stack(int index) => _stage(
      IndexedStack(
        index: index,
        children: [
          Matched(key: const ValueKey(0), id: #shared, child: _box(_a, 40)),
          Matched(key: const ValueKey(1), id: #shared, child: _box(_b, 60)),
        ],
      ),
    );
    await tester.pumpWidget(stack(0));
    await tester.pump();
    expect(_matched(tester, _a), paints..rect());
    expect(_matched(tester, _a).debugPresented, isNull);
    await tester.pumpWidget(stack(1));
    await tester.pump();
    expect(_matched(tester, _b).debugPresented, isNull);
    expect(_matched(tester, _b), paints..rect());
  });

  testWidgets('each corner flies from its own radius to its own', (
    tester,
  ) async {
    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            if (step == 0)
              _at(
                Offset.zero,
                Matched(
                  id: #corners,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(10),
                  ),
                  child: _box(_a, 40),
                ),
              )
            else
              _at(
                const Offset(300, 300),
                Matched(
                  id: #corners,
                  borderRadius: const BorderRadius.only(
                    bottomRight: Radius.elliptical(20, 30),
                  ),
                  child: _box(_b, 40),
                ),
              ),
          ],
        ),
      ),
    );
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    await pumpFrames(tester, 4);
    final corners = _matched(tester, _b).debugPresented!.borderRadius;
    expect(corners.topLeft.x, inExclusiveRange(0, 10));
    expect(corners.bottomRight.x, inExclusiveRange(0, 20));
    expect(corners.bottomRight.y, greaterThan(corners.bottomRight.x));
    expect(corners.topRight, Radius.zero);
  });

  testWidgets('a displaced participant takes no touch and is not read', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            _at(
              const Offset(10, 10),
              Matched(
                id: #shy,
                child: Semantics(
                  label: 'Hidden one',
                  child: _box(_a, 40, onTap: () => taps++),
                ),
              ),
            ),
            if (step == 1)
              _at(
                const Offset(300, 300),
                Matched(id: #shy, child: _box(_b, 40)),
              ),
          ],
        ),
      ),
    );
    await tester.tapAt(const Offset(30, 30));
    expect(taps, 1);
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(30, 30));
    expect(taps, 1);
    expect(
      [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.label,
      ],
      isNot(contains('Hidden one')),
    );
    semantics.dispose();
  });

  testWidgets('an owner moved with a global key mid-flight keeps flying, and '
      'a displaced one moved with a global key stays displaced', (
    tester,
  ) async {
    final moved = GlobalKey();
    final hidden = GlobalKey();
    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            _at(
              Offset.zero,
              Column(
                children: [
                  if (step < 3)
                    Matched(key: hidden, id: #stay, child: _box(_c, 20)),
                ],
              ),
            ),
            _at(
              const Offset(0, 100),
              Column(
                children: [
                  if (step >= 3)
                    Matched(key: hidden, id: #stay, child: _box(_c, 20)),
                ],
              ),
            ),
            if (step >= 1)
              _at(
                const Offset(200, 400),
                Column(
                  children: [
                    if (step != 2)
                      Matched(key: moved, id: #stay, child: _box(_a, 40)),
                  ],
                ),
              ),
            _at(
              const Offset(200, 500),
              Column(
                children: [
                  if (step == 2)
                    Matched(key: moved, id: #stay, child: _box(_a, 40)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    swap.go(1);
    await tester.pump();
    await pumpFrames(tester, 3);
    expect(_matched(tester, _a).debugPresented, isNotNull);
    swap.go(2);
    await tester.pump();
    expect(
      _matched(tester, _a).debugPresented,
      isNotNull,
      reason: 'the flight goes on to where the owner moved',
    );
    await tester.pumpAndSettle();
    swap.go(3);
    await tester.pump();
    expect(_matched(tester, _c), paintsNothing);
    expect(_matched(tester, _a).debugPresented, isNull);
  });

  testWidgets("a flying participant's child is where the flight draws it: "
      'its paint transform carries the flight', (tester) async {
    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            if (step == 0)
              _at(Offset.zero, Matched(id: #glass, child: _box(_a, 40)))
            else
              _at(
                const Offset(300, 300),
                Matched(id: #glass, child: _box(_b, 40)),
              ),
          ],
        ),
      ),
    );
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    await pumpFrames(tester, 4);
    final drawn = _matched(tester, _b).debugPresented!.rect;
    expect(tester.getRect(find.byKey(_b)), rectMoreOrLessEquals(drawn));
  });

  testWidgets('a participant inside one that flies in the same change starts '
      'where it was seen and lands at its own place', (tester) async {
    Widget card(String side, Offset inner) => Matched(
      key: ValueKey('card $side'),
      id: #card,
      child: SizedBox.square(
        dimension: 100,
        child: Stack(
          children: [
            _at(
              inner,
              Matched(
                key: ValueKey('badge $side'),
                id: #badge,
                child: _box(side == 'old' ? _a : _b, 20),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            if (step == 0)
              _at(Offset.zero, card('old', const Offset(10, 10)))
            else
              _at(const Offset(300, 300), card('new', const Offset(60, 60))),
          ],
        ),
      ),
    );
    final seen = tester.getRect(find.byKey(_a));
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    expect(tester.getRect(find.byKey(_b)), rectMoreOrLessEquals(seen));
    await pumpFrames(tester, 6);
    final mid = tester.getRect(find.byKey(_b));
    expect(mid.left, inExclusiveRange(seen.left, 360));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(_b)),
      const Rect.fromLTWH(360, 360, 20, 20),
    );
  });

  testWidgets("accessibility reads a flying child where it is drawn and the "
      'landed one at its own place', (tester) async {
    final semantics = tester.ensureSemantics();
    Rect read(String label) {
      final node = tester.semantics
          .simulatedAccessibilityTraversal()
          .firstWhere(
            (node) => node.label == label,
          );
      var rect = node.rect;
      for (SemanticsNode? n = node; n != null; n = n.parent) {
        final transform = n.transform;
        if (transform != null) {
          rect = MatrixUtils.transformRect(transform, rect);
        }
      }
      final ratio = tester.view.devicePixelRatio;
      return Rect.fromLTRB(
        rect.left / ratio,
        rect.top / ratio,
        rect.right / ratio,
        rect.bottom / ratio,
      );
    }

    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            if (step == 0)
              _at(
                Offset.zero,
                Matched(
                  id: #read,
                  child: Semantics(
                    container: true,
                    label: 'Card',
                    child: _box(_a, 40),
                  ),
                ),
              )
            else
              _at(
                const Offset(300, 300),
                Matched(
                  id: #read,
                  child: Semantics(
                    container: true,
                    label: 'Card',
                    child: _box(_b, 40),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    await pumpFrames(tester, 6);
    expect(read('Card'), rectMoreOrLessEquals(tester.getRect(find.byKey(_b))));
    await tester.pumpAndSettle();
    expect(read('Card'), const Rect.fromLTWH(300, 300, 40, 40));
    semantics.dispose();
  });

  testWidgets('an owner that takes another id leaves its old identity, '
      'which flies to the participant it uncovers', (tester) async {
    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            _at(const Offset(10, 10), Matched(id: #old, child: _box(_a, 40))),
            if (step >= 1)
              _at(
                const Offset(300, 300),
                Matched(
                  key: const ValueKey('b'),
                  id: step == 1 ? #old : #fresh,
                  child: _box(_b, 40),
                ),
              ),
          ],
        ),
      ),
    );
    final swap = tester.state<_SwapState>(find.byType(_Swap));
    swap.go(1);
    await tester.pumpAndSettle();
    expect(_matched(tester, _a), paintsNothing);
    swap.go(2);
    await tester.pump();
    expect(
      _matched(tester, _a).debugPresented!.rect,
      const Rect.fromLTWH(300, 300, 40, 40),
    );
  });

  testWidgets('a pop shows the participant it uncovers at once, flying from '
      'the leaving page', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _stage(
        Navigator(
          key: navigator,
          onGenerateRoute: (_) => PageRouteBuilder<void>(
            pageBuilder: (context, _, _) => Stack(
              children: [
                _at(
                  const Offset(10, 10),
                  Matched(id: #page, child: _box(_a, 40)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    navigator.currentState!.push(
      PageRouteBuilder<void>(
        pageBuilder: (context, _, _) => Stack(
          children: [
            _at(
              const Offset(200, 400),
              Matched(id: #page, child: _box(_b, 80)),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(frame);
    expect(_matched(tester, _a), isNot(paintsNothing));
    expect(_matched(tester, _a).debugPresented, isNotNull);
    await tester.pumpAndSettle();
    expect(_matched(tester, _a).debugPresented, isNull);
  });

  testWidgets('an identity nothing holds is forgotten at the end of its '
      'frame', (tester) async {
    await tester.pumpWidget(
      _Swap(
        builder: (step) => Stack(
          children: [
            if (step == 0)
              for (var i = 0; i < 20; i++)
                _at(
                  Offset(0, i * 10),
                  Matched(id: i, child: _box(Key('$i'), 5)),
                ),
          ],
        ),
      ),
    );
    final owner = tester.renderObject(find.byType(Matched).first).owner!;
    expect(debugMatchedIdentities(owner), 20);
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    await tester.pump();
    expect(debugMatchedIdentities(owner), 0);
  });

  testWidgets('two sources of one identity are an error', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);
    await tester.pumpWidget(
      _stage(
        Stack(
          children: [
            Matched(id: #twice, role: MatchRole.source, child: _box(_a, 10)),
            Matched(id: #twice, role: MatchRole.source, child: _box(_b, 10)),
          ],
        ),
      ),
    );
    FlutterError.onError = previous;
    expect(errors, isNotEmpty);
    expect(errors.first.exception, isA<AssertionError>());
  });

  testWidgets('a Matched, its namespace and its box describe the identity '
      'and what it does now', (tester) async {
    final cards = MotionNamespace(debugLabel: 'cards');
    expect(described(const Matched(id: #card)), ['id: Symbol("card")']);
    expect(
      described(
        Matched(
          id: #card,
          namespace: cards,
          role: MatchRole.follower,
          borderRadius: BorderRadius.circular(8),
          hitPolicy: MotionHitPolicy.drawn,
          semanticsPolicy: MotionSemanticsPolicy.atRest,
        ),
      ),
      [
        'id: Symbol("card")',
        'namespace: MotionNamespace(cards)',
        'role: follower',
        'borderRadius: BorderRadius.circular(8.0)',
        'hitPolicy: drawn',
        'semanticsPolicy: atRest',
      ],
    );
    expect(
      described(
        MotionNamespaceScope(namespace: cards, child: const SizedBox()),
      ),
      ['namespace: MotionNamespace(cards)'],
    );

    Widget stage(int step) => Stack(
      children: [
        if (step == 0)
          _at(Offset.zero, Matched(id: #card, child: _box(_a, 40)))
        else
          _at(const Offset(200, 200), Matched(id: #card, child: _box(_b, 40))),
      ],
    );
    await tester.pumpWidget(_Swap(builder: stage));
    expect(
      described(_matched(tester, _a)),
      containsAll(['id: Symbol("card")', 'role: automatic']),
    );
    expect(described(_matched(tester, _a)), isNot(contains('flies')));
    tester.state<_SwapState>(find.byType(_Swap)).go(1);
    await tester.pump();
    await tester.pump(frame);
    expect(described(_matched(tester, _b)), contains('flies'));
  });
}

class const _CountLayouts({required final VoidCallback onLayout, super.child})
    extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCountLayouts(onLayout);
}

class _RenderCountLayouts(final VoidCallback onLayout) extends RenderProxyBox {
  @override
  void performLayout() {
    onLayout();
    super.performLayout();
  }
}

const _at200 = Offset(200, 200);

/// Decides the animation of a flight to it.
final class _Decides(final ValueGetter<RectAnimation?> _decide)
    extends MatchedParticipant {
  @override
  RectAnimation? flightAnimation() => _decide();
}

/// Draws the identity's flight itself and writes what it hears.
final class _Draws() extends MatchedParticipant {
  final List<SourceGeometry?> heard = [];
  final List<(SourceGeometry, RectAnimation?)> departures = [];
  int takes = 0;
  SourceGeometry? appear;

  @override
  bool get drawsFlight => true;

  @override
  bool get fades => false;

  @override
  void presentedChanged(SourceGeometry? local) => heard.add(local);

  @override
  SourceGeometry? appearFrom(SourceGeometry rest, RectAnimation? animation) =>
      appear;

  @override
  void departed(SourceGeometry presented, RectAnimation? animation) =>
      departures.add((presented, animation));

  @override
  void taken() => takes++;
}

final class _Bare() extends MatchParticipant {
  @override
  final MotionNamespace namespace = MotionNamespace();

  @override
  Object get id => #bare;

  @override
  MotionClock get clock => MotionClock.instance;

  @override
  bool get isLaidOut => false;

  @override
  SourceGeometry restGeometry() => const SourceGeometry(rect: Rect.zero);

  @override
  SourceGeometry? lastPresented() => null;

  @override
  void ownerChanged() {}

  @override
  void scheduleDecision() {}
}

final class _CountingPainter(final VoidCallback _painted)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => _painted();

  @override
  bool shouldRepaint(_CountingPainter oldDelegate) => false;
}
