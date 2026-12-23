// A popover grows its glass from a scale of 0.01 by a transform over the
// whole layer. Glass under that transform reads the backdrop where it lies
// on the screen at every scale, and a frame of the motion draws what the
// same scale draws at rest.
@Tags(['macos_pixels'])
library;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';

const _key = ValueKey('scene');
const _view = Size(400, 300);

Widget _scene(ValueNotifier<double> scale, {required bool fake}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: _key,
        child: Stack(
          children: [
            const Positioned.fill(
              child: RepaintBoundary(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFFF2020), Color(0xFF2040FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: ValueListenableBuilder<double>(
                valueListenable: scale,
                builder: (_, value, child) =>
                    Transform.scale(scale: value, child: child),
                child: RawGlassLayer(
                  settings: settingsWithoutLighting,
                  defaultAppearance: appearanceWithoutLighting,
                  fake: fake,
                  child: const Center(
                    child: RawGlass(
                      shape: LiquidRoundedSuperellipse(radius: 30),
                      child: SizedBox(width: 240, height: 160),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

Future<Uint8List> _pixels(WidgetTester tester) =>
    boundaryPixels(tester, find.byKey(_key));

// The mean difference of [a] from [b] in each colour channel over the square
// of [half] pixels about the middle of the view.
List<double> _middleShift(Uint8List a, Uint8List b, {required int half}) {
  final cx = _view.width ~/ 2;
  final cy = _view.height ~/ 2;
  final sums = [0.0, 0.0, 0.0];
  var count = 0;
  for (var y = cy - half; y <= cy + half; y++) {
    for (var x = cx - half; x <= cx + half; x++) {
      final i = (y * _view.width.toInt() + x) * 4;
      for (var c = 0; c < 3; c++) {
        sums[c] += a[i + c] - b[i + c];
      }
      count++;
    }
  }
  return [for (final sum in sums) sum / count];
}

void main() {
  for (final copies in [false, true]) {
    for (final fake in [false, true]) {
      final how =
          '${fake ? 'fake' : 'full'} glass '
          '${copies ? 'over copies' : 'over its backdrop'}';
      testWidgets('$how under a growing scale reads the backdrop where it '
          'lies, and draws each frame as the same scale at rest', (
        tester,
      ) async {
        debugLiquidGlassReadsCopies = copies;
        addTearDown(() => debugLiquidGlassReadsCopies = false);
        useView(tester, _view);
        final scale = ValueNotifier<double>(1);
        addTearDown(scale.dispose);

        await tester.pumpWidget(_scene(scale, fake: fake));
        await tester.pump();
        final whole = await _pixels(tester);

        const steps = [0.01, 0.2, 0.5, 0.75, 1.25, 1.0];
        final moving = <double, Uint8List>{};
        scale.value = steps.first;
        await tester.pump();
        await tester.pump();
        for (final step in steps) {
          scale.value = step;
          await tester.pump();
          moving[step] = await _pixels(tester);
        }

        for (final step in steps) {
          final rest = ValueNotifier<double>(step);
          addTearDown(rest.dispose);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(_scene(rest, fake: fake));
          await tester.pump();
          final still = await _pixels(tester);
          expect(
            largestDifference(moving[step]!, still),
            lessThanOrEqualTo(1),
            reason: 'scale $step moving against at rest',
          );
          // Pixel by pixel, glass over copies rounds apart from scale 1 by
          // up to 3 levels here, with no sign; a read of the backdrop a few
          // pixels off moves the mean along the gradient.
          if (step >= 0.2) {
            expect(
              _middleShift(moving[step]!, whole, half: 12),
              everyElement(inInclusiveRange(-0.5, 0.5)),
              reason: 'the middle at scale $step against scale 1',
            );
          }
        }
      }, skip: skipProperGlassTests);
    }
  }
}
