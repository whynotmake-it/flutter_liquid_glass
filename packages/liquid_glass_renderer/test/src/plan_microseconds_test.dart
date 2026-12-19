import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/composer_install.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_frames.dart';

// A page of [boundaries] repaint boundaries, two layers each, under a filter
// that moves by [at] and a glass that holds still.
Widget _page(int boundaries, ValueNotifier<double> at) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      _Counted(
        child: Wrap(
          children: [
            for (var i = 0; i < boundaries; i++)
              RepaintBoundary(
                child: SizedBox.square(
                  dimension: 2,
                  child: ColoredBox(color: Color(0xFF000000 + i * 997)),
                ),
              ),
          ],
        ),
      ),
      ValueListenableBuilder(
        valueListenable: at,
        builder: (context, x, _) => Positioned(
          left: 20 + x,
          top: 40,
          child: const SizedBox(
            width: 120,
            height: 60,
            child: LiquidGlassBackdropFilter(
              effect: LiquidGlassFilterEffect.frost(sigma: 8),
              child: SizedBox.expand(),
            ),
          ),
        ),
      ),
      const Positioned(
        left: 200,
        top: 140,
        child: LiquidGlassLayer(
          child: LiquidGlass(
            shape: LiquidRoundedSuperellipse(radius: 20),
            child: SizedBox(width: 120, height: 60),
          ),
        ),
      ),
    ],
  ),
);

// The fewest microseconds the view's planner takes a frame over a page of
// [boundaries], the filter moving each frame, after frames that warm it up,
// and the fewest a bare walk of the same layers takes, one walk after each of
// those frames: every frame plans the same work, the fastest is the one no
// other process on the machine slowed down, and a walk taken between the same
// frames meets the same machine.
Future<({int plan, int walk})> _planMicroseconds(
  WidgetTester tester,
  int boundaries,
) async {
  final at = ValueNotifier<double>(0);
  addTearDown(at.dispose);
  await tester.pumpWidget(_page(boundaries, at));
  final census = GlassFrames.debugAllUnder(
    tester.binding.rootPipelineOwner,
  ).single.census;
  final root = tester.binding.renderViews.single.debugLayer!;
  final plans = <int>[];
  final walks = <int>[];
  for (var frame = 0; frame < 50; frame++) {
    final before = census.planMicroseconds;
    at.value = (frame % 7) * 0.5;
    await tester.pump();
    if (frame >= 10) {
      plans.add(census.planMicroseconds - before);
      walks.add(_walkMicroseconds(root));
    }
  }
  await tester.pumpWidget(const SizedBox());
  return (plan: plans.reduce(min), walk: walks.reduce(min));
}

// The microseconds a walk that visits every layer under [root] takes.
int _walkMicroseconds(Layer root) {
  final watch = Stopwatch()..start();
  var visited = 0;
  void visit(Layer layer) {
    visited++;
    if (layer is ContainerLayer) {
      for (var child = layer.firstChild; child != null;) {
        visit(child);
        child = child.nextSibling;
      }
    }
  }

  visit(root);
  watch.stop();
  assert(visited > 0, 'The walk visited nothing.');
  return watch.elapsedMicroseconds;
}

// Counts the times a planner reads the page's layers.
final class _CountingLayer extends ContainerLayer {
  static int planned = 0;

  @override
  Layer? get firstChild {
    final frames = GlassFrames.debugAllUnder(
      RendererBinding.instance.rootPipelineOwner,
    );
    if (frames.any((frames) => frames.debugInPlan)) planned++;
    return super.firstChild;
  }
}

class _Counted extends SingleChildRenderObjectWidget {
  const _Counted({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderCounted();
}

class _RenderCounted extends RenderProxyBox {
  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final layer = this.layer ??= _CountingLayer();
    context.pushLayer(layer, super.paint, offset);
  }
}

void main() {
  testWidgets('with no composer, a frame plans without reading the layers '
      'around its glass', (tester) async {
    if (debugGlassComposerInstalled) {
      debugUninstallGlassComposer();
      addTearDown(installLiquidGlassComposer);
    }
    _CountingLayer.planned = 0;
    await _planMicroseconds(tester, 3000);
    expect(_CountingLayer.planned, 0);
  });

  // The budget is a multiple of the walk, not a number of microseconds, as a
  // shared CI runner slows both alike: an M-series Mac plans this frame in
  // about seven walks (251 to 267 us against 38 to 41, 2026-12-14), where a
  // fixed quarter of a microsecond a layer failed once in a runner's 1870 us.
  testWidgets('the composer plans a frame of 6000 layers in under 24 bare '
      'walks of them', (tester) async {
    await _planMicroseconds(tester, 3000);
    final (:plan, :walk) = await _planMicroseconds(tester, 3000);
    expect(
      plan,
      lessThan(24 * max(walk, 1)),
      reason: 'planned in $plan us, walked in $walk us',
    );
  }, tags: 'composer');
}
