// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass over a
// copy is drawn by a runtime effect, which only Impeller draws. Without them
// the tests skip.
@Tags(['composer'])
library;

import 'package:flutter/foundation.dart';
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

const _sheet = Rect.fromLTRB(8, 40, 252, 352);
const _menu = Rect.fromLTRB(40, 160, 220, 260);
const _lens = Rect.fromLTRB(100, 180, 150, 210);
const _tip = Rect.fromLTRB(90, 190, 240, 300);

Widget _glass(Rect rect, double frost) => Positioned.fill(
  child: RepaintBoundary(
    child: RawGlassLayer(
      settings: const GlassOptics.ios27Regular().copyWith(blur: frost),
      child: Stack(
        children: [
          Positioned.fromRect(
            rect: rect,
            child: const RawGlass(
              shape: LiquidRoundedSuperellipse(radius: 24),
              child: SizedBox.expand(),
            ),
          ),
        ],
      ),
    ),
  ),
);

Widget _scene(List<(Rect, double)> glasses) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1E3A8A), Color(0xFFF59E0B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        ),
      ),
      for (final (rect, frost) in glasses) _glass(rect, frost),
    ],
  ),
);

// [glasses] with each read drawn from what [force] gives it, or from the
// backdrop where it is null.
Future<Uint8List> _shot(
  WidgetTester tester,
  SubmittedSceneCapture binding,
  List<(Rect, double)> glasses,
  ReadForce Function(GlassRead read)? force,
) async {
  debugLiquidGlassReadsCopies = force != null;
  debugGlassPolicy = const PlanPolicy().copyWith(
    maxPasses: 1 << 20,
    forceSource: (read, _) => force?.call(read),
  );
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(_scene(glasses));
  return binding.bytesOf(tester, () => tester.pumpWidget(_scene(glasses)));
}

void main() => runNestedDeepTests(SubmittedSceneBinding());

/// Shared host/device workload: Metal sizes the layers copies are drawn in
/// its own way.
void runNestedDeepTests(SubmittedSceneCapture binding) {
  tearDown(() {
    GlassComposer.debugOnPlan = null;
    debugGlassPolicy = const PlanPolicy();
  });

  // Each glass under the next: the blurs from the bottom up. A slider's lens
  // in a menu over a sheet showed the sheet without its backdrop, 164 levels
  // off, until the menu held still and read an image.
  for (final (name, glasses) in [
    (
      'a sheet, a menu and a lens',
      [(_sheet, 20.0), (_menu, 12.0), (_lens, 0.0)],
    ),
    (
      'clear glass over clear glass',
      [(_sheet, 0.0), (_menu, 0.0), (_lens, 0.0)],
    ),
    ('coarser copies upwards', [(_sheet, 2.0), (_menu, 12.0), (_lens, 20.0)]),
    (
      'a fine copy between coarse ones',
      [(_sheet, 12.0), (_menu, 2.0), (_lens, 20.0)],
    ),
    ('finer copies upwards', [(_sheet, 20.0), (_menu, 4.0), (_lens, 2.0)]),
    ('wider glass upwards', [(_lens, 2.0), (_menu, 12.0), (_sheet, 20.0)]),
    (
      'four deep',
      [(_sheet, 20.0), (_menu, 12.0), (_lens, 0.0), (_tip, 12.0)],
    ),
  ]) {
    testWidgets('$name look the same in the frame, from images and from the '
        'backdrop', (tester) async {
      binding.captureView(tester, const Size(780, 1082), devicePixelRatio: 3);
      GlassPlan? plan;
      GlassComposer.debugOnPlan = (_, next) => plan = next;

      final backdrop = await _shot(tester, binding, glasses, null);
      final image = await _shot(
        tester,
        binding,
        glasses,
        (_) => ReadForce.image,
      );
      final inFrame = await _shot(
        tester,
        binding,
        glasses,
        (_) => ReadForce.scene,
      );
      expect(plan!.reads.map((read) => read.nesting), contains(2));
      expect(
        plan!.reads.map((read) => read.source),
        everyElement(isA<SceneRead>()),
      );
      for (final read in plan!.reads) {
        expect(
          read.layout.share,
          read.askedShare,
          reason:
              'the copy of the glass ${read.nesting} deep is as coarse as '
              'the glass asks, whatever it holds',
        );
      }
      expect(largestDifference(inFrame, image), lessThanOrEqualTo(4));
      expect(largestDifference(inFrame, backdrop), lessThanOrEqualTo(6));
    }, skip: skipProperGlassTests);
  }

  // A glass that holds still is an image while the glass over it moves in the
  // frame, so every mix of the two is a frame an app shows.
  for (var images = 1; images < 7; images++) {
    final fromImages = [
      for (var depth = 0; depth < 3; depth++)
        if (images & (1 << depth) != 0) depth,
    ];
    testWidgets('three deep look the same with $fromImages from images', (
      tester,
    ) async {
      binding.captureView(tester, const Size(780, 1082), devicePixelRatio: 3);
      const glasses = [(_sheet, 20.0), (_menu, 12.0), (_lens, 0.0)];
      final backdrop = await _shot(tester, binding, glasses, null);
      final mixed = await _shot(
        tester,
        binding,
        glasses,
        (read) => fromImages.contains(read.nesting)
            ? ReadForce.image
            : ReadForce.scene,
      );
      expect(largestDifference(mixed, backdrop), lessThanOrEqualTo(6));
    }, skip: skipProperGlassTests);
  }
}
