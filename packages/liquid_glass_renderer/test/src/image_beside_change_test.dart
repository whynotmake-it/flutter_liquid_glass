// Run with `flutter test --enable-impeller --enable-flutter-gpu`.
//
// The image of a copy holds room around what its glass reads. A change out
// there leaves the image as it was drawn, and the glass must still show what
// it shows over a copy of the frame.
@Tags(['composer'])
library;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const _view = Size(1560, 1080);
const _glass = Rect.fromLTWH(170, 100, 180, 90);

// Rows of ink under glass, and a block from [top] down the page.
Widget _scene(
  Widget glass, {
  required double top,
  required Color block,
  double left = 0,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFFE0E0E0))),
      ),
      for (var row = 0; row < 18; row++)
        Positioned(
          left: 12,
          top: 10.0 + row * 16,
          child: const RepaintBoundary(
            child: Text(
              'WWWW iiii MMMM WWWW iiii MMMM WWWW iiii MMMM WWWW',
              style: TextStyle(fontSize: 11, color: Color(0xFF111111)),
            ),
          ),
        ),
      Positioned(
        left: 0,
        top: top,
        right: 0,
        height: 100,
        child: RepaintBoundary(child: ColoredBox(color: block)),
      ),
      Positioned.fromRect(
        rect: _glass.translate(left, 0),
        child: glass,
      ),
    ],
  ),
);

Widget _blurredBy(double blur) => RawGlassLayer(
  settings: const GlassOptics.ios27Regular().copyWith(blur: blur),
  child: const RawGlass(
    shape: LiquidRoundedSuperellipse(radius: 24),
    child: SizedBox.expand(),
  ),
);

void main() {
  final binding = SubmittedSceneBinding();
  setUp(() => debugLiquidGlassReadsCopies = true);
  tearDown(() {
    GlassComposer.debugOnPlan = null;
    debugGlassPolicy = const PlanPolicy();
  });

  for (final (name, glass) in [
    ('clear glass', _blurredBy(0)),
    ('glass blurred by 3', _blurredBy(3)),
    ('glass blurred by 9', _blurredBy(9)),
    ('glass blurred by 20', _blurredBy(20)),
    (
      'glass of the iOS 27 look',
      const LiquidGlassLayer(
        child: LiquidGlass(
          shape: LiquidRoundedSuperellipse(radius: 24),
          child: SizedBox.expand(),
        ),
      ),
    ),
    (
      'a frost of 12',
      const LiquidGlassBackdropFilter(
        effect: LiquidGlassFilterEffect.frost(sigma: 12),
        child: SizedBox.expand(),
      ),
    ),
  ]) {
    testWidgets('$name over a held image shows what it shows over the scene '
        'where a change ends at what it reads', (tester) async {
      binding.captureView(tester, _view, devicePixelRatio: 3);
      GlassPlan? plan;
      GlassComposer.debugOnPlan = (_, next) => plan = next;
      var top = 300.0;

      Future<Uint8List> shown(Color block, {double left = 0}) =>
          binding.bytesOf(
            tester,
            () => tester.pumpWidget(
              _scene(glass, top: top, block: block, left: left),
            ),
          );

      const before = Color(0xFF000000);
      const after = Color(0xFFFFD000);
      await shown(before);
      top = (plan!.reads.single.footprint.bottom * 3).ceil() / 3;

      debugGlassPolicy = PlanPolicy(forceSource: (_, _) => ReadForce.image);
      await tester.pumpWidget(const SizedBox());
      await shown(before, left: 4);
      await shown(before);
      expect(plan!.reads.single.layout.room!.bottom, greaterThan(top + 5));
      final held = await shown(after);
      expect(plan!.reads.single.source, const ImageRead(held: true));

      debugGlassPolicy = PlanPolicy(forceSource: (_, _) => ReadForce.scene);
      await tester.pumpWidget(const SizedBox());
      await shown(after);
      final inFrame = await shown(after);
      expect(plan!.reads.single.source, isA<SceneRead>());
      expect(largestDifference(held, inFrame), lessThanOrEqualTo(2));
    }, skip: skipProperGlassTests);
  }
}
