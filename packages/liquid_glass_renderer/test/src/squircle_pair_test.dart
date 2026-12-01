import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/rounded_superellipse_parameters.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'gpu_test_helpers.dart';
import 'shared.dart';

const _key = ValueKey('pair');
const _size = Size(200, 120);
const _top = 16.0;
const _bottom = 40.0;

Widget _scene({required bool glass}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: RepaintBoundary(
      key: _key,
      child: SizedBox(
        width: 260,
        height: 180,
        child: Stack(
          children: [
            // Stripes, so the glass's bevel visibly moves the backdrop near
            // its rim.
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1E3A8A), Color(0xFFF8FAFC)],
                    stops: [0.5, 0.5],
                    tileMode: TileMode.repeated,
                    end: Alignment(-0.9, -1),
                  ),
                ),
              ),
            ),
            if (glass)
              const Positioned(
                left: 30,
                top: 30,
                child: RawGlassLayer(
                  settings: GlassOptics(
                    blur: 4,
                  ),
                  child: RawGlass(
                    shape: LiquidRoundedSuperellipse.vertical(
                      top: _top,
                      bottom: _bottom,
                    ),
                    child: SizedBox(width: 200, height: 120),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  ),
);

Future<Uint8List> _render(WidgetTester tester, {required bool glass}) async {
  tester.view
    ..physicalSize = const Size(260, 180)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // The test config precaches the glass, so it is real from the first frame.
  await tester.pumpWidget(_scene(glass: glass));
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_key),
  );
  final image = (await tester.runAsync(boundary.toImage))!;
  final bytes = (await tester.runAsync(image.toByteData))!;
  image.dispose();
  return bytes.buffer.asUint8List();
}

void main() {
  testWidgets('a squircle pair draws its top and bottom radii', (
    tester,
  ) async {
    // flutter_tester renders only a process's first backdrop filter
    // reliably, so the glass renders first; the reference has none.
    final withGlass = await _render(tester, glass: true);
    final backdrop = await _render(tester, glass: false);
    final rect = const Offset(30, 30) & _size;
    final pair = const LiquidRoundedSuperellipse.vertical(
      top: _top,
      bottom: _bottom,
    ).getOuterPath(rect);
    final uniform = const LiquidRoundedSuperellipse(
      radius: _top,
    ).getOuterPath(rect);

    bool changed(int x, int y) {
      final i = (y * 260 + x) * 4;
      for (var c = 0; c < 3; c++) {
        if ((withGlass[i + c] - backdrop[i + c]).abs() > 6) return true;
      }
      return false;
    }

    const around = [Offset(1.5, 1.5), Offset(-1.5, 1.5), Offset(1.5, -1.5)];
    bool clearlyIn(Path path, Offset p) =>
        around.every((d) => path.contains(p + d) && path.contains(p - d));
    bool clearlyOut(Path path, Offset p) =>
        around.every((d) => !path.contains(p + d) && !path.contains(p - d));

    // The bottom corners' band between the top-radius and bottom-radius
    // corners: glass there means the bottom was drawn with the top radius.
    var band = 0;
    var bandChanged = 0;
    var glass = 0;
    for (var y = 90; y < 150; y++) {
      for (var x = 30; x < 230; x++) {
        final p = Offset(x + 0.5, y + 0.5);
        if (clearlyOut(pair, p) && clearlyIn(uniform, p)) {
          band++;
          if (changed(x, y)) bandChanged++;
        }
        if (changed(x, y)) glass++;
      }
    }
    expect(glass, greaterThan(2000), reason: 'the glass draws');
    expect(band, greaterThan(100));
    expect(bandChanged, 0);
  }, skip: skipProperGlassTests);

  test('a pair is a squircle with different bottom corners', () {
    const pair = LiquidRoundedSuperellipse.vertical(top: 16, bottom: 40);
    expect(pair.bottomCornerRadius, 40);
    expect(pair.isPair, isTrue);
    expect(pair.rawType, RawShapeType.squirclePair);
    expect(
      pair.scale(0.5),
      const LiquidRoundedSuperellipse.vertical(top: 8, bottom: 20),
    );
    expect(const LiquidRoundedSuperellipse(radius: 16).isPair, isFalse);
    expect(
      const LiquidRoundedSuperellipse.vertical(top: 16, bottom: 16),
      const LiquidRoundedSuperellipse(radius: 16),
    );
  });

  test('radii that overflow a side scale down together, as Impeller does', () {
    // Two 80 pt top corners need 160 pt of a 100 pt side: every radius
    // takes 100 / 160, so the bottom corners draw at 12.5, not 20.
    final pair = roundedSuperellipsePairParameters(
      const Size(100, 300),
      80,
      20,
    );
    expect(
      pair.top.floats,
      roundedSuperellipseParameters(const Size(100, 480), 50).floats,
    );
    expect(pair.bottomRadius, 12.5);
  });

  test('a pair draws the radii dart:ui scales them to', () {
    for (final (top, bottom) in [(38.0, 54.0), (10.0, 45.0)]) {
      const size = Size(100, 60);
      final drawn = LiquidRoundedSuperellipse.vertical(
        top: top,
        bottom: bottom,
      ).borderRadius.toRSuperellipse(Offset.zero & size).scaleRadii();
      final pair = roundedSuperellipsePairParameters(size, top, bottom);
      expect(pair.topRadius, drawn.tlRadiusX, reason: '$top/$bottom');
      expect(pair.bottomRadius, drawn.blRadiusX, reason: '$top/$bottom');
    }
  });

  testWidgets('a pair has no step in its depth at the split line', (
    tester,
  ) async {
    // 60 tall with radii 16 and 40: the top half is about 17 tall, thinner
    // than the bevel, so a step at the line would show in the refraction.
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RawGlassLayer(
            settings: GlassOptics.ios27Regular(),
            // A second shape, so the layer's geometry is an atlas to read.
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 240,
                  height: 60,
                  child: RawGlass(
                    shape: LiquidRoundedSuperellipse.vertical(
                      top: 16,
                      bottom: 40,
                    ),
                    child: SizedBox.expand(),
                  ),
                ),
                SizedBox(width: 40),
                SizedBox.square(
                  dimension: 20,
                  child: RawGlass(
                    shape: LiquidOval(),
                    child: SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final layer = tester.allRenderObjects
        .whereType<RenderLiquidGlassLayer>()
        .toSet()
        .single;
    final image = layer.debugPageImage!;
    final atlas = (await tester.runAsync(
      () => AtlasTexels.read(image, layer.debugAtlasPlace),
    ))!;
    final size = layer.debugBufferBounds.size * layer.devicePixelRatio;
    // The middle of the pair, 120 from the left of the 300 the row spans.
    final x = (size.width / 2 - 30 * layer.devicePixelRatio).round();
    double depth(int y) => atlas.inwardAt(x, y);
    bool ring(int y) => depth(y) > 0 && depth(y) < kDeepInward;
    var steepest = 0.0;
    var checked = 0;
    for (var y = 0; y + 1 < size.height.round(); y++) {
      if (!ring(y) || !ring(y + 1)) continue;
      steepest = max(steepest, (depth(y + 1) - depth(y)).abs());
      checked++;
    }
    expect(checked, greaterThan(20));
    // The depth moves at most one pixel per pixel.
    expect(steepest, lessThan(1.01));
  }, skip: skipProperGlassTests);
}
