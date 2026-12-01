@Tags(['composer'])
library;

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/composer_install.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_frames.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_site.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/opacity_pass_seed.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

Widget _glass() => const RawGlassLayer(
  settings: GlassOptics.ios27Regular(),
  child: SizedBox(
    width: 120,
    height: 60,
    child: RawGlass(
      shape: LiquidRoundedSuperellipse(radius: 20),
      child: SizedBox.expand(),
    ),
  ),
);

RenderLiquidGlassLayer _glassLayer(WidgetTester tester) =>
    tester.allRenderObjects.whereType<RenderLiquidGlassLayer>().toSet().single;

List<GlassFrames> _frames() =>
    GlassFrames.debugAllUnder(RendererBinding.instance.rootPipelineOwner);

void main() {
  for (final (name, glass) in [
    ('a glass layer', _glass()),
    (
      'a fake glass layer',
      const RawGlassLayer(
        fake: true,
        child: SizedBox(
          width: 120,
          height: 60,
          child: RawGlass(
            shape: LiquidRoundedSuperellipse(radius: 20),
            child: SizedBox.expand(),
          ),
        ),
      ),
    ),
    (
      'a backdrop filter',
      const SizedBox(
        width: 120,
        height: 60,
        child: LiquidGlassBackdropFilter(
          effect: LiquidGlassFilterEffect.frost(sigma: 8),
          child: SizedBox.expand(),
        ),
      ),
    ),
  ]) {
    testWidgets(
      '$name reads its own backdrop until the composer is installed',
      (tester) async {
        debugUninstallGlassComposer();
        addTearDown(installLiquidGlassComposer);
        await tester.pumpWidget(
          Directionality(textDirection: TextDirection.ltr, child: glass),
        );
        expect(_frames().single.debugPlanner, isA<DirectReads>());

        installLiquidGlassComposer();
        tester.binding.scheduleFrame();
        await tester.pump();
        expect(_frames().single.debugPlanner, isA<GlassComposer>());
      },
    );
  }

  testWidgets(
    'the composer installed while glass shows under a fractional opacity '
    'plans the next frame, and the glass stops seeding the pass',
    (tester) async {
      debugUninstallGlassComposer();
      debugLiquidGlassReadsCopies = true;
      addTearDown(installLiquidGlassComposer);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Opacity(opacity: 0.5, child: _glass()),
        ),
      );
      final frames = _frames().single;
      final layer = _glassLayer(tester);
      bool seeded() => tester.layers.whereType<OpacitySeedLayer>().any(
        (seed) => seed.seeded,
      );
      expect(frames.debugPlanner, isA<DirectReads>());
      expect(layer.debugDrewOverCopy, isFalse);
      expect(seeded(), isTrue);

      installLiquidGlassComposer();
      expect(frames.debugPlanner, isA<DirectReads>());
      tester.binding.scheduleFrame();
      await tester.pump();
      expect(frames.debugPlanner, isA<GlassComposer>());
      expect(layer.debugDrewOverCopy, isTrue);
      expect(seeded(), isFalse, reason: 'glass over a copy reads no backdrop');
    },
    skip: skipProperGlassTests,
  );

  testWidgets(
    'idle glass under a fractional opacity leaves the pass unseeded',
    (tester) async {
      debugLiquidGlassReadsCopies = true;
      Widget scene({required double visibility}) => Directionality(
        textDirection: TextDirection.ltr,
        child: Opacity(
          opacity: 0.5,
          child: RawGlassLayer(
            settings: const GlassOptics.ios27Regular(),
            child: SizedBox(
              width: 120,
              height: 60,
              child: RawGlass(
                shape: const LiquidRoundedSuperellipse(radius: 20),
                appearance: GlassAppearance(
                  colorModel: const GlassColorModel.direct(
                    brightness: Brightness.light,
                  ),
                  visibility: visibility,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      bool seeded() => tester.layers.whereType<OpacitySeedLayer>().any(
        (seed) => seed.seeded,
      );
      await tester.pumpWidget(scene(visibility: 1));
      expect(_glassLayer(tester).debugDrewOverCopy, isTrue);
      expect(seeded(), isFalse);

      await tester.pumpWidget(scene(visibility: 0));
      await tester.pumpAndSettle();
      expect(seeded(), isFalse, reason: 'idle glass reads no backdrop');
    },
    skip: skipProperGlassTests,
  );

  testWidgets(
    'glass turned to its backdrop while it shows paints again without a '
    'copy slot, and back',
    (tester) async {
      debugLiquidGlassReadsCopies = true;
      await tester.pumpWidget(
        Directionality(textDirection: TextDirection.ltr, child: _glass()),
      );
      final layer = _glassLayer(tester);
      bool slotted() => tester.layers.whereType<GlassSlotLayer>().isNotEmpty;
      expect(layer.debugDrewOverCopy, isTrue);
      expect(slotted(), isTrue);

      debugLiquidGlassReadsCopies = false;
      tester.binding.scheduleFrame();
      await tester.pump();
      expect(slotted(), isFalse);
      expect(
        layer.debugDrewOverCopy,
        isFalse,
        reason: 'glass with no slot reads its backdrop, whatever was planned',
      );

      debugLiquidGlassReadsCopies = true;
      tester.binding.scheduleFrame();
      await tester.pump();
      expect(layer.debugDrewOverCopy, isTrue);
      expect(slotted(), isTrue);
    },
    skip: skipProperGlassTests,
  );

  testWidgets('a band that hosts its own filter layer, shown before the '
      'composer is installed, reads its copy from the next frame', (
    tester,
  ) async {
    debugUninstallGlassComposer();
    debugLiquidGlassReadsCopies = true;
    addTearDown(installLiquidGlassComposer);
    tester.view
      ..physicalSize = const Size(260, 200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    LiquidGlassBackdropFilterLayer band() =>
        tester.layers.whereType<LiquidGlassBackdropFilterLayer>().single;

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: Color(0xFF3060C0),
                child: Center(child: Text('Page under the band')),
              ),
            ),
            Positioned(left: 0, right: 0, top: 0, height: 60, child: _Band()),
          ],
        ),
      ),
    );
    expect(_frames().single.debugPlanner, isA<DirectReads>());
    expect(band().serves, isFalse);

    installLiquidGlassComposer();
    tester.binding.scheduleFrame();
    await tester.pump();
    expect(_frames().single.debugPlanner, isA<GlassComposer>());
    expect(band().serves, isTrue);
  }, skip: skipProperGlassTests);
}

class _Band extends LeafRenderObjectWidget {
  const _Band();

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBand();
}

class _RenderBand extends RenderBox with LiquidGlassBackdropFilterHost {
  final _layer = LayerHandle<LiquidGlassBackdropFilterLayer>();

  @override
  LiquidGlassBackdropFilterLayer? get backdropFilterLayer => _layer.layer;

  @override
  bool get sizedByParent => true;

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  bool get isRepaintBoundary => true;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    final layer = (_layer.layer ??= LiquidGlassBackdropFilterLayer(
      effect: LiquidGlassFilterEffect.image(
        ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        reach: 3,
      ),
      clip: offset & size,
    ))..clip = offset & size;
    context.pushLayer(layer, (_, _) {}, offset);
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}
