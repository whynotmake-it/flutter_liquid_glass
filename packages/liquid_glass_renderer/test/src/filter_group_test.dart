// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass over a
// copy is drawn by a runtime effect, which only Impeller draws.
@Tags(['composer'])
library;

import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/composer/group_atlas.dart';
import 'package:liquid_glass_renderer/src/composer/site.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/rendering/flutter_gpu_geometry_renderer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

const _viewSize = Size(300, 300);

// Hard edges under every button, where any shift of a read shows.
Widget _stripes() => Column(
  children: [
    for (var i = 0; i < 30; i++)
      Container(
        height: 10,
        color: Color(0xFF000000 | (i * 2654435761) & 0xFFFFFF),
      ),
  ],
);

Widget _scene(CapturingView view, List<Widget> children) => View(
  view: view,
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      children: [_stripes(), ...children],
    ),
  ),
);

Future<(Uint8List, int)> _draw(
  WidgetTester tester,
  CapturingView view,
  List<Widget> children, {
  required bool groups,
}) async {
  debugGlassPolicy = groups
      ? const PlanPolicy()
      : const PlanPolicy(maxShapes: 0);
  await tester.pumpWidget(
    View(view: view, child: const SizedBox()),
    wrapWithView: false,
  );
  await tester.pumpWidget(_scene(view, children), wrapWithView: false);
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pump();
  await tester.pump();
  final bytes = await view.bytes(tester);
  return (bytes, _layersOf(tester, view));
}

int _layersOf(WidgetTester tester, CapturingView view) {
  final root = tester.binding.renderViews
      .firstWhere((candidate) => identical(candidate.flutterView, view))
      .debugLayer!;
  var count = 0;
  void walk(Layer layer) {
    if (layer is ReadLayer) count++;
    if (layer is ContainerLayer) {
      var child = layer.firstChild;
      while (child != null) {
        walk(child);
        child = child.nextSibling;
      }
    }
  }

  walk(root);
  return count;
}

(double, int) _difference(Uint8List a, Uint8List b) {
  var sum = 0;
  var most = 0;
  for (var i = 0; i < a.length; i++) {
    if (i % 4 == 3) continue;
    final delta = (a[i] - b[i]).abs();
    sum += delta;
    if (delta > most) most = delta;
  }
  return (sum / (a.length * 3 / 4), most);
}

