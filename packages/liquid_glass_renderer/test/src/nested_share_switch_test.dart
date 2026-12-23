// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass over a
// copy is drawn by a runtime effect, which only Impeller draws. Without them
// the drawing test returns early.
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

// 1082 device rows, as in nested_level_bound_test.
const _physicalSize = Size(780, 1082);

// Paints the same square each time [repaint] ticks.
class _Same extends CustomPainter {
  _Same(Listenable repaint) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFF22C55E),
  );

  @override
  bool shouldRepaint(_Same oldDelegate) => false;
}

Widget _repainted(Rect rect, Listenable repaint) => Positioned.fromRect(
  rect: rect,
  child: RepaintBoundary(child: CustomPaint(painter: _Same(repaint))),
);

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

Widget _scene(
  double top, {
  required Listenable underSheet,
  required Listenable underBar,
}) => Directionality(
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
      for (var row = 0; row < 13; row++)
        Positioned(
          left: 12,
          top: 10.0 + row * 28,
          child: const Text(
            'WWWW iiii MMMM',
            style: TextStyle(fontSize: 18, color: Color(0xFFFFFFFF)),
          ),
        ),
      _repainted(const Rect.fromLTRB(200, 160, 230, 190), underSheet),
      _repainted(Rect.fromLTRB(200, top + 20, 230, top + 40), underBar),
      _glass(Rect.fromLTRB(0, top, 260, top + 70), 2),
      _glass(const Rect.fromLTRB(8, 150, 252, 352), 20),
    ],
  ),
);

void main() => runNestedShareSwitchTests(SubmittedSceneBinding());

/// Shared host/device workload: the bar is drawn at its own pixels and
/// halved into the sheet's copy, which Metal draws as well as Vulkan.
void runNestedShareSwitchTests(SubmittedSceneCapture binding) {
  setUp(() => debugLiquidGlassReadsCopies = true);
  tearDown(() {
    GlassComposer.debugOnPlan = null;
    debugGlassPolicy = const PlanPolicy();
  });

  // A bar of glass that blurs by 2 points reads a copy of 2 x 2 device
  // pixels a pixel, and a sheet over it that blurs by 20 a copy of 4 x 4
  // that holds the bar. Each frame something under the sheet paints again,
  // the same, so the sheet reads the scene. The bar holds still until it
  // reads an image, then something under it paints again, the same, and the
  // bar reads the scene until it holds still again: nothing on the screen
  // changes. NEAR: the sheet shows the bar from its image shaded once a
  // pixel of the sheet's copy, and from the scene shaded at the bar's own
  // pixels and halved. The sheet's copy ends at the screen's bottom, and
  // its levels repeat its last rows, where the two part at the bar's rim:
  // 6 levels apart at most, in blue at the sheet's bottom edge, and 2 on a
  // screen that reaches past the sheet's blur.
  testWidgets('glass nested in a coarser copy looks the same in it whether '
      'it reads an image or the scene', (tester) async {
    binding.captureView(tester, _physicalSize, devicePixelRatio: 3);
    GlassPlan? plan;
    GlassComposer.debugOnPlan = (_, next) => plan = next;
    final underSheet = ValueNotifier(0);
    final underBar = ValueNotifier(0);
    addTearDown(underSheet.dispose);
    addTearDown(underBar.dispose);

    GlassRead barOf(GlassPlan plan) =>
        plan.reads.singleWhere((read) => read.nested.isNotEmpty).nested.single;

    Future<Uint8List> until(
      double top,
      bool Function(GlassRead bar) done,
      String what,
    ) async {
      for (var frame = 0; frame < 600; frame++) {
        underSheet.value++;
        final bytes = await binding.bytesOf(
          tester,
          () => tester.pumpWidget(
            _scene(top, underSheet: underSheet, underBar: underBar),
          ),
        );
        final sheet = plan!.reads.singleWhere(
          (read) => read.nested.isNotEmpty,
        );
        expect(sheet.source, isA<SceneRead>());
        if (done(barOf(plan!))) return bytes;
      }
      fail('the bar never $what');
    }

    final aligned = <int>{};
    for (final top in <double>[280, 280 + 1 / 3, 280 + 2 / 3, 281]) {
      await tester.pumpWidget(const SizedBox());
      final still = await until(
        top,
        (bar) => bar.source is ImageRead,
        'read an image',
      );
      final bar = barOf(plan!);
      expect(bar.layout.share, 2);
      final sheet = plan!.reads.singleWhere((read) => read.nested.isNotEmpty);
      expect(sheet.layout.share, 4);
      aligned.add(bar.layout.copyBox.top.round() % 4);
      underBar.value++;
      final moved = await until(
        top,
        (bar) => bar.source is SceneRead,
        'read the scene',
      );
      expect(
        largestDifference(still, moved),
        lessThanOrEqualTo(6),
        reason: 'image to scene, bar at $top',
      );
      final settled = await until(
        top,
        (bar) => bar.source is ImageRead,
        'read an image again',
      );
      expect(
        largestDifference(moved, settled),
        lessThanOrEqualTo(6),
        reason: 'scene to image, bar at $top',
      );
    }
    expect(aligned, {0, 2});
  }, skip: skipProperGlassTests);
}
