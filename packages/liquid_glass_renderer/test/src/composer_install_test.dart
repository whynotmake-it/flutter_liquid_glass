@Tags(['composer'])
library;

import 'dart:ui' as ui;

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
import 'package:liquid_glass_renderer/src/rendering/opacity_pass_seed.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'hosted_band.dart';
import 'shared.dart';

void main() {
  for (final (name, glass) in [
    ('a glass layer', regularGlass),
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
        expect(glassFrames().single.debugPlanner, isA<DirectReads>());

        installLiquidGlassComposer();
        tester.binding.scheduleFrame();
        await tester.pump();
        expect(glassFrames().single.debugPlanner, isA<GlassComposer>());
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
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Opacity(opacity: 0.5, child: regularGlass),
        ),
      );
      final frames = glassFrames().single;
      final layer = glassLayerOf(tester);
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
    'the first install decides whether glass reads copies, and a later one '
    'keeps it',
    (tester) async {
      debugUninstallGlassComposer();
      addTearDown(() => composerReadsCopies = true);
      addTearDown(installLiquidGlassComposer);
      debugLiquidGlassReadsCopies = true;
      installLiquidGlassComposer(readsCopies: false);
      installLiquidGlassComposer();
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: regularGlass,
        ),
      );
      expect(glassFrames().single.debugPlanner, isA<GlassComposer>());
      expect(glassLayerOf(tester).debugDrewOverCopy, isFalse);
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
      expect(glassLayerOf(tester).debugDrewOverCopy, isTrue);
      expect(seeded(), isFalse);

      await tester.pumpWidget(scene(visibility: 0));
      await tester.pumpAndSettle();
      expect(seeded(), isFalse, reason: 'idle glass reads no backdrop');
    },
    skip: skipProperGlassTests,
  );

  testWidgets(
    'glass that reads a copy paints into the same slot layer frame after '
    'frame',
    (tester) async {
      debugLiquidGlassReadsCopies = true;
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: regularGlass,
        ),
      );
      final layer = glassLayerOf(tester);
      final slot = tester.layers.whereType<GlassSlotLayer>().single;
      for (var i = 0; i < 3; i++) {
        layer.markNeedsPaint();
        await tester.pump();
        expect(layer.debugDrewOverCopy, isTrue);
        expect(tester.layers.whereType<GlassSlotLayer>().single, same(slot));
      }
    },
    skip: skipProperGlassTests,
  );

  testWidgets(
    'glass turned to its backdrop while it shows paints again without a '
    'copy slot, and back',
    (tester) async {
      debugLiquidGlassReadsCopies = true;
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: regularGlass,
        ),
      );
      final layer = glassLayerOf(tester);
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
    useView(tester, const Size(260, 200));
    LiquidGlassBackdropFilterLayer band() =>
        tester.layers.whereType<LiquidGlassBackdropFilterLayer>().single;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0xFF3060C0),
                child: Center(child: Text('Page under the band')),
              ),
            ),
            Positioned(left: 0, right: 0, top: 0, height: 60, child: _band),
          ],
        ),
      ),
    );
    expect(glassFrames().single.debugPlanner, isA<DirectReads>());
    expect(band().serves, isFalse);

    installLiquidGlassComposer();
    tester.binding.scheduleFrame();
    await tester.pump();
    expect(glassFrames().single.debugPlanner, isA<GlassComposer>());
    expect(band().serves, isTrue);
  }, skip: skipProperGlassTests);
}

final _band = HostedBand(
  LiquidGlassFilterEffect.image(
    ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
    reach: 3,
  ),
  repaintBoundary: true,
);
