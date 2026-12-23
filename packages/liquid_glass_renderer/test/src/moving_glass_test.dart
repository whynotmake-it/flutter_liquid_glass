@Tags(['composer'])
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const double _dpr = 2.625;
const Size _view = Size(400, 280);
const double _lens = 130;

// Rows of dark strokes on white, like a page of text, painted anew each
// frame as a page with live content is.
class _Page extends CustomPainter {
  const _Page(this.frame);

  final int frame;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final ink = Paint()..color = const Color(0xFF000000);
    var seed = 7;
    int next(int range) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      return (seed >> 8) % range;
    }

    for (var line = 18.0; line < size.height; line += 30) {
      var x = 18.0;
      while (x < size.width - 18) {
        final glyph = 9.0 + next(6);
        final stroke = 1.5 + next(3) * 0.5;
        canvas
          ..drawRect(Rect.fromLTWH(x + 1, line + 4 + next(4), stroke, 14), ink)
          ..drawRect(Rect.fromLTWH(x + 1, line + 16, glyph - 2, 2), ink);
        x += glyph + (next(5) == 0 ? 7 : 0);
      }
    }
  }

  @override
  bool shouldRepaint(_Page oldDelegate) => frame != oldDelegate.frame;
}

Widget _scene(int frame, Offset at) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      Positioned.fill(
        child: RepaintBoundary(child: CustomPaint(painter: _Page(frame))),
      ),
      Positioned.fill(
        child: RawGlassLayer(
          settings: const GlassOptics.ios27Clear(sliderPosition: 0.92),
          child: Stack(
            children: [
              Positioned(
                left: at.dx,
                top: at.dy,
                width: _lens,
                height: _lens,
                child: const RawGlass(
                  shape: LiquidOval(),
                  appearance: GlassAppearance(
                    colorModel: Ios27ClearLook(
                      brightness: Brightness.light,
                    ),
                  ),
                  child: SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  ),
);

void main() {
  final binding = SubmittedSceneBinding()
    ..captureWidth = (_view.width * _dpr).round()
    ..captureHeight = (_view.height * _dpr).round();

  // Glass carried down and across a page that holds still shows the same
  // page in its middle, where it bends nothing, wherever it lies: the levels
  // average the page on cells of the screen, and an image Impeller blurs
  // lies on the screen's grid of the blur's cells. What a copy that moves
  // with its glass still changes is how a value rounds to the target's
  // levels: a pixel moves by one level at most. Counted from the copy's
  // corner, the levels moved pixels in the middle of the glass by up to 3
  // levels a step, by 2 or more in about a thousand of them over the walk,
  // and Impeller's blur its blocks of 16 pixels by 2.9 on average.
  for (final levels in [true, false]) {
    testWidgets(
      levels
          ? 'glass carried over a still page keeps its levels still'
          : "glass carried over a still page keeps Impeller's blur still",
      (tester) async {
        await tester.runAsync(precacheLiquidGlass);
        final copies = debugLiquidGlassReadsCopies;
        debugLiquidGlassReadsCopies = true;
        if (!levels) debugGlassPolicy = const PlanPolicy(shaderBlurs: false);
        addTearDown(() {
          debugLiquidGlassReadsCopies = copies;
        });
        useView(tester, _view * _dpr, pixelRatio: _dpr);
        GlassPlan? plan;
        GlassComposer.debugOnPlan = (_, next) => plan = next;
        addTearDown(() => GlassComposer.debugOnPlan = null);

        var frames = 0;
        Future<RgbaImage> frame(Offset at) async {
          await tester.pumpWidget(_scene(frames++, at));
          return binding.nextFramePixels(tester);
        }

        // The most a pixel within 48 of the middle of the glass moves from
        // [last] to [next].
        int mostMovedOf(RgbaImage last, RgbaImage next, Offset at) {
          final middleX = ((at.dx + _lens / 2) * _dpr).round();
          final middleY = ((at.dy + _lens / 2) * _dpr).round();
          var most = 0;
          for (var y = middleY - 48; y < middleY + 48; y++) {
            for (var x = middleX - 48; x < middleX + 48; x++) {
              final moved = next.rgbaAt(x, y).g - last.rgbaAt(x, y).g;
              most = math.max(most, moved.abs());
            }
          }
          return most;
        }

        var at = const Offset(120, 60);
        const step = Offset(0.4, 0.4);
        await frame(at);
        var last = await frame(at += step);
        final placed = <Rect>{};
        var mostMoved = 0;
        const steps = 24;
        for (var i = 0; i < steps; i++) {
          final next = await frame(at += step);
          final read = plan!.reads.singleWhere(
            (read) => read.glassMembers.isNotEmpty,
          );
          if (levels) {
            expect(read.source, isA<SceneRead>());
            expect(read.layout.levels, isNotNull);
            placed.add(read.layout.layer.rect);
          } else {
            expect(read.source, isA<ImageRead>());
            expect(read.layout.filter, isNotNull);
            placed.add(read.layout.imageBox!.rect);
          }
          mostMoved = math.max(mostMoved, mostMovedOf(last, next, at));
          last = next;
        }
        expect(placed.length, greaterThan(3), reason: 'the copy moved');
        expect(mostMoved, lessThanOrEqualTo(1));
      },
      skip: skipProperGlassTests,
    );
  }
}
