@Tags(['composer'])
library;

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/composer_install.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/rendering/opacity_pass_seed.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'hosted_band.dart';
import 'plan_watch.dart';
import 'shared.dart';

const _key = ValueKey('screen');

final _filter = ui.ImageFilter.compose(
  outer: const ui.ColorFilter.matrix(<double>[
    1.2, 0, 0, 0, 8, //
    0, 1.2, 0, 0, 8, //
    0, 0, 1.2, 0, 8, //
    0, 0, 0, 0.7, 0,
  ]),
  inner: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
);

final _washBand = HostedBand(
  LiquidGlassFilterEffect.image(_filter, reach: 3),
  repaintBoundary: true,
  fill: const Color(0x33FFFFFF),
);

Widget _scene({
  double shift = 0,
  bool texture = false,
  bool band = true,
  bool glass = false,
  double glassTop = 80,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: RepaintBoundary(
    key: _key,
    child: Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: const [
                  Color(0xFF1E3A8A),
                  Color(0xFFF59E0B),
                  Color(0xFF10B981),
                ],
                begin: Alignment(-1 + shift, -1),
                end: Alignment.bottomRight,
                tileMode: TileMode.mirror,
              ),
            ),
            child: const Center(
              child: Text(
                'Page under the band',
                style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 22),
              ),
            ),
          ),
        ),
        if (texture)
          const Positioned(
            left: 40,
            top: 20,
            width: 20,
            height: 20,
            child: Texture(textureId: 1),
          ),
        if (band)
          Positioned(left: 0, right: 0, top: 0, height: 60, child: _washBand),
        if (glass)
          Positioned.fromRect(
            rect: Rect.fromLTWH(190, glassTop, 56, 40),
            child: RawGlassLayer(
              settings: const GlassOptics.ios27Regular().copyWith(
                blur: 0,
              ),
              child: const RawGlass(
                shape: LiquidRoundedSuperellipse(radius: 28),
                child: SizedBox.expand(),
              ),
            ),
          ),
      ],
    ),
  ),
);

LiquidGlassBackdropFilterLayer _band(WidgetTester tester) =>
    tester.layers.whereType<LiquidGlassBackdropFilterLayer>().single;

