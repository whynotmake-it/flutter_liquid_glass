// Containers that take a slot in turns: the glass of one goes on as the glass
// of the other, as the islands a container keeps in a change.

import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/surfaces/container_slot.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/capturing_view.dart';

const _own = Key('own');
const _page = Key('page');

typedef _Islands = Map<Object, Rect>;

// A capsule and a circle, as a tab bar has them, and a field and a button, as
// a chat has them.
const _Islands _tabs = {
  #tabs: Rect.fromLTWH(20, 500, 260, 60),
  #search: Rect.fromLTWH(292, 500, 60, 60),
};
const _Islands _line = {
  #field: Rect.fromLTWH(16, 510, 270, 50),
  #send: Rect.fromLTWH(296, 510, 50, 50),
};
const _Islands _tabsAlone = {#tabs: Rect.fromLTWH(20, 500, 332, 60)};

// The glass that goes on: what each island of a line was in the bar.
const _was = <Object, Object>{#field: #tabs, #send: #search};

/// The islands of a bar and of a line in its place, which it turns into and
/// back: in two containers of one slot, or, [together], in one container that
/// keeps the islands of [_was].
class const _Turns({
  final _Islands bar = _tabs,
  final _Islands line = _line,
  final bool together = false,
  final bool keeps = true,
  final Set<Object> united = const {},
  final Map<Object, LiquidShape> shapes = const {},
  final Map<Object, Glass> glass = const {},
  final Map<Object, GlassIslandTransition> transitions = const {},
  final Map<Object, Widget> contents = const {},
  final bool interactive = false,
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

  Object _idOf(Object island) {
    final was = _was[island];
    return widget.together && widget.keeps && widget.bar.containsKey(was)
        ? was!
        : island;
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
                  key: ValueKey(_idOf(id)),
                  rect: rect,
                  child: GlassIsland(
                    id: _idOf(id),
                    union: widget.united.contains(id) ? #union : null,
                    shape:
                        widget.shapes[id] ?? LiquidRoundedSuperellipse.capsule,
                    glass: widget.glass[id] ?? const Glass.regular(),
                    transition:
                        widget.transitions[id] ?? GlassIslandTransition.matched,
                    interactive: widget.interactive,
                    child: widget.contents[id] ?? const SizedBox.expand(),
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
        _container(_own, null, open ? widget.line : widget.bar)
      else ...[
        _container(_own, turns.own, widget.bar),
        if (open) _container(_page, turns.ofPages, widget.line),
      ],
    ],
  );
}

class const _Mark(final Color color, final Alignment at)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: at,
    child: SizedBox.square(dimension: 24, child: ColoredBox(color: color)),
  );
}

typedef _Drawn = ({
  Object? id,
  Rect rect,
  double opacity,
  double blur,
  double swell,
  LiquidShape shape,
  Color? tint,
});

const _plain = GlassTraitsOverrideData();
const _reduced = GlassTraitsOverrideData(
  reduceMotion: true,
  prefersCrossFade: false,
);
const _crossFades = GlassTraitsOverrideData(
  reduceMotion: true,
  prefersCrossFade: true,
);

void main() {
  _TurnsState state(WidgetTester tester) => tester.state(find.byType(_Turns));

  Future<void> pump(
    WidgetTester tester,
    _Turns turns, {
    GlassTraitsOverrideData traits = _plain,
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
          (
            id: body.id,
            rect: body.rect,
            opacity: body.opacity,
            blur: body.frame.blur,
            swell: body.frame.scaleY,
            shape: body.frame.shape,
            tint: body.frame.tint,
          ),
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
    List<int> at = const [0],
    GlassTraitsOverrideData traits = _plain,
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

  for (final (name, at, bar, line, traits) in [
    ('takes the slot', [0], _tabs, _line, _plain),
    ('takes the slot and gives it back', [0, 70], _tabs, _line, _plain),
    ('gives the slot back on its way', [0, 9], _tabs, _line, _plain),
    ('turns on its way twice', [0, 9, 14], _tabs, _line, _plain),
    ('takes one body into two', [0, 70], _tabsAlone, _line, _plain),
    ('turns one body into two on its way', [0, 9], _tabsAlone, _line, _plain),
    ('takes two bodies into one', [0, 70], _tabs, _tabsAlone, _plain),
    ('takes the slot under Reduce Motion', [0, 9], _tabs, _line, _reduced),
    ('takes it under Prefer Cross-Fade', [0, 70], _tabs, _line, _crossFades),
  ]) {
    testWidgets('a container that $name draws as one container that keeps '
        'its islands', (tester) async {
      final one = await run(
        tester,
        _Turns(
          bar: bar,
          line: line,
          together: true,
          keeps: !(traits.prefersCrossFade ?? false),
        ),
        at: at,
        traits: traits,
      );
      final two = await run(
        tester,
        _Turns(bar: bar, line: line),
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
            rectMoreOrLessEquals(
              body.rect,
              // A body that keeps its content swells from its far edge as
              // another is born out of it, one with other content about its
              // center: up to half a swell between them.
              epsilon: line.length > bar.length ? 10 : 1e-2,
            ),
            reason: reason,
          );
          expect(
            other.rect.width,
            moreOrLessEquals(body.rect.width, epsilon: 1e-2),
            reason: reason,
          );
          expect(
            other.rect.height,
            moreOrLessEquals(body.rect.height, epsilon: 1e-2),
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

  testWidgets('glass that other content comes into swells and springs back; '
      'an island that keeps its id only moves', (tester) async {
    double peak(List<List<_Drawn>> frames, int body) =>
        frames.map((frame) => frame[body].swell).reduce(math.max);
    final turned = await run(tester, const _Turns(), at: [0, 70]);
    for (final way in [turned.sublist(0, 70), turned.sublist(70)]) {
      for (var body = 0; body < 2; body++) {
        expect(peak(way, body), inInclusiveRange(1.18, 1.26));
        expect(way.last[body].swell, moreOrLessEquals(1, epsilon: 0.01));
      }
    }
    final kept = await run(tester, const _Turns(together: true));
    final still = await run(tester, const _Turns(), traits: _reduced);
    for (var body = 0; body < 2; body++) {
      expect(peak(kept, body), 1);
      expect(peak(still, body), 1);
    }
  });

  /// What shows as [turns] turn in their page's islands, frame by frame.
  Future<List<List<_Drawn>>> open(WidgetTester tester, _Turns turns) =>
      run(tester, turns);

  Matcher near(Rect rect) => rectMoreOrLessEquals(rect, epsilon: 0.5);

  testWidgets('the body of a union goes on as the body nearest to it, and the '
      'other grows out of that', (tester) async {
    final frames = await open(tester, const _Turns(united: {#tabs, #search}));
    expect(
      frames.first.single.rect,
      near(const Rect.fromLTRB(20, 500, 352, 560)),
    );
    for (final frame in frames) {
      expect(frame.firstWhere((body) => body.id == #field).opacity, 1);
    }
    expect(frames.last.map((body) => body.id), [#field, #send]);
    expect(frames.last.last.rect, near(_line[#send]!));
  });

  testWidgets('a body goes on as the body of a union', (tester) async {
    final frames = await run(
      tester,
      const _Turns(united: {#field, #send}),
      at: const [0, 70],
    );
    expect(frames.first.map((body) => body.rect), [
      near(_tabs[#tabs]!),
      near(_tabs[#search]!),
    ]);
    for (final frame in frames) {
      expect(frame.first.opacity, 1);
      expect(frame.first.rect.width, greaterThan(250));
    }
    expect(
      frames[69].single.rect,
      near(const Rect.fromLTRB(16, 510, 346, 560)),
    );
    expect(frames.last.map((body) => body.id), [#tabs, #search]);
  });

  for (final united in const [
    <Object>{},
    {#field, #send},
  ]) {
    testWidgets('the outline and the tint turn into those of the glass that '
        'goes on${united.isEmpty ? '' : ', of a union too'}', (tester) async {
      const red = Color(0xFFFF0000);
      const blue = Color(0xFF0000FF);
      const own = LiquidRoundedSuperellipse(radius: 10);
      final frames = await open(
        tester,
        _Turns(
          united: united,
          shapes: const {#field: own},
          glass: const {
            #tabs: Glass.regular(tint: red),
            #field: Glass.regular(tint: blue),
          },
        ),
      );
      var radius = 30.0;
      var share = 1.0;
      for (final frame in frames) {
        final field = frame.first;
        final now = (field.shape as LiquidRoundedSuperellipse).topRadius;
        expect(now, lessThanOrEqualTo(radius + 0.1));
        radius = now;
        if (field.tint case final tint?) {
          expect(tint.r, lessThanOrEqualTo(share + 0.01));
          expect(tint.a, moreOrLessEquals(1, epsilon: 0.01));
          share = tint.r;
        }
      }
      expect(radius, moreOrLessEquals(10, epsilon: 0.1));
      expect(share, lessThan(0.1));
      expect(
        (frames[6].first.shape as LiquidRoundedSuperellipse).topRadius,
        inExclusiveRange(11, 29),
      );
    });
  }

  testWidgets('glass of another kind, and an island that does not match, go '
      'and come on their own', (tester) async {
    for (final turns in const [
      _Turns(glass: {#send: Glass.clear()}),
      _Turns(transitions: {#send: GlassIslandTransition.materialize}),
      _Turns(transitions: {#search: GlassIslandTransition.materialize}),
    ]) {
      final frames = await open(tester, turns);
      final (field, send) = (
        frames[4].singleWhere((body) => body.id == #field),
        frames[4].singleWhere((body) => body.id == #send),
      );
      expect(field.opacity, 1);
      expect(send.opacity, lessThan(1));
      expect(frames[4], hasLength(3), reason: 'the circle leaves by itself');
      expect(frames.last.map((body) => body.id), [#field, #send]);
    }
  });

  testWidgets('the content turns inside the glass that goes on, and turns '
      'back from where it stands', (tester) async {
    final view = CapturingView(
      tester,
      logicalSize: const Size(372, 600),
      pixelRatio: 1,
    );
    await view.empty();
    await tester.pumpWidget(
      wrapWithView: false,
      View(
        view: view,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            child: _Turns(
              contents: {
                #tabs: _Mark(Color(0xFFFF0000), Alignment(-0.5, 0)),
                #field: _Mark(Color(0xFF0000FF), Alignment(0.5, 0)),
              },
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();

    Future<(double, double)> shown() async {
      final pixels = await tester.runAsync(view.last.toByteData);
      var red = 0;
      var blue = 0;
      for (var i = 0; i < pixels!.lengthInBytes; i += 4) {
        final (r, g, b) = (
          pixels.getUint8(i),
          pixels.getUint8(i + 1),
          pixels.getUint8(i + 2),
        );
        red = math.max(red, r - math.max(g, b));
        blue = math.max(blue, b - math.max(r, g));
      }
      return (red / 255, blue / 255);
    }

    Future<void> turn(int frames, {required bool open}) async {
      final (redBefore, blueBefore) = await shown();
      state(tester).turn();
      await tester.pump();
      var (red, blue) = await shown();
      expect(red, moreOrLessEquals(redBefore, epsilon: 0.05));
      expect(blue, moreOrLessEquals(blueBefore, epsilon: 0.05));
      for (var i = 0; i < frames; i++) {
        await pacedFrame(tester, glassPumpStep);
        final (nextRed, nextBlue) = await shown();
        final reason = 'frame $i: $red to $nextRed, $blue to $nextBlue';
        final (going, came) = open
            ? (red - nextRed, nextBlue - blue)
            : (blue - nextBlue, nextRed - red);
        expect(going, inInclusiveRange(-0.1, 0.25), reason: reason);
        expect(came, inInclusiveRange(-0.1, 0.25), reason: reason);
        (red, blue) = (nextRed, nextBlue);
      }
    }

    final (red, blue) = await shown();
    expect(red, greaterThan(0.8));
    expect(blue, lessThan(0.05));
    await turn(9, open: true);
    final (midRed, midBlue) = await shown();
    expect(midRed, inExclusiveRange(0.02, 0.6));
    expect(midBlue, inExclusiveRange(0.1, 0.9));
    await turn(4, open: false);
    await turn(60, open: true);
    final (lastRed, lastBlue) = await shown();
    expect(lastRed, lessThan(0.05));
    expect(lastBlue, greaterThan(0.8));
  });

  testWidgets('a press goes on with the glass it lifted', (tester) async {
    await pump(tester, const _Turns(interactive: true));
    final finger = await tester.startGesture(_tabs[#search]!.center);
    await tester.pumpMotionFrames(20);
    Rect circle(Key key) => tester
        .probeGlassContainer(find.byKey(key))
        .bodies
        .where((body) => body.isShown)
        .last
        .scaledRect;
    final lifted = circle(_own);
    expect(lifted.width, greaterThan(61));
    await finger.up();
    state(tester).turn();
    await tester.pump();
    expect(circle(_page).width, moreOrLessEquals(lifted.width, epsilon: 0.5));
    await tester.settleMotion();
    expect(circle(_page), near(_line[#send]!));
  });
}
