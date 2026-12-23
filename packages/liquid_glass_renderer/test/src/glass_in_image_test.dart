import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_programs.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';

import 'shared.dart';

const _view = Size(300, 200);
const _boundary = Key('boundary');

Widget _page({required double height, List<Widget> glass = const []}) => Stack(
  children: [
    for (var row = 0; row * 20 < height; row++)
      Positioned(
        left: 0,
        right: 0,
        top: row * 20,
        height: 20,
        child: ColoredBox(
          color: row.isEven ? const Color(0xFF204080) : const Color(0xFFF0C040),
        ),
      ),
    ...glass,
  ],
);

void main() {
  group('a page drawn as a SnapshotWidget', () {
    Widget snapshot(
      SnapshotController controller, {
      required List<Widget> glass,
    }) => Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: _boundary,
        child: Padding(
          padding: const EdgeInsets.only(left: 30, top: 10),
          child: SnapshotWidget(
            controller: controller,
            mode: SnapshotMode.permissive,
            child: _page(height: _view.height, glass: glass),
          ),
        ),
      ),
    );

    testWidgets('holds its glass', (tester) async {
      useView(tester, _view * 2, pixelRatio: 2);
      final controller = SnapshotController(allowSnapshotting: true);
      addTearDown(controller.dispose);
      final glass = [glassButton(40, 30), glassButton(80, 60)];
      Future<List<int>> drawn({required bool asImage}) async {
        controller.allowSnapshotting = asImage;
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(snapshot(controller, glass: glass));
        return boundaryPixels(tester, find.byKey(_boundary), pixelRatio: 2);
      }

      expect(
        largestDifference(
          await drawn(asImage: true),
          await drawn(asImage: false),
        ),
        lessThanOrEqualTo(2),
      );
    }, skip: skipProperGlassTests);

    testWidgets("draws an app's shader filter where it lies in it", (
      tester,
    ) async {
      useView(tester, _view * 2, pixelRatio: 2);
      final controller = SnapshotController(allowSnapshotting: true);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        snapshot(
          controller,
          glass: [
            Positioned(
              left: 40,
              top: 30,
              width: 80,
              height: 40,
              child: LiquidGlassBackdropFilter(
                effect: LiquidGlassFilterEffect.shader(
                  GlassShaderPrograms.cached(ShaderProgram.backdropFrost.key)!,
                  reach: 6,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.allRenderObjects
            .whereType<LiquidGlassBackdropFilterHost>()
            .toSet()
            .single
            .backdropFilterLayer!
            .shaderRect,
        const Rect.fromLTWH(80, 60, 160, 80),
      );
    }, skip: skipProperGlassTests);
  });

  testWidgets('an image of a page longer than the screen holds the glass past '
      'its edge', (tester) async {
    Future<List<int>> imageOn(double height) async {
      useView(tester, Size(300, height));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ListView(
            children: [
              RepaintBoundary(
                key: _boundary,
                child: SizedBox(
                  height: 600,
                  child: _page(height: 600, glass: [glassButton(140, 453)]),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      return boundaryPixels(tester, find.byKey(_boundary));
    }

    expect(
      largestDifference(await imageOn(200), await imageOn(600)),
      lessThanOrEqualTo(2),
    );
  }, skip: skipProperGlassTests);
}
