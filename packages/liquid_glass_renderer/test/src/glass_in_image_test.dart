import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/composer_install.dart';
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
  setUp(() => debugLiquidGlassReadsCopies = true);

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

    for (final composer in [true, false]) {
      final how = composer ? 'with the composer' : 'without the composer';

      testWidgets(
        'holds its glass, $how',
        (tester) async {
          if (!composer) {
            debugUninstallGlassComposer();
            addTearDown(installLiquidGlassComposer);
          }
          useView(tester, _view * 2, pixelRatio: 2);
          final controller = SnapshotController(allowSnapshotting: true);
          addTearDown(controller.dispose);
          final glass = [glassButton(40, 30), glassButton(80, 60)];
          await tester.pumpWidget(snapshot(controller, glass: glass));
          final drawn = await boundaryPixels(
            tester,
            find.byKey(_boundary),
            pixelRatio: 2,
          );
          await tester.pumpWidget(const SizedBox());
          debugLiquidGlassReadsCopies = false;
          controller.allowSnapshotting = false;
          await tester.pumpWidget(snapshot(controller, glass: glass));
          final wanted = await boundaryPixels(
            tester,
            find.byKey(_boundary),
            pixelRatio: 2,
          );
          expect(largestDifference(drawn, wanted), lessThanOrEqualTo(2));
        },
        skip: skipProperGlassTests,
        tags: composer ? 'composer' : null,
      );

      testWidgets(
        "draws an app's shader filter where it lies in it, $how",
        (
          tester,
        ) async {
          if (!composer) {
            debugUninstallGlassComposer();
            addTearDown(installLiquidGlassComposer);
          }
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
                      GlassShaderPrograms.cached(
                        ShaderProgram.backdropFrost.key,
                      )!,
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
        },
        skip: skipProperGlassTests,
        tags: composer ? 'composer' : null,
      );
    }
  });
}
