@Tags(['macos_pixels'])
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/geometry_kind.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'gpu_test_helpers.dart';
import 'shared.dart';

Widget _scene(GlassOptics settings, Size size) => Directionality(
  textDirection: TextDirection.ltr,
  child: Align(
    alignment: Alignment.topLeft,
    child: RawGlassLayer(
      settings: settings,
      child: RawGlass(
        shape: const LiquidRoundedSuperellipse(radius: 24),
        child: SizedBox.fromSize(size: size),
      ),
    ),
  ),
);

// Whether the one shape of the scene was drawn into an atlas, which is how
// glass whose normals lean is drawn.
Future<bool> _leans(
  WidgetTester tester,
  GlassOptics settings,
  Size size,
) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(_scene(settings, size));
  return glassLayerOf(tester).debugPageImage != null;
}

// How far the directions the atlas holds just inside the middle of the long
// edge turn along it, at a quarter and at three quarters of its length: 0
// where they are the edge's normals, apart where they lean to the center.
Future<(double, double)> _alongEdge(WidgetTester tester) async {
  final layer = glassLayerOf(tester);
  final atlas = (await tester.runAsync(
    () => AtlasTexels.read(layer.debugPageImage!, layer.debugAtlasPlace),
  ))!;
  final bounds = layer.debugBufferBounds;
  final width = bounds.width.round();
  final height = bounds.height.round();
  final wide = width >= height;
  (int, int) at(int along, int across) =>
      wide ? (along, across) : (across, along);
  final length = wide ? width : height;
  var depth = 0;
  while (depth < length) {
    final (x, y) = at(length ~/ 2, depth);
    if (atlas.inwardAt(x, y) >= 4) break;
    depth++;
  }
  double turn(int along) {
    final (x, y) = at(along, depth);
    final (_, nx, ny, _) = atlas.pixel(x, y);
    return (wide ? nx : ny) / math.sqrt(nx * nx + ny * ny);
  }

  return (turn(length ~/ 4), turn(length * 3 ~/ 4));
}

void main() {
  test('one shape that leans is drawn from an atlas', () {
    expect(geometryKindOf(const [ShapeCensus.one]), isA<ComputedShape>());
    expect(
      geometryKindOf(const [ShapeCensus(shapes: 1, leans: true)]),
      isA<OwnAtlas>(),
    );
  });

  testWidgets('regular glass more than 64 across leans to its center', (
    tester,
  ) async {
    // One buffer pixel a point, so the atlas is read in the layer's points.
    useView(tester, const Size(800, 600));
    const regular = GlassOptics.ios27Regular();
    for (final size in [const Size(200, 65), const Size(65, 300)]) {
      expect(await _leans(tester, regular, size), isTrue);
      final (first, last) = await _alongEdge(tester);
      expect(first.abs(), greaterThan(0.05), reason: '$size: $first, $last');
      expect(last, closeTo(-first, 0.05), reason: '$size: $first, $last');
    }
    expect(await _leans(tester, regular, const Size(200, 64)), isFalse);
    expect(await _leans(tester, regular, const Size(300, 44)), isFalse);
  });

  testWidgets('clear glass keeps the normals of its edge', (tester) async {
    const clear = GlassOptics.ios27Clear();
    expect(await _leans(tester, clear, const Size(200, 120)), isFalse);
  });
}
