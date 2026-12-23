@Tags(['composer'])
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import '../shared.dart';

const Size _view = Size(320, 240);
const Rect _glass = Rect.fromLTWH(60, 60, 200, 100);
const Key _key = ValueKey('glow page');

class _Page extends CustomPainter {
  const _Page();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final ink = Paint()..color = const Color(0xFF203040);
    for (var y = 12.0; y < size.height; y += 24) {
      for (var x = 12.0; x < size.width; x += 18) {
        canvas.drawRect(Rect.fromLTWH(x, y, 9, 12), ink);
      }
    }
  }

  @override
  bool shouldRepaint(_Page oldDelegate) => false;
}

LiquidGlassShapeFrame _lit(Offset center) => LiquidGlassShapeFrame(
  shape: const LiquidRoundedSuperellipse(radius: 24),
  glow: LiquidGlassGlow(center: center, sigma: 20, gain: 0.5, wash: 0.1),
);

Widget _scene(ValueListenable<LiquidGlassShapeFrame> frame) => Directionality(
  textDirection: TextDirection.ltr,
  child: RepaintBoundary(
    key: _key,
    child: Stack(
      children: [
        const Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: _Page())),
        ),
        Positioned.fill(
          child: RawGlassLayer(
            settings: const GlassOptics.ios27Regular(),
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: _glass,
                  child: RawGlass.live(
                    frame: frame,
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  ),
);

void main() {
  testWidgets(
    'a glow moving over still glass keeps the plan and lights where it is',
    (tester) async {
      final copies = debugLiquidGlassReadsCopies;
      debugLiquidGlassReadsCopies = true;
      addTearDown(() => debugLiquidGlassReadsCopies = copies);
      useView(tester, _view);
      final plans = <GlassPlan>[];
      GlassComposer.debugOnPlan = (_, plan) => plans.add(plan);
      addTearDown(() => GlassComposer.debugOnPlan = null);

      final frame = ValueNotifier(_lit(const Offset(40, 50)));
      addTearDown(frame.dispose);
      await tester.pumpWidget(_scene(frame));
      for (var i = 0; i < 8; i++) {
        tester.binding.scheduleFrame();
        await tester.pump();
      }
      final settled = plans.length;

      for (final x in [60.0, 80.0, 100.0, 120.0]) {
        frame.value = _lit(Offset(x, 50));
        await tester.pump();
      }
      expect(plans.length, settled + 4);
      for (final plan in plans.skip(settled)) {
        expect(identical(plan.reads, plans[settled - 1].reads), isTrue);
      }

      final kept = await boundaryPixels(tester, find.byKey(_key));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_scene(frame));
      for (var i = 0; i < 8; i++) {
        tester.binding.scheduleFrame();
        await tester.pump();
      }
      final compiled = await boundaryPixels(tester, find.byKey(_key));
      expect(kept, compiled);
    },
    skip: skipProperGlassTests,
  );
}
