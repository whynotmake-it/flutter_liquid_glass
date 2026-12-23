import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/frame_shapes.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';

Widget _scene(double scaleX, {double visibility = 1}) => Directionality(
  textDirection: TextDirection.ltr,
  child: RawGlassLayer(
    child: Center(
      child: Transform(
        transform: Matrix4.diagonal3Values(scaleX, 1, 1),
        alignment: Alignment.center,
        child: RawGlass(
          shape: const LiquidRoundedSuperellipse(radius: 20),
          appearance: GlassAppearance(
            colorModel: const GlassColorModel.direct(
              brightness: Brightness.light,
            ),
            visibility: visibility,
          ),
          child: const SizedBox(width: 80, height: 40),
        ),
      ),
    ),
  ),
);

void main() {
  group('fusedParts', () {
    const one = Rect.fromLTWH(0, 0, 100, 40);

    test('leaves a shape with none near it its own bounds', () {
      expect(fusedParts([one], 40), [one]);
      final far = one.translate(140, 0);
      expect(fusedParts([one, far], 40), [one, far]);
    });

    test('grows shapes near enough to fuse, as one part', () {
      final near = one.translate(130, 0);
      expect(fusedParts([one, near], 40), [
        one.expandToInclude(near).inflate(40 * smoothUnionDepth),
      ]);
    });

    test('joins two parts by the shape between them', () {
      final last = one.translate(260, 0);
      final between = one.translate(130, 0);
      expect(fusedParts([one, last, between], 40), [
        one.expandToInclude(last).inflate(40 * smoothUnionDepth),
      ]);
    });
  });

  testWidgets(
    'a shape collapsed by its transform idles and keeps its geometry',
    (
      tester,
    ) async {
      await tester.pumpWidget(_scene(1));
      await tester.pump();
      final layer = glassLayerOf(tester);
      expect(layer.frameState, GlassFrameState.active);
      final geometry = layer.debugGeometry;
      expect(geometry, isNotNull);

      await tester.pumpWidget(_scene(0));
      await tester.pump();
      expect(layer.frameShapes.geometries, hasLength(1));
      expect(layer.frameShapes.drawn, isEmpty);
      expect(layer.frameState, GlassFrameState.idle);
      expect(layer.debugGeometry, same(geometry));

      await tester.pumpWidget(_scene(1));
      await tester.pump();
      expect(layer.frameState, GlassFrameState.active);
    },
    skip: skipProperGlassTests,
  );

  testWidgets('a hidden shape and a collapsed one count alike', (
    tester,
  ) async {
    for (final scene in [_scene(1, visibility: 0), _scene(0)]) {
      await tester.pumpWidget(scene);
      await tester.pump();
      final frame = glassLayerOf(tester).frameShapes;
      expect(frame.drawn, isEmpty);
      expect(frame.wornShortSide, blurFitShortSides.largest);
      expect(frame.state(encodesGeometry: true), GlassFrameState.idle);
      expect(frame.state(encodesGeometry: false), GlassFrameState.empty);
    }
  });
}
