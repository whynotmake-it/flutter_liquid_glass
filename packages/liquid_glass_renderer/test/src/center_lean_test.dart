@Tags(['macos_pixels'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/geometry_kind.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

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
  return tester.allRenderObjects
          .whereType<RenderLiquidGlassLayer>()
          .toSet()
          .single
          .debugPageImage !=
      null;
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
    const regular = GlassOptics.ios27Regular();
    expect(await _leans(tester, regular, const Size(200, 65)), isTrue);
    expect(await _leans(tester, regular, const Size(65, 300)), isTrue);
    expect(await _leans(tester, regular, const Size(200, 64)), isFalse);
    expect(await _leans(tester, regular, const Size(300, 44)), isFalse);
  });

  testWidgets('clear glass keeps the normals of its edge', (tester) async {
    const clear = GlassOptics.ios27Clear();
    expect(await _leans(tester, clear, const Size(200, 120)), isFalse);
  });
}