void main() {
  setUp(() {
    debugLiquidGlassReadsCopies = true;
    GroupAtlas.debugRenders = 0;
  });
  Future<void> expectSame(
    WidgetTester tester,
    List<Widget> children, {
    required int layersOn,
    required int layersOff,
  }) async {
    // A boundary's image is taken outside a frame, which the composer does
    // not plan: the view keeps the frame's own.
    final view = CapturingView(
      tester,
      physicalSize: _viewSize * 2,
      devicePixelRatio: 2,
    );
    final (off, countOff) = await _draw(
      tester,
      view,
      children,
      groups: false,
    );
    final (on, countOn) = await _draw(tester, view, children, groups: true);
    expect(countOff, layersOff);
    expect(countOn, layersOn);
    final (mean, most) = _difference(off, on);
    expect(mean, lessThan(0.25), reason: 'mean $mean, most $most');
    await tester.pumpWidget(
      View(view: view, child: const SizedBox()),
      wrapWithView: false,
    );
  }

  testWidgets('buttons apart draw as they do alone, in one layer', (
    tester,
  ) async {
    await expectSame(
      tester,
      [
        glassButton(20, 20),
        glassButton(120, 20),
        glassButton(20, 80),
        glassButton(120, 80),
      ],
      layersOn: 1,
      layersOff: 4,
    );
  }, skip: skipProperGlassTests);

  testWidgets('buttons of different tints draw in one layer as they do alone', (
    tester,
  ) async {
    Widget tinted(double left, double top, Color tint) => Positioned(
      left: left,
      top: top,
      width: 80,
      height: 40,
      child: RawGlassLayer(
        settings: const GlassOptics.ios27Regular(),
        child: RawGlass(
          shape: const LiquidRoundedSuperellipse(radius: 20),
          appearance: GlassAppearance(
            colorModel: const Ios27RegularLook(
              brightness: Brightness.light,
            ),
            tint: tint,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await expectSame(
      tester,
      [
        tinted(20, 20, const Color(0x00007AFF)),
        tinted(120, 20, const Color(0xFF0088FF)),
        tinted(20, 80, const Color(0x00007AFF)),
        tinted(120, 80, const Color(0xCCFF3B30)),
      ],
      layersOn: 1,
      layersOff: 4,
    );
  }, skip: skipProperGlassTests);

  testWidgets('glass of two shapes in a shared read draws no atlas of its '
      'own', (tester) async {
    Widget pair(double left, double top, {double side = 40}) => Positioned(
      left: left,
      top: top,
      width: 100,
      height: 40,
      child: RawGlassLayer(
        settings: const GlassOptics.ios27Regular(),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < 2; i++)
              SizedBox(
                width: side,
                child: const RawGlass(
                  shape: LiquidRoundedSuperellipse(radius: 20),
                  child: SizedBox.expand(),
                ),
              ),
          ],
        ),
      ),
    );
    await expectSame(
      tester,
      [pair(20, 20), pair(140, 20)],
      layersOn: 1,
      layersOff: 2,
    );
    final view = CapturingView(
      tester,
      physicalSize: _viewSize * 2,
      devicePixelRatio: 2,
    );
    await _draw(tester, view, [pair(20, 20), pair(140, 20)], groups: true);
    final renders = FlutterGpuGeometryRenderer.debugTotalRenderCount;
    final groupRenders = GroupAtlas.debugRenders;
    await tester.pumpWidget(
      _scene(view, [pair(20, 20, side: 36), pair(140, 20, side: 36)]),
      wrapWithView: false,
    );
    expect(GroupAtlas.debugRenders - groupRenders, 1);
    expect(FlutterGpuGeometryRenderer.debugTotalRenderCount - renders, 1);
    await tester.pumpWidget(
      View(view: view, child: const SizedBox()),
      wrapWithView: false,
    );
  }, skip: skipProperGlassTests);

  testWidgets('something painted over a later button leaves it out', (
    tester,
  ) async {
    await expectSame(
      tester,
      [
        glassButton(20, 20),
        const Positioned(
          left: 120,
          top: 20,
          width: 80,
          height: 40,
          child: ColoredBox(color: Color(0xFFFF0000)),
        ),
        glassButton(120, 20),
      ],
      layersOn: 2,
      layersOff: 2,
    );
  }, skip: skipProperGlassTests);

  testWidgets('something painted beside a later button leaves it in', (
    tester,
  ) async {
    await expectSame(
      tester,
      [
        glassButton(20, 20),
        const Positioned(
          left: 106,
          top: 30,
          width: 8,
          height: 20,
          child: RepaintBoundary(
            child: ColoredBox(color: Color(0xFFFF0000)),
          ),
        ),
        glassButton(120, 20),
      ],
      layersOn: 1,
      layersOff: 2,
    );
  }, skip: skipProperGlassTests);

  testWidgets('glass under other clips groups with its own neighbours', (
    tester,
  ) async {
    Widget card(double top, List<Widget> buttons) => Positioned(
      left: 10,
      top: top,
      width: 280,
      height: 80,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(children: buttons),
      ),
    );
    await expectSame(
      tester,
      [
        card(10, [glassButton(10, 20), glassButton(110, 20)]),
        card(110, [glassButton(10, 20), glassButton(110, 20)]),
      ],
      layersOn: 2,
      layersOff: 4,
    );
  }, skip: skipProperGlassTests);

  // The faded button reads an image of its own, in its own layer: a scene
  // read's filter would lose the opacity.
  testWidgets('an opacity around one button leaves it out', (tester) async {
    await expectSame(
      tester,
      [
        glassButton(20, 20),
        glassButton(120, 20),
        const Positioned(
          left: 20,
          top: 80,
          width: 80,
          height: 40,
          child: Opacity(
            opacity: 0.5,
            child: RawGlassLayer(
              settings: GlassOptics.ios27Regular(),
              child: RawGlass(
                shape: LiquidRoundedSuperellipse(radius: 20),
                child: SizedBox.expand(),
              ),
            ),
          ),
        ),
      ],
      layersOn: 1,
      layersOff: 2,
    );
  }, skip: skipProperGlassTests);

  // The button above holds part of the one below, which reads an image, in no
  // layer of the scene's.
  testWidgets('glass that overlaps stays apart', (tester) async {
    final reads = <int>{};
    GlassComposer.debugOnPlan = (_, plan) => reads.add(plan.reads.length);
    addTearDown(() => GlassComposer.debugOnPlan = null);
    await expectSame(
      tester,
      [glassButton(20, 20), glassButton(60, 30)],
      layersOn: 1,
      layersOff: 1,
    );
    expect(reads.difference({0}), {2});
  }, skip: skipProperGlassTests);

  testWidgets('glass moving together renders its atlas once', (tester) async {
    final view = CapturingView(
      tester,
      physicalSize: _viewSize * 2,
      devicePixelRatio: 2,
    );
    final offset = ValueNotifier<double>(0);
    addTearDown(offset.dispose);
    await tester.pumpWidget(
      _scene(view, [
        ValueListenableBuilder(
          valueListenable: offset,
          builder: (_, value, child) =>
              Transform.translate(offset: Offset(0, value), child: child),
          child: SizedBox.fromSize(
            size: _viewSize,
            child: Stack(children: [glassButton(20, 20), glassButton(120, 20)]),
          ),
        ),
      ]),
      wrapWithView: false,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
    await tester.pump();
    final rendered = GroupAtlas.debugRenders;
    expect(rendered, greaterThan(0));
    for (var i = 1; i <= 10; i++) {
      offset.value = i * 3.3;
      await tester.pump();
    }
    expect(GroupAtlas.debugRenders, rendered);
    expect(_layersOf(tester, view), 1);
    await tester.pumpWidget(
      View(view: view, child: const SizedBox()),
      wrapWithView: false,
    );
  }, skip: skipProperGlassTests);
}
