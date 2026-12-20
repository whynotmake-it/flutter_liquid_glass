import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion/widgets/resolve.dart'
    show resolveRounds;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/frames.dart';

final List<String> _log = [];

class const _Probe(
  final String name, {
  final void Function(_RenderProbe probe)? onResolve,
  super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderProbe createRenderObject(BuildContext context) =>
      _RenderProbe(name, onResolve);

  @override
  void updateRenderObject(BuildContext context, _RenderProbe renderObject) {
    renderObject.onResolve = onResolve;
    renderObject.markNeedsLayout();
  }
}

class _RenderProbe(
  final String name,
  var void Function(_RenderProbe probe)? onResolve,
) extends RenderProxyBox with MotionResolveHost {
  @override
  void performLayout() {
    super.performLayout();
    _log.add('layout $name');
    scheduleResolve();
  }

  @override
  void resolve() {
    _log.add('resolve $name');
    onResolve?.call(this);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _log.add('paint $name');
    super.paint(context, offset);
  }
}

class const _Follower(final MotionValue<double> value)
    extends LeafRenderObjectWidget {
  @override
  _RenderFollower createRenderObject(BuildContext context) =>
      _RenderFollower(value);
}

class _RenderFollower(final MotionValue<double> value) extends RenderBox {
  final List<double> painted = [];

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    value.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    value.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void performLayout() => size = constraints.smallest;

  @override
  void paint(PaintingContext context, Offset offset) {
    painted.add(value.value);
  }
}

int _children(PipelineOwner owner) {
  var count = 0;
  owner.visitChildren((_) => count++);
  return count;
}

void main() {
  setUp(_log.clear);

  testWidgets('resolve runs after the whole view is laid out and before '
      'any paint', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            _Probe('a', child: SizedBox(height: 10)),
            _Probe('b', child: SizedBox(height: 20)),
          ],
        ),
      ),
    );
    final resolved = _log.indexOf('resolve a');
    expect(resolved, greaterThan(_log.lastIndexOf('layout b')));
    expect(resolved, lessThan(_log.indexOf('paint a')));
    expect(_log.indexOf('resolve b'), lessThan(_log.indexOf('paint a')));
  });

  testWidgets('a value changed in resolve paints in the same frame', (
    tester,
  ) async {
    final value = MotionValue<double>(0);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            _Probe('a', onResolve: (_) => value.snap(value.clock.now, 7)),
            _Follower(value),
          ],
        ),
      ),
    );
    final follower = tester.renderObject<_RenderFollower>(
      find.byType(_Follower),
    );
    expect(follower.painted.last, 7);
  });

  testWidgets('a change in resolve reaches render listeners at once and '
      'widget listeners in the next frame', (tester) async {
    final value = MotionValue<double>(0);
    final heard = <String>[];
    value.addRenderListener(() => heard.add('render ${value.value}'));
    value.addListener(() => heard.add('widget ${value.value}'));
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: _Probe(
          'a',
          onResolve: (_) => value.snap(value.clock.now, 3),
        ),
      ),
    );
    expect(heard, ['render 3.0']);
    await tester.pump(frame);
    expect(heard, ['render 3.0', 'render 3.0', 'widget 3.0']);
    await tester.pump(frame);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a value a render listener commands in resolve is heard in '
      'that resolve', (tester) async {
    final value = MotionValue<double>(0);
    final follower = MotionValue<double>(0);
    final heard = <double>[];
    void follow() => follower.snap(follower.clock.now, value.value * 2);
    void listener() => heard.add(follower.value);
    value.addRenderListener(follow);
    follower.addRenderListener(listener);
    addTearDown(() {
      value.removeRenderListener(follow);
      follower.removeRenderListener(listener);
    });
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: _Probe(
          'a',
          onResolve: (_) => value.snap(value.clock.now, 3),
        ),
      ),
    );
    expect(heard, [6]);
  });

  testWidgets('a value on a clock of its own changed in resolve reaches '
      'render listeners at once, and widget listeners when its clock next '
      'steps', (tester) async {
    final clock = ManualMotionClock(start: 5);
    final value = MotionValue<double>(0, clock: clock);
    final heard = <String>[];
    value.addRenderListener(() => heard.add('render ${value.value}'));
    value.addListener(() => heard.add('widget ${value.value}'));
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: _Probe('a', onResolve: (_) => value.snap(clock.now, 3)),
      ),
    );
    expect(heard, ['render 3.0']);
    clock.advanceTo(5.1);
    expect(heard.last, 'widget 3.0');
  });

  testWidgets('layout marked in resolve is laid out again in the same '
      'frame, and its hosts resolve again', (tester) async {
    var marks = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            _Probe(
              'a',
              onResolve: (probe) {
                if (marks++ < 2) probe.markNeedsLayout();
              },
            ),
          ],
        ),
      ),
    );
    expect(_log.where((e) => e == 'layout a'), hasLength(3));
    expect(_log.where((e) => e == 'resolve a'), hasLength(3));
    expect(_log.indexOf('paint a'), greaterThan(_log.lastIndexOf('resolve a')));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a box placed by where it sits on screen is placed in its '
      'first frame and follows a move in the same frame', (tester) async {
    Widget at(double left) => Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          Positioned(
            left: left,
            top: 0,
            width: 200,
            height: 100,
            child: const _ScreenPlaced(),
          ),
        ],
      ),
    );
    await tester.pumpWidget(at(30));
    final placed = tester.renderObject<_RenderScreenPlaced>(
      find.byType(_ScreenPlaced),
    );
    // It keeps its child at screen x 100 wherever its own box is.
    expect(placed.painted, [70]);
    await tester.pumpWidget(at(60));
    expect(placed.painted, [70, 40]);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a box placed by where it sits on screen follows a move that '
      'a later round of the resolve phase lays out, in the same frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: _Mover(child: _ScreenPlaced()),
      ),
    );
    final placed = tester.renderObject<_RenderScreenPlaced>(
      find.byType(_ScreenPlaced),
    );
    // The mover's resolve moves it from 30 to 60 in the first round.
    expect(placed.painted, [40]);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a box that asks whether it moved follows a move another '
      "host's resolve paints, in the same frame", (tester) async {
    Widget shifted(double shift) => Directionality(
      textDirection: TextDirection.ltr,
      child: _PaintMover(shift, child: const _ScreenPlaced(polls: true)),
    );
    await tester.pumpWidget(shifted(30));
    final placed = tester.renderObject<_RenderScreenPlaced>(
      find.byType(_ScreenPlaced),
    );
    expect(placed.painted, [70]);
    await tester.pumpWidget(shifted(60));
    expect(placed.painted, [70, 40]);
    await tester.pump();
    expect(placed.painted, [70, 40]);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a box that asks whether it moved and has not asks for no '
      'frame while an action waits on the clock', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: _ScreenPlaced(polls: true),
      ),
    );
    final clock = MotionClock.instance;
    final cancel = clock.schedule(clock.now + 5, (_) {});
    await tester.pump();
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    cancel();
  });

  testWidgets('hosts that keep marking each other finish in the next '
      'frame', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: _Probe('a', onResolve: (probe) => probe.markNeedsLayout()),
      ),
    );
    final rounds = _log.where((e) => e == 'resolve a').length;
    expect(rounds, resolveRounds);
    expect(_log.last, 'paint a');
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('the resolve phase leaves the view with its last host', (
    tester,
  ) async {
    await tester.pumpWidget(const _Probe('a'));
    final owner = tester.renderObject(find.byType(_Probe)).owner!;
    expect(_children(owner), 1);
    await tester.pumpWidget(const SizedBox());
    expect(_children(owner), 0);
  });

  testWidgets('a transaction belongs to the frame it closes before', (
    tester,
  ) async {
    await tester.pumpWidget(const _Probe('a'));
    withSpring(Spring.snappy, () {});
    expect(MotionTransaction.layoutAnimation, Spring.snappy);
    withSpring(Spring.bouncy, () {}, tracking: true);
    expect(MotionTransaction.layoutAnimation, Spring.snappy);
    await tester.pump();
    expect(MotionTransaction.layoutAnimation, isNull);
  });

  testWidgets('layout follows a curve as it follows a spring', (
    tester,
  ) async {
    await tester.pumpWidget(const _Probe('a'));
    withAnimation(const TimingCurve.easeInOut(), () {});
    expect(MotionTransaction.layoutAnimation, const TimingCurve.easeInOut());
    withSpring(Spring.bouncy, () {});
    expect(MotionTransaction.layoutAnimation, Spring.bouncy);
    withAnimation(const TimingCurve(duration: 0.5), () {});
    expect(MotionTransaction.layoutAnimation, const TimingCurve(duration: 0.5));
    withAnimation(const TimingCurve(duration: 0), () {});
    expect(MotionTransaction.layoutAnimation!.isImmediate, isTrue);
    withoutAnimation(() {});
    expect(MotionTransaction.layoutAnimation, Spring.immediate);
  });

  testWidgets('a value withTransaction gives the changes is read for the '
      'frame they close before and forgotten after it', (tester) async {
    await tester.pumpWidget(const _Probe('a'));
    final key = MotionTransactionKey<String>('none');
    expect(MotionTransaction.layoutValue(key), 'none');
    withTransaction(key, 'push', () {});
    expect(MotionTransaction.layoutValue(key), 'push');
    expect(MotionTransaction.layoutAnimation, isNull);
    await tester.pump();
    expect(MotionTransaction.layoutValue(key), 'none');
  });

  testWidgets('the innermost withTransaction of a key wins, a value set '
      'around withSpring rides with its spring, and withoutAnimation keeps '
      'the values around and inside it', (tester) async {
    await tester.pumpWidget(const _Probe('a'));
    final key = MotionTransactionKey<int>(0);
    final other = MotionTransactionKey<int>(0);
    withTransaction(key, 1, () => withTransaction(key, 2, () {}));
    expect(MotionTransaction.layoutValue(key), 2);
    withTransaction(key, 1, () => withSpring(Spring.snappy, () {}));
    expect(MotionTransaction.layoutValue(key), 1);
    expect(MotionTransaction.layoutAnimation, Spring.snappy);
    withTransaction(
      key,
      3,
      () => withoutAnimation(() => withTransaction(other, 4, () {})),
    );
    expect(MotionTransaction.layoutAnimation, Spring.immediate);
    expect(MotionTransaction.layoutValue(key), 3);
    expect(MotionTransaction.layoutValue(other), 4);
  });

  testWidgets('a later outermost transaction replaces what an earlier one '
      'gave the frame, a curve too; a tracking one leaves it', (tester) async {
    await tester.pumpWidget(const _Probe('a'));
    final key = MotionTransactionKey<int>(0);
    withSpring(Spring.snappy, () => withTransaction(key, 1, () {}));
    withSpring(Spring.bouncy, () {});
    expect(MotionTransaction.layoutAnimation, Spring.bouncy);
    expect(MotionTransaction.layoutValue(key), 0);
    withSpring(Spring.snappy, () => withTransaction(key, 1, () {}));
    withSpring(Spring.bouncy, () {}, tracking: true);
    expect(MotionTransaction.layoutAnimation, Spring.snappy);
    expect(MotionTransaction.layoutValue(key), 1);
    withAnimation(const TimingCurve.easeInOut(), () {});
    expect(MotionTransaction.layoutAnimation, const TimingCurve.easeInOut());
    expect(MotionTransaction.layoutValue(key), 0);
  });

  testWidgets("a delayed transaction starts the frame's layout its delay "
      'after the time it ran at, which a host on another clock does not '
      'wait for', (tester) async {
    await tester.pumpWidget(const _Probe('a'));
    final clock = MotionClock.instance;
    expect(MotionTransaction.layoutWait(clock), 0);
    withSpring(Spring.snappy, () {}, delay: 0.05);
    expect(MotionTransaction.layoutWait(clock), moreOrLessEquals(0.05));
    expect(MotionTransaction.layoutWait(ManualMotionClock()), 0);
    withSpring(Spring.snappy, () {});
    expect(MotionTransaction.layoutWait(clock), 0);
    withSpring(Spring.snappy, () {}, delay: 0.05);
    await tester.pump();
    expect(MotionTransaction.layoutWait(clock), 0);
  });

  testWidgets('a clock that waits dozes through the frames a host resolves '
      'in', (tester) async {
    await tester.pumpWidget(const _ScreenPlaced());
    const frame = Duration(milliseconds: 16);
    final clock = MotionClock.instance;
    var ran = 0;
    clock.schedule(clock.now + 0.5, (_) => ran++);
    await tester.pump(frame);
    expect(tester.binding.hasScheduledFrame, isFalse);

    // Another part of the app draws a frame, and the clock sits it out.
    tester.binding.scheduleFrame();
    await tester.pump(frame);
    expect(tester.binding.hasScheduledFrame, isFalse);

    // A change due sooner wakes it all the same.
    clock.schedule(clock.now + 0.1, (_) => ran++);
    for (var i = 0; i < 10; i++) {
      await tester.pump(frame);
    }
    expect(ran, 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
    for (var i = 0; i < 40; i++) {
      await tester.pump(frame);
    }
    expect(ran, 2);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}

class const _Mover({required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  _RenderMover createRenderObject(BuildContext context) => _RenderMover();
}

// Stands its child at x 30, and moves it to 60 in its first resolve.
class _RenderMover()
    extends RenderBox
    with RenderObjectWithChildMixin<RenderBox>, MotionResolveHost {
  double _left = 30;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! BoxParentData) child.parentData = BoxParentData();
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    final child = this.child!
      ..layout(const BoxConstraints.tightFor(width: 200, height: 100));
    (child.parentData! as BoxParentData).offset = Offset(_left, 0);
    scheduleResolve();
  }

  @override
  void resolve() {
    if (_left == 60) return;
    _left = 60;
    markNeedsLayout();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child!;
    context.paintChild(
      child,
      offset + (child.parentData! as BoxParentData).offset,
    );
  }
}

class const _PaintMover(final double shift, {required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  _RenderPaintMover createRenderObject(BuildContext context) =>
      _RenderPaintMover(shift);

  @override
  void updateRenderObject(BuildContext context, _RenderPaintMover mover) {
    mover.target = shift;
    mover.markNeedsLayout();
  }
}

// Paints its child shifted right, and takes a new shift in its resolve
// without laying anything out.
class _RenderPaintMover(var double target)
    extends RenderProxyBox
    with MotionResolveHost {
  double _shift = 0;

  @override
  void performLayout() {
    super.performLayout();
    scheduleResolve();
  }

  @override
  void resolve() {
    if (_shift == target) return;
    _shift = target;
    markNeedsPaint();
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(_shift, 0, 0, 1);

  @override
  void paint(PaintingContext context, Offset offset) =>
      context.paintChild(child!, offset + Offset(_shift, 0));
}

class const _ScreenPlaced({final bool polls = false})
    extends LeafRenderObjectWidget {
  @override
  _RenderScreenPlaced createRenderObject(BuildContext context) =>
      _RenderScreenPlaced(polls);
}

// Lays out an inner offset that puts a mark at screen x 100, from where the
// resolve phase saw its box: a popover's placement in small. Polling, it
// asks to resolve only where its box moved.
class _RenderScreenPlaced(final bool polls)
    extends RenderBox
    with MotionResolveHost {
  double _seen = 0;
  double _inner = 0;
  final List<double> painted = [];

  @override
  bool get resolvesEveryFrame =>
      !polls || localToGlobal(Offset.zero).dx != _seen;

  @override
  void performLayout() {
    size = constraints.biggest;
    _inner = 100 - _seen;
  }

  @override
  void resolve() {
    final seen = localToGlobal(Offset.zero).dx;
    if (seen == _seen) return;
    _seen = seen;
    markNeedsLayout();
  }

  @override
  void paint(PaintingContext context, Offset offset) => painted.add(_inner);
}
