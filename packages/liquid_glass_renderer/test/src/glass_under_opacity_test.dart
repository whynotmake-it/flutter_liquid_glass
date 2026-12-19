import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_blur.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_programs.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

void main() => runGlassUnderOpacityTests(SubmittedSceneBinding());

void runGlassUnderOpacityTests(SubmittedSceneCapture binding) {
  for (final arrangement in _Arrangement.values) {
    for (final fake in [
      true,
      if (arrangement != _Arrangement.filter) false,
    ]) {
      for (final (animated, copies) in [
        (false, false),
        (true, false),
        (false, true),
        (true, true),
      ]) {
        _fadeTest(
          binding,
          arrangement,
          fake: fake,
          animated: animated,
          copies: copies,
        );
      }
    }
  }
}

/// What a fade holds in a test.
enum _Arrangement {
  /// One glass layer, all the fade paints.
  alone,

  /// Two glass layers side by side.
  pair,

  /// A glass layer and a plain box painted before it.
  besideContent,

  /// A [LiquidGlassBackdropFilter] frosting its bounds.
  filter,

  /// One glass layer over a [BackdropFilter] of the app's, which the
  /// composer does not copy past: the glass reads its backdrop with copies
  /// too.
  overBackdropFilter;

  /// The rects whose blur is measured, each without its hole.
  List<(Rect, Rect?)> get measured => switch (this) {
    alone || overBackdropFilter => [
      (
        const Rect.fromLTRB(56, 48, 184, 112),
        const Rect.fromLTRB(108, 48, 132, 112),
      ),
    ],
    pair => [
      (const Rect.fromLTRB(22, 48, 98, 112), null),
      (const Rect.fromLTRB(142, 48, 218, 112), null),
    ],
    besideContent => [(const Rect.fromLTRB(22, 48, 138, 112), null)],
    filter => [(const Rect.fromLTRB(56, 48, 184, 112), null)],
  };

  /// Whether what the fade holds reads its backdrop right without the
  /// composer.
  ///
  /// The engine fades a lone layer that can take the fade's opacity, as a
  /// glass layer's seed and a filter can, by drawing it with that opacity
  /// over the real backdrop. A fade that paints more gets a pass of its own,
  /// which starts empty, and glass inside it reads that empty pass, as
  /// Flutter's `BackdropFilter` does there. Copies read what lies under the
  /// fade either way.
  bool get readsRightWithoutCopies => this != pair && this != besideContent;
}

