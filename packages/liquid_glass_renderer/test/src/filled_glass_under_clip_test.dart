// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass over a
// copy is drawn by a runtime effect, which only Impeller draws. Without them
// the drawing test returns early.
@Tags(['composer'])
library;

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const _card = Rect.fromLTRB(16, 60, 250, 180);

// A button [gap] points from the right and bottom edges of the card that
// clips it, over two colors and a red line just inside the card's bottom, and
// a sheet of glass over both where [sheet].
Widget _scene(double gap, {required bool sheet}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFFF2F2F7))),
      ),
      Positioned.fromRect(
        rect: _card,
        child: ClipRect(
          child: Stack(
            children: [
              const Positioned.fill(
                child: RepaintBoundary(
                  child: ColoredBox(color: Color(0xFFFF2090)),
                ),
              ),
              const Positioned(
                left: 0,
                top: 40,
                bottom: 0,
                width: 150,
                child: RepaintBoundary(
                  child: ColoredBox(color: Color(0xFF103010)),
                ),
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 1.5,
                child: RepaintBoundary(
                  child: ColoredBox(color: Color(0xFFFF2000)),
                ),
              ),
              Positioned(
                right: gap,
                bottom: gap,
                width: 112,
                height: 44,
                child: const RepaintBoundary(child: _Glass(radius: 22)),
              ),
            ],
          ),
        ),
      ),
      if (sheet)
        const Positioned(
          left: 8,
          top: 90,
          width: 244,
          height: 262,
          child: RepaintBoundary(child: _Glass(radius: 24)),
        ),
    ],
  ),
);

class const _Glass({required final double radius}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    child: LiquidGlass(
      shape: LiquidRoundedSuperellipse(radius: radius),
      child: const SizedBox.expand(),
    ),
  );
}

// The largest difference between the means of blocks of 4 x 4 pixels: lost
// fill is broad, where the rim of glass a sheet shows, drawn at the pixels
// of the sheet's copy from an image and at finer ones in the frame, is thin.
// There the two stand up to 6 levels apart on Metal and 4 on Vulkan, as in
// nested_share_switch_test.
int _largestBlockDifference(Uint8List a, Uint8List b, int width) {
  const side = 4;
  final height = a.length ~/ 4 ~/ width;
  var largest = 0;
  for (var top = 0; top + side <= height; top += side) {
    for (var left = 0; left + side <= width; left += side) {
      for (var channel = 0; channel < 3; channel++) {
        var sum = 0;
        for (var y = top; y < top + side; y++) {
          for (var x = left; x < left + side; x++) {
            final i = (y * width + x) * 4 + channel;
            sum += a[i] - b[i];
          }
        }
        largest = max(largest, (sum.abs() / (side * side)).round());
      }
    }
  }
  return largest;
}

void main() => runFilledGlassUnderClipTests(SubmittedSceneBinding());

/// Shared host/device workload: the levels a copy's fill is read from lie at
/// any side of it in a layer a clip cuts, which Metal starts and sizes of its
/// own.
void runFilledGlassUnderClipTests(SubmittedSceneCapture binding) {
  setUp(() => debugLiquidGlassReadsCopies = true);
  tearDown(() {
    GlassComposer.debugOnPlan = null;
    debugGlassPolicy = const PlanPolicy();
  });

  // A button of this size blurs nothing and mixes in the wide soft color of
  // what lies under it, from the levels beside its copy. The closer the card
  // ends under it, the more of their rows hang past the card, until Impeller
  // would cut them off. The fill was lost there, 20 levels at 8 points and 36
  // at 2 on a screen of 1 or 2 pixels a point, until the button held still
  // and read an image, which holds the fill.
  for (final dpr in [1.0, 2.0, 3.0]) {
    for (final sheet in [false, true]) {
      testWidgets('glass near the end of its clip keeps its fill in the frame '
          'at $dpr pixels a point${sheet ? ', under a sheet' : ''}', (
        tester,
      ) async {
        binding.captureView(
          tester,
          const Size(260, 360) * dpr,
          devicePixelRatio: dpr,
        );
        GlassPlan? plan;
        GlassComposer.debugOnPlan = (_, next) => plan = next;

        Future<(Uint8List, ReadSource)> drawn(
          double gap,
          ReadForce force,
        ) async {
          debugGlassPolicy = PlanPolicy(
            maxPasses: 1 << 20,
            forceSource: (_, _) => force,
          );
          await tester.pumpWidget(const SizedBox());
          final bytes = await binding.bytesOf(
            tester,
            () => tester.pumpWidget(_scene(gap, sheet: sheet)),
          );
          return (bytes, plan!.reads.first.source);
        }

        final sources = <Type>{};
        for (final gap in [30.0, 14.0, 8.0, 2.0, -12.0]) {
          final (image, _) = await drawn(gap, ReadForce.image);
          final (inFrame, source) = await drawn(gap, ReadForce.scene);
          sources.add(source.runtimeType);
          expect(
            _largestBlockDifference(image, inFrame, (260 * dpr).round()),
            lessThanOrEqualTo(sheet ? 6 : 1),
            reason: '$gap points from the edge, drawn as $source',
          );
        }
        expect(sources, {SceneRead});
      }, skip: skipProperGlassTests);
    }
  }

  testWidgets('glass whose clip leaves its levels no side reads an image '
      'while what lies under it changes', (tester) async {
    binding.captureView(tester, const Size(520, 720), devicePixelRatio: 2);
    GlassPlan? plan;
    GlassComposer.debugOnPlan = (_, next) => plan = next;
    for (final color in const [Color(0xFFFF2090), Color(0xFF103010)]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(child: ColoredBox(color: color)),
              ),
              const Positioned(
                left: 40,
                top: 40,
                width: 112,
                height: 44,
                child: RepaintBoundary(
                  child: ClipRect(child: _Glass(radius: 22)),
                ),
              ),
            ],
          ),
        ),
      );
      expect(plan!.reads.single.source, isA<ImageRead>());
    }
  }, skip: skipProperGlassTests);
}