void main() {
  testWidgets(
    'the band over a copy drawn in the very frame what lies under '
    'it changed draws what reading the backdrop draws',
    (tester) async {
      useView(tester, const Size(260, 200));

      // flutter_tester renders only a process's first backdrop filter
      // reliably, so the reference reads the backdrop first.
      debugLiquidGlassReadsCopies = false;
      await tester.pumpWidget(_scene());
      final reading = await boundaryPixels(tester, find.byKey(_key));
      expect(_band(tester).serves, isFalse);

      debugLiquidGlassReadsCopies = true;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_scene(shift: 0.3));
      expect(_band(tester).serves, isTrue);
      await tester.pumpWidget(_scene());
      expect(_band(tester).serves, isTrue);
      expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);
      // The copy reads as far as the blur's reach, the backdrop reads the pass.
      expect(
        largestDifference(
          reading,
          await boundaryPixels(tester, find.byKey(_key)),
        ),
        lessThanOrEqualTo(2),
      );

      await tester.pumpWidget(_scene(band: false));
      expect(
        largestDifference(
          reading,
          await boundaryPixels(tester, find.byKey(_key)),
        ),
        greaterThan(40),
      );
    },
    skip: skipProperGlassTests,
  );

  testWidgets(
    'the band keeps its copy while what lies under it holds '
    'still',
    (tester) async {
      debugLiquidGlassReadsCopies = true;
      useView(tester, const Size(260, 200));
      final watch = PlanWatch();
      await tester.pumpWidget(_scene());
      final changes = watch.changes(_band(tester));
      for (var i = 0; i < 5; i++) {
        tester.binding.scheduleFrame();
        await tester.pump();
      }
      expect(_band(tester).serves, isTrue);
      expect(watch.changes(_band(tester)), changes);
    },
    skip: skipProperGlassTests,
  );

  testWidgets(
    'the band reads its backdrop over a layer the copy cannot '
    'draw',
    (tester) async {
      debugLiquidGlassReadsCopies = true;
      useView(tester, const Size(260, 200));
      await tester.pumpWidget(_scene(texture: true));
      expect(_band(tester).serves, isFalse);
    },
    skip: skipProperGlassTests,
  );

  testWidgets(
    'the copy under the band is drawn in one image with the '
    'copies of the glass in the frame',
    (tester) async {
      debugLiquidGlassReadsCopies = true;
      useView(tester, const Size(260, 200));

      await tester.pumpWidget(_scene(glass: true, glassTop: 140, shift: 0.3));
      final drawn = GlassWork.images;
      await tester.pumpWidget(_scene(glass: true, glassTop: 140));
      expect(_band(tester).serves, isTrue);
      expect(glassLayerOf(tester).debugDrewOverCopy, isTrue);
      expect(GlassWork.images, drawn + 1);
    },
    skip: skipProperGlassTests,
  );

  testWidgets(
    'glass over the band copies in one more image, drawing the band '
    'in, and both hold once nothing moves',
    (
      tester,
    ) async {
      copyIntoImages();
      debugLiquidGlassReadsCopies = true;
      useView(tester, const Size(260, 200));

      await tester.pumpWidget(_scene(glass: true, glassTop: 30, shift: 0.3));
      var drawn = GlassWork.images;
      await tester.pumpWidget(_scene(glass: true, glassTop: 30));
      expect(_band(tester).serves, isTrue);
      expect(glassLayerOf(tester).debugDrewOverCopy, isTrue);
      expect(GlassWork.images, drawn + 2);
      drawn = GlassWork.images;
      glassLayerOf(tester).markNeedsPaint();
      await tester.pump();
      expect(glassLayerOf(tester).debugDrewOverCopy, isTrue);
      expect(GlassWork.images, drawn);
    },
    skip: skipProperGlassTests,
  );

  testWidgets(
    'glass near the band draws from its own copy while the band '
    'draws from its copy, and reads its backdrop while the band reads '
    'its',
    (tester) async {
      debugLiquidGlassReadsCopies = true;
      useView(tester, const Size(260, 200));

      await tester.pumpWidget(_scene(glass: true));
      expect(_band(tester).serves, isTrue);
      expect(glassLayerOf(tester).debugDrewOverCopy, isTrue);
      expect(
        tester.layers.whereType<BackdropFilterLayer>().where(
          (layer) => layer is! OpacitySeedLayer || layer.seeded,
        ),
        isEmpty,
      );

      await tester.pumpWidget(_scene(glass: true, texture: true));
      expect(_band(tester).serves, isFalse);
      expect(glassLayerOf(tester).debugDrewOverCopy, isFalse);
    },
    skip: skipProperGlassTests,
  );

  testWidgets(
    'the band reading its backdrop keeps to the rounded clip above it '
    'after a clip that cut nothing, and follows that clip as the band moves '
    'under it',
    (tester) async {
      useView(tester, const Size(260, 200));
      addTearDown(installLiquidGlassComposer);
      const page = Color(0xFF1E3A8A);
      const under = Color(0xFF10B981);

      // The band in a repaint boundary of its own inside another, so that
      // moving the outer one adds the inner one to the scene as it was.
      Widget rounded({required double top}) => Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: _key,
          child: ColoredBox(
            color: page,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(40),
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: ClipRect(child: ColoredBox(color: under)),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: top,
                      height: 60,
                      child: RepaintBoundary(child: _washBand),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      Future<int> apart(Offset point, Color from) async {
        final pixels = await boundaryPixels(tester, find.byKey(_key));
        final at = (point.dy.toInt() * 260 + point.dx.toInt()) * 4;
        final colors = [from.r, from.g, from.b];
        return [
          for (var channel = 0; channel < 3; channel++)
            (pixels[at + channel] - (colors[channel] * 255).round()).abs(),
        ].reduce((a, b) => a > b ? a : b);
      }

      for (final composer in [true, false]) {
        await tester.pumpWidget(const SizedBox());
        if (!composer) debugUninstallGlassComposer();
        await tester.pumpWidget(rounded(top: 0));
        if (composer) expect(_band(tester).serves, isFalse);
        // Outside the clip's corner, over the band's.
        expect(
          await apart(const Offset(23, 23), page),
          lessThanOrEqualTo(1),
          reason: 'composer: $composer',
        );
        await tester.pumpWidget(rounded(top: 40));
        // Inside the clip, where the corner it had before it moved lies.
        expect(
          await apart(const Offset(23, 63), under),
          greaterThan(20),
          reason: 'composer: $composer',
        );
      }
    },
    skip: skipProperGlassTests,
  );
}