void _fadeTest(
  SubmittedSceneCapture binding,
  _Arrangement arrangement, {
  required bool fake,
  required bool animated,
  required bool copies,
}) {
  final subject = switch (arrangement) {
    _Arrangement.alone => 'a ${fake ? "fake" : "real"} glass layer',
    _Arrangement.pair => 'two ${fake ? "fake" : "real"} glass layers',
    _Arrangement.besideContent =>
      'a ${fake ? "fake" : "real"} glass layer beside other content',
    _Arrangement.filter => 'a LiquidGlassBackdropFilter',
    _Arrangement.overBackdropFilter =>
      'a ${fake ? "fake" : "real"} glass layer over a BackdropFilter',
  };
  final readsRight = copies || arrangement.readsRightWithoutCopies;
  testWidgets(
    '$subject ${readsRight ? "retains its blur" : "reads an empty pass"} '
    'and leaves the frame opaque under '
    '${animated ? "FadeTransition" : "Opacity"} (copies=$copies)',
    (tester) async {
      debugLiquidGlassReadsCopies = copies;
      final oldSize = (binding.captureWidth, binding.captureHeight);
      binding
        ..captureWidth = 240
        ..captureHeight = 160;
      tester.view
        ..physicalSize = const Size(240, 160)
        ..devicePixelRatio = 1;
      addTearDown(() {
        tester.view.reset();
        binding
          ..captureNextScene = false
          ..captured = null
          ..captureWidth = oldSize.$1
          ..captureHeight = oldSize.$2;
      });
      await tester.runAsync(
        () => GlassShaderPrograms.precacheShaders([
          ShaderProgram.fakeGlassSurface.key,
          ShaderProgram.backdropFrost.key,
        ]),
      );
      final opacity = AnimationController(vsync: tester, value: 1);
      addTearDown(opacity.dispose);
      LiquidGlassFrameReport? report;
      void hear(LiquidGlassFrameReport heard) => report = heard;
      LiquidGlassFrameReports.addListener(hear);
      addTearDown(() => LiquidGlassFrameReports.removeListener(hear));
      final faded = _faded(arrangement, fake: fake);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const CustomPaint(painter: _Stripes()),
              if (arrangement == _Arrangement.overBackdropFilter)
                const BackdropFilter(
                  filter: identityColorFilter,
                  child: SizedBox.expand(),
                ),
              if (animated)
                FadeTransition(opacity: opacity, child: faded)
              else
                ValueListenableBuilder<double>(
                  valueListenable: opacity,
                  child: faded,
                  builder: (_, value, child) =>
                      Opacity(opacity: value, child: child),
                ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<Uint8List> capture(double alpha) async {
        opacity.value = alpha;
        binding
          ..armCapture()
          ..scheduleFrame();
        await tester.pump();
        final image = await binding.capturedImage(tester);
        try {
          final pixels = (await rgbaImageOf(tester, image)).bytes;
          if (const bool.fromEnvironment('FAKE_FADE_DUMP')) {
            await tester.runAsync(() async {
              final png = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final path =
                  '${Directory.systemTemp.path}/glass-under-opacity-'
                  '${arrangement.name}-$fake-$animated-$copies-$alpha.png';
              await File(path).writeAsBytes(png!.buffer.asUint8List());
              debugPrint('FAKE_FADE_IMAGE $path');
            });
          }
          var seeThrough = 0;
          for (var i = 3; i < pixels.length; i += 4) {
            if (pixels[i] != 255) seeThrough++;
          }
          expect(
            seeThrough,
            0,
            reason:
                'The stripes fill the frame, so no pixel of it may be '
                'see-through at opacity $alpha.',
          );
          return pixels;
        } finally {
          image.dispose();
        }
      }

      final full = await capture(1);
      final samples = <double, Uint8List>{};
      for (final alpha in [254 / 255, 0.75, 0.5, 0.25]) {
        samples[alpha] = await capture(alpha);
      }
      if (arrangement == _Arrangement.overBackdropFilter && copies) {
        expect(
          report?.reads.map((read) => read.source),
          [LiquidGlassReadSource.backdrop],
          reason: 'Over a BackdropFilter the glass reads its backdrop.',
        );
      }
      final clear = await capture(0);
      // Compare blur against the sharp backdrop, not against another capture
      // of the same potentially broken faded state. The measured rects are
      // untinted and unlit and leave out content and rounded edges.
      for (final (index, (rect, hole)) in arrangement.measured.indexed) {
        var signal = 0.0;
        final retained = <double, double>{
          for (final alpha in samples.keys) alpha: 0,
        };
        for (var y = rect.top.toInt(); y < rect.bottom; y++) {
          for (var x = rect.left.toInt(); x < rect.right; x++) {
            if (hole != null &&
                hole.contains(Offset(x.toDouble(), y.toDouble()))) {
              continue;
            }
            for (var c = 0; c < 3; c++) {
              final i = (y * 240 + x) * 4 + c;
              final blur = full[i] - clear[i];
              signal += blur * blur;
              for (final MapEntry(key: alpha, value: sample)
                  in samples.entries) {
                retained[alpha] =
                    retained[alpha]! + (sample[i] - clear[i]) * blur;
              }
            }
          }
        }
        expect(
          signal,
          greaterThan(1000000),
          reason: 'The opaque reference must visibly blur the stripes.',
        );
        for (final alpha in samples.keys) {
          final expected = (alpha * 255).round() / 255;
          final measured = retained[alpha]! / signal;
          debugPrint(
            'GLASS_UNDER_OPACITY ${arrangement.name}[$index] fake=$fake '
            'animated=$animated copies=$copies alpha=$alpha '
            'retained=$measured expected=$expected',
          );
          if (readsRight) {
            expect(
              (measured - expected).abs(),
              lessThan(0.08),
              reason:
                  'Blur must fade continuously at opacity $alpha, '
                  'not disappear as soon as native opacity creates a '
                  'surface.',
            );
          } else if (alpha >= 0.5) {
            expect(
              (measured - expected).abs(),
              greaterThan(0.1),
              reason:
                  'Without copies, glass under a fade that paints more '
                  'than it reads the empty pass the README declares; if it '
                  'now reads its backdrop, the README and this test move '
                  'with the engine.',
            );
          }
        }
      }
    },
    skip: !fake && skipProperGlassTests,
    tags: copies ? 'composer' : null,
  );
}

/// What [arrangement] fades: glass of [fake] glass, or a filter, over the
/// test's 240 x 160 frame.
Widget _faded(_Arrangement arrangement, {required bool fake}) {
  Widget glass(Widget content) => RawGlassLayer(
    fake: fake,
    settings: const GlassOptics(blur: 8),
    defaultAppearance: const GlassAppearance(
      colorModel: GlassColorModel.direct(
        brightness: Brightness.light,
        glintStrength: 0,
        contourStrength: 0,
        bevelShadowStrength: 0,
      ),
    ),
    child: RawGlass(
      shape: const LiquidRoundedRectangle(radius: 16),
      child: content,
    ),
  );
  return switch (arrangement) {
    _Arrangement.alone || _Arrangement.overBackdropFilter => Center(
      child: glass(
        const SizedBox(
          width: 176,
          height: 112,
          child: Center(
            child: ColoredBox(
              color: Colors.red,
              child: SizedBox.square(dimension: 12),
            ),
          ),
        ),
      ),
    ),
    _Arrangement.pair => Stack(
      children: [
        Positioned(
          left: 10,
          top: 24,
          width: 100,
          height: 112,
          child: glass(const SizedBox.expand()),
        ),
        Positioned(
          left: 130,
          top: 24,
          width: 100,
          height: 112,
          child: glass(const SizedBox.expand()),
        ),
      ],
    ),
    _Arrangement.besideContent => Stack(
      children: [
        const Positioned(
          left: 170,
          top: 50,
          width: 60,
          height: 60,
          child: ColoredBox(color: Colors.blue),
        ),
        Positioned(
          left: 10,
          top: 24,
          width: 140,
          height: 112,
          child: glass(const SizedBox.expand()),
        ),
      ],
    ),
    _Arrangement.filter => const Center(
      child: LiquidGlassBackdropFilter(
        effect: LiquidGlassFilterEffect.frost(sigma: 8),
        child: SizedBox(width: 176, height: 112),
      ),
    ),
  };
}

class _Stripes extends CustomPainter {
  const _Stripes();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    for (var x = 0.0; x < size.width; x += 24) {
      paint.color = (x ~/ 24).isEven ? Colors.black : Colors.white;
      canvas.drawRect(Rect.fromLTWH(x, 0, 24, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_Stripes oldDelegate) => false;
}
