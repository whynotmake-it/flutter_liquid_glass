import 'dart:ui' as ui;

import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion/widgets/drawn.dart'
    show MotionTransitionLayerScene;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/described.dart';
import 'fixtures/frames.dart';
import 'fixtures/semantics.dart';

class const _Counted() extends LeafRenderObjectWidget {
  @override
  _RenderCounted createRenderObject(BuildContext context) => _RenderCounted();
}

class _RenderCounted() extends RenderBox {
  int layouts = 0;
  int paints = 0;

  @override
  void performLayout() {
    layouts++;
    size = constraints.biggest.isFinite
        ? constraints.biggest
        : constraints.constrain(const Size(50, 50));
  }

  @override
  void paint(PaintingContext context, Offset offset) => paints++;
}

Widget _app(Widget child) =>
    Directionality(textDirection: TextDirection.ltr, child: child);

MotionTransitionLayer _layer(WidgetTester tester) =>
    tester.renderObject(find.byType(MotionTransition)).debugLayer!
        as MotionTransitionLayer;

bool _addsTransform(MotionTransitionLayer layer) =>
    layer.total !=
    Matrix4.translationValues(layer.offset.dx, layer.offset.dy, 0);

void main() {
  testWidgets('moving values reach the layer without building, laying out '
      'or repainting the child', (tester) async {
    final offset = MotionValue(Offset.zero);
    final opacity = MotionValue<double>(1);
    final scale = MotionValue<double>(1);
    await tester.pumpWidget(
      _app(
        Center(
          child: SizedBox.square(
            dimension: 100,
            child: MotionTransition(
              offset: offset,
              opacity: opacity,
              scale: scale,
              child: const _Counted(),
            ),
          ),
        ),
      ),
    );
    final child = tester.renderObject<_RenderCounted>(find.byType(_Counted));
    expect(child.paints, 1);
    final rebuilt = <Widget>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget);
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    withSpring(const Spring.response(0.4), () {
      offset.target = const Offset(80, 0);
      opacity.target = 0.2;
      scale.target = 1.5;
    });
    for (var i = 0; i < 10; i++) {
      await tester.pump(frame);
    }
    expect(_layer(tester).alpha, isNotNull);
    withSpring(const Spring.response(0.4), () {
      offset.target = Offset.zero;
      opacity.target = 1;
      scale.target = 1;
    });
    await tester.pumpAndSettle();
    debugOnRebuildDirtyWidget = null;
    expect(rebuilt, isEmpty);
    expect(child.layouts, 1);
    expect(child.paints, 1);
    expect(_layer(tester).alpha, isNull);
    expect(_addsTransform(_layer(tester)), isFalse);
  });

  testWidgets('a transparent child is left out of the scene, blur and '
      'all', (tester) async {
    final opacity = MotionValue<double>(0);
    await tester.pumpWidget(
      _app(
        Center(
          child: SizedBox.square(
            dimension: 100,
            child: MotionTransition(
              opacity: opacity,
              blur: const AlwaysStoppedAnimation(6),
              child: const _Counted(),
            ),
          ),
        ),
      ),
    );
    expect(_layer(tester).debugInScene, isFalse);
    opacity.target = 0.5;
    await tester.pump();
    expect(_layer(tester).debugInScene, isTrue);
  });

  testWidgets('a height takes part in the layout at its presented value '
      'while the child keeps the model', (tester) async {
    final height = MotionValue<double>(100);
    await tester.pumpWidget(
      _app(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MotionTransition(height: height, child: const _Counted()),
            const SizedBox(key: ValueKey('below'), width: 10, height: 10),
          ],
        ),
      ),
    );
    withSpring(const Spring.response(0.4), () => height.target = 200);
    await tester.pump(frame);
    await tester.pump(const Duration(milliseconds: 50));
    final presented = height.value;
    expect(presented, greaterThan(100));
    expect(presented, lessThan(200));
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('below'))).dy,
      closeTo(presented, 1e-6),
    );
    expect(tester.getSize(find.byType(_Counted)).height, 200);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(const ValueKey('below'))).dy, 200);
  });

  testWidgets('a moved child is hit where it is drawn', (tester) async {
    final offset = MotionValue(const Offset(200, 0));
    var taps = 0;
    await tester.pumpWidget(
      _app(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            height: 50,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  width: 50,
                  height: 50,
                  child: MotionTransition(
                    offset: offset,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => taps++,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(const Offset(225, 25));
    expect(taps, 1);
    await tester.tapAt(const Offset(25, 25));
    expect(taps, 1);
  });

  testWidgets('while it moves, the model hit policy hits the child where '
      'its values head, drawn hits it where it is drawn, and none swallows a '
      'press where it is drawn, as UIKit drops it; others reach what is '
      'under it', (tester) async {
    final offset = MotionValue(Offset.zero);
    var taps = 0;
    var behind = 0;
    Widget stage(MotionHitPolicy policy) => _app(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 300,
          height: 50,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => behind++,
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                width: 50,
                height: 50,
                child: MotionTransition(
                  offset: offset,
                  hitPolicy: policy,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => taps++,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    Future<List<(int, int)>> tapsAt(List<double> xs) async {
      final hit = <(int, int)>[];
      for (final x in xs) {
        final (box, under) = (taps, behind);
        await tester.tapAt(Offset(x, 25));
        hit.add((taps - box, behind - under));
      }
      return hit;
    }

    for (final (policy, expected) in [
      (MotionHitPolicy.drawn, [(0, 1), (1, 0), (0, 1)]),
      (MotionHitPolicy.model, [(0, 1), (0, 1), (1, 0)]),
      (MotionHitPolicy.none, [(0, 1), (0, 0), (0, 1)]),
    ]) {
      withoutAnimation(() => offset.target = Offset.zero);
      await tester.pumpWidget(stage(policy));
      withAnimation(
        const TimingCurve.linear(duration: 10),
        () => offset.target = const Offset(200, 0),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      expect(await tapsAt([25, 125, 225]), expected, reason: '$policy');
      await tester.pump(const Duration(seconds: 6));
      expect(await tapsAt([25, 225]), [
        (0, 1),
        (1, 0),
      ], reason: '$policy at rest');
    }
  });

  testWidgets('under the model hit policy a value with no target of its '
      'own, such as a selection, takes touches where it is drawn', (
    tester,
  ) async {
    final offset = MotionValue(Offset.zero);
    final drawn = MotionSelection(() => offset.value);
    var taps = 0;
    await tester.pumpWidget(
      _app(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            height: 50,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  width: 50,
                  height: 50,
                  child: MotionTransition(
                    offset: drawn,
                    hitPolicy: MotionHitPolicy.model,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => taps++,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    withAnimation(
      const TimingCurve.linear(duration: 10),
      () => offset.target = const Offset(200, 0),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.tapAt(const Offset(225, 25));
    expect(taps, 0);
    await tester.tapAt(const Offset(125, 25));
    expect(taps, 1);
  });

  testWidgets('under the model hit policy a child fading in from 0 takes '
      'touches at once; drawn waits for one percent', (tester) async {
    final opacity = MotionValue<double>(0);
    var taps = 0;
    Widget stage(MotionHitPolicy policy) => _app(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox.square(
          dimension: 50,
          child: MotionTransition(
            opacity: opacity,
            hitPolicy: policy,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );
    for (final (policy, expected) in [
      (MotionHitPolicy.drawn, 0),
      (MotionHitPolicy.model, 1),
    ]) {
      withoutAnimation(() => opacity.target = 0);
      taps = 0;
      await tester.pumpWidget(stage(policy));
      withAnimation(
        const TimingCurve.linear(duration: 10),
        () => opacity.target = 1,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(const Offset(25, 25));
      expect(taps, expected, reason: '$policy');
      await tester.pump(const Duration(seconds: 11));
    }
  });

  testWidgets('under the model hit policy a child fading out to 0 takes no '
      'touch at once; drawn takes it while it shows', (tester) async {
    final opacity = MotionValue<double>(1);
    var taps = 0;
    Widget stage(MotionHitPolicy policy) => _app(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox.square(
          dimension: 50,
          child: MotionTransition(
            opacity: opacity,
            hitPolicy: policy,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );
    for (final (policy, expected) in [
      (MotionHitPolicy.drawn, 1),
      (MotionHitPolicy.model, 0),
    ]) {
      withoutAnimation(() => opacity.target = 1);
      taps = 0;
      await tester.pumpWidget(stage(policy));
      withAnimation(
        const TimingCurve.linear(duration: 10),
        () => opacity.target = 0,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.tapAt(const Offset(25, 25));
      expect(taps, expected, reason: '$policy');
      await tester.pump(const Duration(seconds: 6));
    }
  });

  testWidgets("a sized transition's dry layout and intrinsics answer the "
      'size its values give, as its layout does', (tester) async {
    final width = MotionValue<double>(80);
    final height = MotionValue<double>(30);
    await tester.pumpWidget(
      _app(
        Center(
          child: MotionTransition(
            width: width,
            height: height,
            child: const SizedBox(width: 10, height: 10),
          ),
        ),
      ),
    );
    final box = tester.renderObject<RenderBox>(find.byType(MotionTransition));
    expect(box.size, const Size(80, 30));
    expect(box.getDryLayout(const BoxConstraints()), const Size(80, 30));
    expect(box.getMinIntrinsicWidth(double.infinity), 80);
    expect(box.getMaxIntrinsicWidth(double.infinity), 80);
    expect(box.getMinIntrinsicHeight(double.infinity), 30);
    expect(box.getMaxIntrinsicHeight(double.infinity), 30);
  });

  testWidgets('under a muted TickerMode it stops following, and catches up '
      'when the same ticker runs again', (tester) async {
    final offset = MotionValue(Offset.zero);
    await tester.pumpWidget(
      _app(
        TickerMode(
          enabled: false,
          child: MotionTransition(offset: offset, child: const _Counted()),
        ),
      ),
    );
    offset.snap(offset.clock.now, const Offset(30, 0));
    await tester.pump(frame);
    expect(_addsTransform(_layer(tester)), isFalse);
    await tester.pumpWidget(
      _app(
        TickerMode(
          enabled: true,
          child: MotionTransition(offset: offset, child: const _Counted()),
        ),
      ),
    );
    expect(_addsTransform(_layer(tester)), isTrue);
  });

  testWidgets('at opacity 0 the child has no semantics and takes no hits, '
      'with no build', (tester) async {
    final opacity = MotionValue<double>(1);
    var taps = 0;
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox.square(
            dimension: 50,
            child: MotionTransition(
              opacity: opacity,
              child: Semantics(
                label: 'faded',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => taps++,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(semanticLabels(tester), contains('faded'));
    await tester.tapAt(const Offset(25, 25));
    expect(taps, 1);

    final rebuilt = <Widget>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget);
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    withSpring(const Spring.response(0.3), () => opacity.target = 0);
    await tester.pump(frame);
    expect(opacity.value, greaterThan(0));
    expect(semanticLabels(tester), contains('faded'));
    await tester.pumpAndSettle();
    expect(semanticLabels(tester), isNot(contains('faded')));
    await tester.tapAt(const Offset(25, 25));
    expect(taps, 1);

    withSpring(const Spring.response(0.3), () => opacity.target = 1);
    await tester.pump(frame);
    await tester.pump(frame);
    expect(opacity.value, lessThan(1));
    expect(semanticLabels(tester), contains('faded'));
    await tester.tapAt(const Offset(25, 25));
    expect(taps, 2);
    debugOnRebuildDirtyWidget = null;
    expect(rebuilt, isEmpty);
    semantics.dispose();
  });

  testWidgets('the child semantics move with the values in the frame they '
      'come to rest, the last value reached before it too', (tester) async {
    final semantics = tester.ensureSemantics();
    double left() {
      final node = tester.getSemantics(find.bySemanticsLabel('moved'));
      var rect = node.rect;
      for (SemanticsNode? n = node; n != null; n = n.parent) {
        if (n.transform case final transform?) {
          rect = MatrixUtils.transformRect(transform, rect);
        }
      }
      return rect.left / tester.view.devicePixelRatio;
    }

    for (final (name, onPixels) in [('raw', false), ('on pixels', true)]) {
      final x = MotionValue<double>(0);
      await tester.pumpWidget(
        _app(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox.square(
              dimension: 50,
              child: MotionTransition(
                translateX: onPixels
                    ? MotionSelection(() => x.value.roundToDouble())
                    : x,
                child: Semantics(
                  label: 'moved',
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      );
      expect(left(), 0, reason: name);
      withSpring(const Spring.response(0.3), () => x.target = 80);
      for (var frame = 0; x.value != 80; frame++) {
        expect(frame, lessThan(240), reason: name);
        await tester.pump(const Duration(milliseconds: 8));
      }
      expect(left(), 80, reason: name);
    }
    semantics.dispose();
  });

  testWidgets('a pose adds to the single values and moves by a fraction of '
      'the size', (tester) async {
    final pose = ValueNotifier(
      const MotionPose(offsetFraction: Offset(0.5, 0), opacity: 0.5, blur: 3),
    );
    addTearDown(pose.dispose);
    final opacity = MotionValue<double>(0.5);
    final blur = MotionValue<double>(4);
    await tester.pumpWidget(
      _app(
        Align(
          alignment: Alignment.topLeft,
          child: MotionTransition(
            pose: pose,
            opacity: opacity,
            blur: blur,
            child: const SizedBox(width: 40, height: 20),
          ),
        ),
      ),
    );
    final layer = _layer(tester);
    expect(layer.total.getTranslation().x, 20);
    expect(layer.alpha, 64);
    expect(layer.blur, 5);

    pose.value = const MotionPose(offsetFraction: Offset(0, -1));
    await tester.pump();
    expect(layer.total.getTranslation().x, 0);
    expect(layer.total.getTranslation().y, -20);
    expect(layer.alpha, 128);
    expect(layer.blur, 4);
  });

  testWidgets("below input's opacity threshold the child takes no hits but "
      'keeps its semantics', (tester) async {
    final opacity = MotionValue<double>(PressReach.minimumOpacity / 2);
    var taps = 0;
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox.square(
            dimension: 50,
            child: MotionTransition(
              opacity: opacity,
              child: Semantics(
                label: 'faint',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => taps++,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(semanticLabels(tester), contains('faint'));
    await tester.tapAt(const Offset(25, 25));
    expect(taps, 0);
    opacity.target = PressReach.minimumOpacity;
    await tester.pump();
    await tester.tapAt(const Offset(25, 25));
    expect(taps, 1);
    semantics.dispose();
  });

  test('a layer adds no opacity at full, is not added again for a change '
      'under half an alpha step, and is transparent below zero', () {
    final layer = MotionTransitionLayer();
    addTearDown(layer.dispose);
    void look(double opacity) =>
        layer.update(transform: null, clip: null, opacity: opacity, blur: 0);

    look(0.999);
    expect(layer.alpha, isNull);
    look(0.5);
    expect(layer.alpha, 128);
    layer.buildScene(ui.SceneBuilder()).dispose();
    look(0.5 + 0.4 / 255);
    expect(layer.debugSubtreeNeedsAddToScene, isFalse);
    look(0.6);
    expect(layer.debugSubtreeNeedsAddToScene, isTrue);
    look(-0.2);
    expect(layer.alpha, 0);
  });

  testWidgets('a MotionTransition and its render object describe what '
      'they follow and how', (tester) async {
    final offset = MotionValue(Offset.zero);
    expect(described(const MotionTransition()), isEmpty);
    final widget = MotionTransition(
      offset: offset,
      borderRadius: BorderRadius.circular(4),
      hitPolicy: MotionHitPolicy.model,
      child: const SizedBox(width: 10, height: 10),
    );
    expect(described(widget), [
      'offset: $offset',
      'borderRadius: BorderRadius.circular(4.0)',
      'hitPolicy: model',
    ]);
    await tester.pumpWidget(_app(Center(child: widget)));
    expect(
      described(tester.renderObject(find.byType(MotionTransition))),
      containsAll([
        'alignment: Alignment.center',
        'borderRadius: BorderRadius.circular(4.0)',
        'hitPolicy: model',
        'semanticsPolicy: atRest',
      ]),
    );
  });

  testWidgets('debugDrawnClocks answers the clock of each value a '
      'transition draws from', (tester) async {
    final first = ManualMotionClock();
    final second = ManualMotionClock();
    final offset = MotionValue(Offset.zero, clock: first);
    final opacity = MotionValue<double>(1, clock: second);
    final width = MotionValue<double>(10, clock: first);
    await tester.pumpWidget(
      _app(
        Center(
          child: MotionTransition(
            offset: offset,
            opacity: opacity,
            width: width,
            child: const SizedBox(height: 10),
          ),
        ),
      ),
    );
    expect(
      debugDrawnClocks(tester.renderObject(find.byType(MotionTransition))),
      unorderedEquals([same(first), same(second), same(first)]),
    );
    expect(
      debugDrawnClocks(tester.renderObject(find.byType(Center))),
      isEmpty,
    );
  });
}
