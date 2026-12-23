@Tags(['macos_pixels'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_render_scope.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

void main() {
  for (final fake in [true, false]) {
    for (final kind in ['rect', 'rounded', 'superellipse', 'oval', 'path']) {
      for (final behavior in [
        Clip.none,
        Clip.hardEdge,
        Clip.antiAliasWithSaveLayer,
      ]) {
        testWidgets(
          'glass respects an intervening $kind clip $behavior (fake=$fake)',
          (
            tester,
          ) async {
            useView(tester, const Size(400, 300));
            // A backdrop read inside a clip that saves a layer reads that
            // layer, empty: Flutter 3.50's Impeller draws no glass there at
            // all.
            debugLiquidGlassReadsCopies = true;
            Future<RgbaImage> render({required bool clipAboveLayer}) async {
              final key = GlobalKey();
              const glass = OverflowBox(
                alignment: Alignment.topCenter,
                minHeight: 180,
                maxHeight: 180,
                child: RawGlass(
                  shape: LiquidRoundedRectangle(radius: 20),
                  child: SizedBox(width: 260, height: 180),
                ),
              );
              Widget layer(Widget child) => RawGlassLayer(
                fake: fake,
                settings: const GlassOptics(
                  blur: 0,
                ),
                defaultAppearance: const GlassAppearance(
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                  ),
                  tint: Color(0xC00040FF),
                ),
                child: child,
              );
              Widget clip(Widget child) => switch (kind) {
                'rect' => ClipRect(clipBehavior: behavior, child: child),
                'rounded' => ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  clipBehavior: behavior,
                  child: child,
                ),
                'superellipse' => ClipRSuperellipse(
                  borderRadius: BorderRadius.circular(30),
                  clipBehavior: behavior,
                  child: child,
                ),
                'oval' => ClipOval(clipBehavior: behavior, child: child),
                'path' => ClipPath(
                  clipper: const ShapeBorderClipper(shape: StadiumBorder()),
                  clipBehavior: behavior,
                  child: child,
                ),
                _ => throw StateError(kind),
              };
              await tester.pumpWidget(
                MaterialApp(
                  home: RepaintBoundary(
                    key: key,
                    child: ColoredBox(
                      color: Colors.white,
                      child: Stack(
                        children: [
                          Positioned(
                            left: 50,
                            top: 60,
                            width: 300,
                            height: 100,
                            child: clipAboveLayer
                                ? clip(layer(glass))
                                : layer(clip(glass)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
              for (var frame = 0; frame < 60; frame++) {
                await tester.pump(const Duration(milliseconds: 16));
                if (fake ||
                    tester
                        .widgetList<LiquidGlassRenderScope>(
                          find.byType(LiquidGlassRenderScope),
                        )
                        .every((scope) => !scope.fake)) {
                  break;
                }
              }
              await tester.pump();
              final pixels = await boundaryImage(tester, find.byKey(key));
              await tester.pumpWidget(const SizedBox.shrink());
              return pixels;
            }

            final expected = await render(clipAboveLayer: true);
            final actual = await render(clipAboveLayer: false);
            final probe = expected.rgbaAt(200, 100);
            expect(
              probe.r,
              lessThan(probe.b),
              reason:
                  'The reference must visibly contain blue glass; two '
                  'equally missing filters are not a valid comparison.',
            );
            expect(
              actual.bytes,
              orderedEquals(expected.bytes),
              reason:
                  'Moving a clip below the layer must not let glass escape it.',
            );
          },
          skip: !fake && skipProperGlassTests,
          tags: !fake && behavior == Clip.antiAliasWithSaveLayer
              ? 'composer'
              : null,
        );
      }
    }
  }
}
