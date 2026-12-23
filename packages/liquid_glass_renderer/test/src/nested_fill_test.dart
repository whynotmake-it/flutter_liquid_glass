// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass over a
// copy is drawn by a runtime effect, which only Impeller draws. Without them
// the tests skip.
@Tags(['composer'])
library;

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const _regular = LiquidGlassSettings.ios27Regular();
const _lens = LiquidGlassSettings.ios27SliderThumb(lift: 1);

const _menu = Rect.fromLTWH(64, 189, 180, 140);
const _sheet = Rect.fromLTWH(8, 30, 374, 481);

Widget _glass(Rect rect, LiquidGlassSettings settings) => Positioned.fromRect(
  rect: rect,
  child: RepaintBoundary(
    child: LiquidGlassLayer(
      settings: settings,
      child: const LiquidGlass(
        shape: LiquidRoundedSuperellipse(radius: 24),
        child: SizedBox.expand(),
      ),
    ),
  ),
);

// The page is of one color on the left of the menu and another on its right,
// and what a fill mixes in depends on how much of each its copy holds.
Widget _scene(List<(Rect, LiquidGlassSettings)> glasses) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFFE8E0D0))),
      ),
      const Positioned(
        left: 0,
        top: 0,
        bottom: 0,
        width: 150,
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFF103010))),
      ),
      const Positioned(
        left: 0,
        right: 0,
        top: 270,
        height: 30,
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFFFF2090))),
      ),
      for (final (rect, settings) in glasses) _glass(rect, settings),
    ],
  ),
);

// The largest difference between the means of blocks of 4 x 4 pixels: a fill
// is broad, where a rim drawn from an image and in the frame differs in lines
// a pixel wide.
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

void main() => runNestedFillTests(SubmittedSceneBinding());

/// Shared host/device workload: Metal sizes the layers copies are drawn in
/// its own way.
void runNestedFillTests(SubmittedSceneCapture binding) {
  setUp(() => debugLiquidGlassReadsCopies = true);
  tearDown(() => GlassComposer.debugOnPlan = null);

  // Glass over a part of other glass holds only that part of what the other
  // mixes its fill from. While the glass on top moved, it showed the fill of
  // that part, and stepped to the whole one where it came to rest.
  for (final (name, glasses, most) in [
    (
      'a lens over a menu',
      [
        (_menu, _regular),
        (const Rect.fromLTWH(104, 229, 60, 40), _lens),
      ],
      3,
    ),
    (
      'a button over a menu',
      [
        (_menu, _regular),
        (const Rect.fromLTWH(84, 229, 100, 44), _regular),
      ],
      3,
    ),
    (
      'a lens over a menu over a sheet',
      [
        (_sheet, _regular),
        (_menu, _regular),
        (const Rect.fromLTWH(104, 229, 60, 40), _lens),
      ],
      3,
    ),
  ]) {
    testWidgets('$name looks at rest as it does in its first frame', (
      tester,
    ) async {
      const pixels = Size(780, 1082);
      binding.captureView(tester, pixels, devicePixelRatio: 2);
      GlassPlan? plan;
      GlassComposer.debugOnPlan = (_, next) => plan = next;
      Future<Uint8List> shot() =>
          binding.bytesOf(tester, () => tester.pumpWidget(_scene(glasses)));

      final first = await shot();
      expect(plan!.reads.last.source, isA<SceneRead>());
      for (var i = 0; i < 60; i++) {
        await tester.pumpWidget(_scene(glasses));
      }
      final atRest = await shot();
      expect(
        plan!.reads.map((read) => read.source),
        everyElement(isA<ImageRead>()),
      );
      expect(
        _largestBlockDifference(first, atRest, pixels.width.round()),
        lessThanOrEqualTo(most),
      );
    }, skip: skipProperGlassTests);
  }
}
