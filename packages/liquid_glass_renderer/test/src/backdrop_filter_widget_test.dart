import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show ImageFilter;

import 'package:flutter/rendering.dart' show BackdropFilterLayer;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/composer_install.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/opacity_pass_seed.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_programs.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_uniforms.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

void main() {
  runBackdropFilterWidgetTests(SubmittedSceneBinding());

  testWidgets('without the composer it reads its own backdrop in its bounds', (
    tester,
  ) async {
    debugUninstallGlassComposer();
    addTearDown(installLiquidGlassComposer);
    useView(tester, _view);
    await tester.pumpWidget(_scene());
    final layer = _layer(tester);
    expect(layer.standIn, isNull);
    expect(layer.clip, _box);
  }, skip: skipProperGlassTests);

  testWidgets(
    'installed after it showed, the composer draws it from a copy on the '
    'next frame',
    (tester) async {
      debugUninstallGlassComposer();
      debugLiquidGlassReadsCopies = true;
      addTearDown(installLiquidGlassComposer);
      useView(tester, _view);
      await tester.pumpWidget(_scene());
      expect(_layer(tester).serves, isFalse);

      installLiquidGlassComposer();
      tester.binding.scheduleFrame();
      await tester.pump();
      expect(_layer(tester).serves, isTrue);
    },
    skip: skipProperGlassTests,
    tags: 'composer',
  );

  testWidgets(
    'scaled under a filter no matrix follows, it asks for where it lies on '
    'the screen',
    (tester) async {
      useView(tester, _view);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
            child: Center(
              child: Transform.scale(
                scale: 1.5,
                child: SizedBox(width: 100, height: 40, child: _filter(8)),
              ),
            ),
          ),
        ),
      );
      final ask = FilterPlanSite.of(_layer(tester)).ask(const ViewPixels(1));
      expect(
        ask.drawn,
        rectMoreOrLessEquals(
          tester.getRect(find.byType(LiquidGlassBackdropFilter)),
        ),
      );
    },
    skip: skipProperGlassTests,
    tags: 'composer',
  );

  testWidgets('disabled, it paints its child with no filter layer', (
    tester,
  ) async {
    useView(tester, _view);
    Widget scene({required bool enabled}) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(
          width: 100,
          height: 40,
          child: LiquidGlassBackdropFilter(
            effect: const LiquidGlassFilterEffect.frost(sigma: 8),
            enabled: enabled,
            child: const ColoredBox(color: Color(0xFF00FF00)),
          ),
        ),
      ),
    );
    await tester.pumpWidget(scene(enabled: false));
    expect(tester.layers.whereType<LiquidGlassBackdropFilterLayer>(), isEmpty);
    expect(find.byType(ColoredBox), findsOneWidget);
    await tester.pumpWidget(scene(enabled: true));
    expect(
      tester.layers.whereType<LiquidGlassBackdropFilterLayer>(),
      hasLength(1),
    );
  }, skip: skipProperGlassTests);

  testWidgets('a new effect reaches its layer without a layout', (
    tester,
  ) async {
    useView(tester, _view);
    await tester.pumpWidget(_scene(sigma: 8));
    final layer = _layer(tester);
    await tester.pumpWidget(_scene(sigma: 12));
    expect(identical(_layer(tester), layer), isTrue);
    expect(
      (layer.effect as LiquidGlassFrostFilterEffect).sigma,
      12,
    );
  }, skip: skipProperGlassTests);

  testWidgets(
    'scrolled without a layout, it keeps its layer and is drawn from a copy',
    (tester) async {
      debugLiquidGlassReadsCopies = true;
      useView(tester, _view);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ListView(
            controller: controller,
            children: [
              for (var row = 0; row < 40; row++)
                SizedBox(
                  height: 20,
                  child: row == 4
                      ? Stack(
                          children: [
                            Positioned.fill(
                              child: ColoredBox(color: _stripe(row)),
                            ),
                            Positioned(
                              left: 40,
                              width: 200,
                              top: 0,
                              bottom: 0,
                              child: _filter(8),
                            ),
                          ],
                        )
                      : ColoredBox(color: _stripe(row)),
                ),
            ],
          ),
        ),
      );
      await tester.pump();
      final layer = _layer(tester);
      final clip = layer.clip;
      expect(layer.serves, isTrue);
      controller.jumpTo(50);
      await tester.pump();
      expect(identical(_layer(tester), layer), isTrue);
      expect(layer.clip, clip);
      expect(layer.serves, isTrue);
    },
    skip: skipProperGlassTests,
    tags: 'composer',
  );

  for (final (fits, policy) in [
    (true, const PlanPolicy()),
    (false, const PlanPolicy(maxFrostShare: 4)),
  ]) {
    testWidgets(
      'a frost too wide for the shader over a quarter-size copy '
      '${fits ? 'shrinks its copy, frosted in the frame,' : 'reads an image'} '
      'while what lies under it moves',
      (tester) async {
        debugLiquidGlassReadsCopies = true;
        debugGlassPolicy = policy;
        useView(tester, const Size(1050, 1050), pixelRatio: 2.625);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              children: [
                ListView(
                  controller: controller,
                  children: [
                    for (var row = 0; row < 80; row++)
                      SizedBox(
                        height: 20,
                        child: ColoredBox(color: _stripe(row)),
                      ),
                  ],
                ),
                Positioned(
                  left: 40,
                  top: 60,
                  width: 200,
                  height: 80,
                  child: _filter(7),
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        final reports = <LiquidGlassFrameReport>[];
        LiquidGlassFrameReports.addListener(reports.add);
        addTearDown(() => LiquidGlassFrameReports.removeListener(reports.add));
        for (var step = 1; step <= 3; step++) {
          controller.jumpTo(step * 13.0);
          await tester.pump();
        }
        final read = reports.last.reads.single;
        expect(
          read.source,
          fits ? LiquidGlassReadSource.scene : LiquidGlassReadSource.image,
        );
        expect(reports.last.imagesDrawn, fits ? 0 : 1);
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );
  }

  testWidgets(
    'a frost under glass that covers part of it keeps its filters while it '
    'holds still',
    (tester) async {
      debugLiquidGlassReadsCopies = true;
      useView(tester, _view);
      await _expectNoNewFilters(
        tester,
        _filter(3),
        const [Rect.fromLTWH(180, 100, 120, 60)],
      );
    },
    skip: skipProperGlassTests,
    tags: 'composer',
  );

  group('a shader of the app', () {
    ui.FragmentProgram program() =>
        GlassShaderPrograms.cached(ShaderProgram.backdropFrost.key)!;

    test('takes its uniforms where the effect says: uRect at float 2, the '
        "app's floats from 6, its images from the second sampler", () {
      expect(AppShaderUniforms.rect, 2);
      expect(AppShaderUniforms.floats, 6);
      expect(AppShaderUniforms.images, 1);
    });

    test('is equal while its program, reach, floats and images are', () {
      final shader = program();
      expect(
        LiquidGlassFilterEffect.shader(shader, reach: 4, floats: const [1, 2]),
        LiquidGlassFilterEffect.shader(shader, reach: 4, floats: const [1, 2]),
      );
      expect(
        LiquidGlassFilterEffect.shader(shader, reach: 4, floats: const [1, 2]),
        isNot(
          LiquidGlassFilterEffect.shader(shader, reach: 4, floats: const [1]),
        ),
      );
      expect(
        LiquidGlassFilterEffect.shader(shader, reach: 4),
        isNot(LiquidGlassFilterEffect.shader(shader, reach: 5)),
      );
    }, skip: skipProperGlassTests);

    Widget scrolled(ScrollController controller) => Directionality(
      textDirection: TextDirection.ltr,
      child: ListView(
        controller: controller,
        children: [
          for (var row = 0; row < 40; row++)
            SizedBox(
              height: 20,
              child: row == 4
                  ? Stack(
                      children: [
                        Positioned.fill(child: ColoredBox(color: _stripe(row))),
                        Positioned(
                          left: 40,
                          width: 200,
                          top: 0,
                          bottom: 0,
                          child: LiquidGlassBackdropFilter(
                            effect: LiquidGlassFilterEffect.shader(
                              program(),
                              reach: 6,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ],
                    )
                  : ColoredBox(color: _stripe(row)),
            ),
        ],
      ),
    );

    testWidgets(
      'over the backdrop, takes its rect on the screen and follows it when '
      'a scroll moves it without a paint',
      (tester) async {
        debugUninstallGlassComposer();
        addTearDown(installLiquidGlassComposer);
        useView(tester, _view);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(scrolled(controller));
        final layer = _layer(tester);
        expect(layer.standIn, isNull);
        expect(layer.shaderRect, const Rect.fromLTWH(40, 80, 200, 20));
        controller.jumpTo(50);
        await tester.pump();
        expect(identical(_layer(tester), layer), isTrue);
        expect(layer.shaderRect, const Rect.fromLTWH(40, 30, 200, 20));
      },
      skip: skipProperGlassTests,
    );

    testWidgets(
      'scrolled, is drawn from a copy in the frame',
      (tester) async {
        debugLiquidGlassReadsCopies = true;
        useView(tester, _view);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(scrolled(controller));
        await tester.pump();
        final layer = _layer(tester);
        expect(layer.serves, isTrue);
        controller.jumpTo(10);
        await tester.pump();
        expect(layer.serves, isTrue);
        expect(layer.debugImageCopy, isNull);
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );

    testWidgets(
      'at three device pixels a point, reads a copy of its own at the '
      "screen's pixels",
      (tester) async {
        debugLiquidGlassReadsCopies = true;
        useView(tester, _view * 3, pixelRatio: 3);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(scrolled(controller));
        controller.jumpTo(10);
        await tester.pump();
        final fate = FilterPlanSite.of(_layer(tester)).fate;
        expect(fate, isA<LeadFate>());
        expect((fate as LeadFate).read.layout.share, 1);
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );

    testWidgets(
      "holds the copy of glass over it at the screen's pixels, and of glass "
      'over that glass',
      (tester) async {
        debugLiquidGlassReadsCopies = true;
        GlassPlan? plan;
        GlassComposer.debugOnPlan = (_, next) => plan = next;
        addTearDown(() => GlassComposer.debugOnPlan = null);
        useView(tester, _view * 3, pixelRatio: 3);
        Widget glass(Rect rect) => Positioned.fromRect(
          rect: rect,
          child: const RawGlassLayer(
            settings: GlassOptics(blur: 12),
            child: RawGlass(
              shape: LiquidRoundedSuperellipse(radius: 20),
              child: SizedBox.expand(),
            ),
          ),
        );
        Future<List<int>> shares({required bool shader}) async {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: Stack(
                children: [
                  Positioned.fill(child: ColoredBox(color: _stripe(0))),
                  if (shader)
                    Positioned.fromRect(
                      rect: _box,
                      child: LiquidGlassBackdropFilter(
                        effect: LiquidGlassFilterEffect.shader(
                          program(),
                          reach: 6,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  glass(_box.deflate(10)),
                  glass(_box.deflate(20)),
                ],
              ),
            ),
          );
          return [
            for (final read in plan!.reads)
              if (read.lead.ask.look.glass != null) read.layout.share,
          ];
        }

        expect(await shares(shader: false), [greaterThan(1), greaterThan(1)]);
        expect(await shares(shader: true), [1, 1]);
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );

    testWidgets(
      'animated, takes its new floats every frame and stays in the frame',
      (tester) async {
        debugLiquidGlassReadsCopies = true;
        useView(tester, _view);
        Widget animated(double frost) => Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: _stripe(0))),
              Positioned.fromRect(
                rect: _box,
                child: LiquidGlassBackdropFilter(
                  effect: LiquidGlassFilterEffect.shader(
                    program(),
                    reach: 6,
                    floats: [frost],
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        );
        await tester.pumpWidget(animated(0));
        final layer = _layer(tester);
        for (var frame = 1; frame <= 90; frame++) {
          await tester.pumpWidget(animated(frame.toDouble()));
          expect(
            (layer.effect as LiquidGlassShaderFilterEffect).floats,
            [frame.toDouble()],
          );
        }
        expect(layer.serves, isTrue);
        expect(layer.debugImageCopy, isNull);
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );

    testWidgets(
      'under glass, is drawn into the copy the glass reads, and nothing in '
      'the frame reads its backdrop',
      (tester) async {
        debugLiquidGlassReadsCopies = true;
        useView(tester, _view);
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var row = 0; row < 24; row++)
                        Expanded(child: ColoredBox(color: _stripe(row))),
                    ],
                  ),
                ),
                Positioned.fromRect(
                  rect: _box,
                  child: LiquidGlassBackdropFilter(
                    effect: LiquidGlassFilterEffect.shader(
                      program(),
                      reach: 6,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
                const Positioned(
                  left: 80,
                  top: 90,
                  width: 120,
                  height: 60,
                  child: RawGlassLayer(
                    settings: GlassOptics(blur: 4),
                    child: RawGlass(
                      shape: LiquidRoundedSuperellipse(radius: 20),
                      child: SizedBox.expand(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        for (var frame = 0; frame < 3; frame++) {
          tester.binding.scheduleFrame();
          await tester.pump();
        }
        final glass = glassLayerOf(tester);
        expect(glass.debugDrewOverCopy, isTrue);
        expect(_layer(tester).serves, isTrue);
        expect(
          tester.layers.whereType<BackdropFilterLayer>().where(
            (layer) => layer is! OpacitySeedLayer || layer.seeded,
          ),
          isEmpty,
        );
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );

    testWidgets(
      'under two glass, keeps its filters while it holds still',
      (tester) async {
        debugLiquidGlassReadsCopies = true;
        useView(tester, _view);
        await _expectNoNewFilters(
          tester,
          LiquidGlassBackdropFilter(
            effect: LiquidGlassFilterEffect.shader(program(), reach: 6),
            child: const SizedBox.expand(),
          ),
          const [
            Rect.fromLTWH(20, 40, 90, 50),
            Rect.fromLTWH(190, 140, 100, 70),
          ],
        );
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );

    testWidgets(
      'at rest, is drawn from an image of its own',
      (tester) async {
        debugLiquidGlassReadsCopies = true;
        useView(tester, _view);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(scrolled(controller));
        final layer = _layer(tester);
        for (var frame = 0; frame < 120; frame++) {
          tester.binding.scheduleFrame();
          await tester.pump();
          if (layer.debugImageCopy != null) break;
        }
        expect(layer.serves, isTrue);
        expect(layer.debugImageCopy, isNotNull);
      },
      skip: skipProperGlassTests,
      tags: 'composer',
    );
  });
}

/// Shared host/device workload: the filter drawn from a copy against the
/// same filter reading its backdrop, under a rounded clip. flutter_tester
/// draws a backdrop filter only in its first render, so the host checks
/// only that a copy is drawn; a device compares the pixels.
void runBackdropFilterWidgetTests(TestWidgetsFlutterBinding testBinding) {
  final binding = (testBinding as SubmittedSceneCapture)
    ..captureWidth = _view.width.toInt()
    ..captureHeight = _view.height.toInt();
  final onDevice = testBinding is LiveTestWidgetsFlutterBinding;

  Future<Uint8List> capture(
    WidgetTester tester, {
    required bool copies,
    bool filtered = true,
    bool flutters = false,
  }) async {
    debugLiquidGlassReadsCopies = copies;
    await tester.pumpWidget(_scene(filtered: filtered, flutters: flutters));
    await tester.pump();
    if (filtered && !flutters) {
      final layer = _layer(tester);
      expect(layer.serves, copies, reason: 'copies: $copies');
      if (copies) {
        debugPrint(
          'backdrop filter widget: the copy is drawn '
          '${layer.debugImageCopy == null ? 'in the frame' : 'as an image'}',
        );
      }
    }
    final pixels = await binding.nextFramePixels(tester);
    await tester.pumpWidget(const SizedBox());
    return pixels.bytes;
  }

  testWidgets(
    'the filter widget draws from a copy while copies are on',
    (
      tester,
    ) async {
      await tester.runAsync(precacheLiquidGlass);
      useView(tester, _view);
      await capture(tester, copies: true);
    },
    skip: skipProperGlassTests,
    tags: 'composer',
  );

  testWidgets(
    'the filter widget drawn from a copy is near the backdrop read, and '
    'both keep to the rounded clip above it',
    (tester) async {
      await tester.runAsync(precacheLiquidGlass);
      useView(tester, _view);
      final copied = await capture(tester, copies: true);
      final read = await capture(tester, copies: false);
      final plain = await capture(tester, copies: false, filtered: false);
      debugUninstallGlassComposer();
      final direct = await capture(tester, copies: false);
      installLiquidGlassComposer();
      final flutter = await capture(tester, copies: false, flutters: true);
      int at(Uint8List bytes, Offset point, int channel) =>
          bytes[((point.dy.toInt() * _view.width.toInt()) + point.dx.toInt()) *
                  4 +
              channel];
      var most = 0;
      var sum = 0;
      var count = 0;
      for (var y = _box.top + 8; y < _box.bottom - 8; y++) {
        for (var x = _box.left + 8; x < _box.right - 8; x++) {
          final point = Offset(x, y);
          for (var channel = 0; channel < 3; channel++) {
            final apart =
                (at(copied, point, channel) - at(read, point, channel)).abs();
            if (apart > most) most = apart;
            sum += apart;
            count++;
          }
        }
      }
      debugPrint(
        'backdrop filter widget: copy against backdrop read, most '
        '$most, mean ${(sum / count).toStringAsFixed(2)} levels',
      );
      expect(most, lessThanOrEqualTo(_near));
      const middle = Offset(140, 120);
      int fromPlain(Uint8List bytes) => [
        for (var channel = 0; channel < 3; channel++)
          (at(bytes, middle, channel) - at(plain, middle, channel)).abs(),
      ].reduce((a, b) => a > b ? a : b);
      debugPrint(
        'backdrop filter widget: the middle moves ${fromPlain(copied)} '
        'levels from the unfiltered stripes in the copy, ${fromPlain(read)} '
        'in the backdrop read',
      );
      expect(fromPlain(copied), greaterThan(20), reason: 'the copy is frosted');
      expect(
        fromPlain(read),
        greaterThan(20),
        reason: 'the backdrop is frosted',
      );
      var directApart = 0;
      for (var y = 0; y < _view.height; y++) {
        for (var x = 0; x < _view.width; x++) {
          final point = Offset(x.toDouble(), y.toDouble());
          for (var channel = 0; channel < 3; channel++) {
            final apart =
                (at(direct, point, channel) - at(flutter, point, channel))
                    .abs();
            if (apart > directApart) directApart = apart;
          }
        }
      }
      expect(
        directApart,
        lessThanOrEqualTo(1),
        reason:
            "without the composer it draws what Flutter's BackdropFilter in "
            'a ClipRect draws',
      );
      for (final point in _unfiltered) {
        for (var channel = 0; channel < 3; channel++) {
          expect(
            at(copied, point, channel),
            closeTo(at(plain, point, channel), 1),
            reason: 'a copy left $point unfiltered',
          );
          expect(
            at(read, point, channel),
            closeTo(at(plain, point, channel), 1),
            reason: 'the backdrop read left $point unfiltered',
          );
        }
      }
    },
    // flutter_tester draws a backdrop filter only in its first render.
    skip: skipProperGlassTests || !onDevice,
    tags: 'composer',
  );
}

const _view = Size(320, 240);

const _box = Rect.fromLTWH(40, 60, 200, 120);

/// How far, in levels of 255, a frost drawn from a copy lies from the blur
/// Impeller draws: NEAR. On a Mac (Metal) the copy's frost, drawn in the
/// frame by its shader, lay at most 5 levels and 0.59 on average from the
/// backdrop read over these stripes.
const int _near = 6;

/// Points in the box's rect but outside its rounded corners, and outside
/// the box.
const _unfiltered = [Offset(41, 61), Offset(238, 178), Offset(20, 20)];

// Shows [filter] in [_box] under glass at [glass], each of a blur of its own
// so that each plans a read of its own, with a spot under them that moves
// every frame so that every frame plans, and expects that, once warm, no
// frame makes a filter.
Future<void> _expectNoNewFilters(
  WidgetTester tester,
  Widget filter,
  List<Rect> glass,
) async {
  Widget frame(double spot) => Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: _stripe(0))),
        Positioned(
          left: spot,
          top: 100,
          width: 20,
          height: 20,
          child: ColoredBox(color: _stripe(1)),
        ),
        Positioned.fromRect(rect: _box, child: filter),
        for (final (i, rect) in glass.indexed)
          Positioned.fromRect(
            rect: rect,
            child: RawGlassLayer(
              settings: GlassOptics(blur: 4.0 + 6 * i),
              child: const RawGlass(
                shape: LiquidRoundedSuperellipse(radius: 20),
                child: SizedBox.expand(),
              ),
            ),
          ),
      ],
    ),
  );
  for (var i = 0; i < 4; i++) {
    await tester.pumpWidget(frame(60.0 + i));
  }
  expect(_layer(tester).serves, isTrue);
  for (final layer
      in tester.allRenderObjects.whereType<RenderLiquidGlassLayer>().toSet()) {
    expect(layer.debugDrewOverCopy, isTrue);
  }
  GlassWork.filters = 0;
  for (var i = 0; i < 8; i++) {
    await tester.pumpWidget(frame(64.0 + i));
  }
  expect(GlassWork.filters, 0);
}

Color _stripe(int row) =>
    row.isEven ? const Color(0xFFD03030) : const Color(0xFF3050E0);

Widget _filter(double sigma) => LiquidGlassBackdropFilter(
  effect: LiquidGlassFilterEffect.frost(sigma: sigma),
  child: const SizedBox.expand(),
);

Widget _scene({
  double sigma = 8,
  bool filtered = true,
  bool flutters = false,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      Positioned.fill(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var row = 0; row < 30; row++)
              Expanded(child: ColoredBox(color: _stripe(row))),
          ],
        ),
      ),
      Positioned.fromRect(
        rect: _box,
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(30)),
          child: switch ((filtered, flutters)) {
            (true, true) => ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                child: const SizedBox.expand(),
              ),
            ),
            (true, false) => _filter(sigma),
            (false, _) => const SizedBox.expand(),
          },
        ),
      ),
    ],
  ),
);

LiquidGlassBackdropFilterLayer _layer(WidgetTester tester) =>
    tester.layers.whereType<LiquidGlassBackdropFilterLayer>().single;
