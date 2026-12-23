import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_render_scope.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

void main() {
  final binding = SubmittedSceneBinding();
  for (final fake in [true, false]) {
    for (final blended in [false, true]) {
      testWidgets(
        'glass tracks every submitted scroll frame '
        'blended=$blended fake=$fake',
        (
          tester,
        ) async {
          useView(tester, const Size(1080, 2100), pixelRatio: 2.625);
          await tester.pumpWidget(
            CupertinoApp(
              home: LiquidGlassTheme.merge(
                brightness: Brightness.light,
                fallback: fake
                    ? LiquidGlassFallback.always
                    : LiquidGlassFallback.whereUnavailable,
                child: LiquidGlassLayer(
                  settings: const LiquidGlassSettings.ios27Regular(
                    castsShadow: false,
                  ),
                  child: _ScrollingGlass(blended: blended),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          if (!fake) {
            for (var frame = 0; frame < 60; frame++) {
              await tester.pump(const Duration(milliseconds: 16));
              if (tester
                  .widgetList<LiquidGlassRenderScope>(
                    find.byType(LiquidGlassRenderScope),
                  )
                  .every((s) => !s.fake)) {
                break;
              }
            }
            expect(
              tester.widgetList<LiquidGlassRenderScope>(
                find.byType(LiquidGlassRenderScope),
              ),
              isNotEmpty,
            );
            expect(
              tester
                  .widgetList<LiquidGlassRenderScope>(
                    find.byType(LiquidGlassRenderScope),
                  )
                  .every((s) => !s.fake),
              isTrue,
              reason:
                  'Real glass falls back to fake glass unless the tests run '
                  'with --enable-impeller --enable-flutter-gpu.',
            );
          }
          final position = tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position;
          final layer = tester.allRenderObjects
              .whereType<LiquidGlassRenderObject>()
              .firstWhere(
                (object) => fake
                    ? object is RenderConsolidatedFakeGlassLayer
                    : object is RenderLiquidGlassLayer,
              );
          var paints = layer.debugPaintCount;
          var paintedOffset = 0.0;
          for (var frame = 1; frame <= 20; frame++) {
            final offset = (frame * 12.3).clamp(0.0, position.maxScrollExtent);
            position.jumpTo(offset);
            binding
              ..armCapture()
              ..scheduleFrame();
            await tester.pump(const Duration(milliseconds: 16));
            final first = (await binding.capturedPixels(tester)).bytes;
            if (layer.debugPaintCount != paints) {
              paints = layer.debugPaintCount;
              paintedOffset = offset;
            }
            expect(
              layer.debugCompositorTranslation.dy,
              closeTo(paintedOffset - offset, 0.00001),
              reason:
                  'The submitted frame $frame must not use an older offset.',
            );
            final next = await binding.nextFrameBytes(tester);
            var different = 0;
            for (var i = 0; i < first.length; i += 4) {
              if (first[i] != next[i] ||
                  first[i + 1] != next[i + 1] ||
                  first[i + 2] != next[i + 2]) {
                different++;
              }
            }
            expect(
              different,
              0,
              reason:
                  'The first submitted scene at frame $frame must not '
                  'catch up on the next frame.',
            );
          }
        },
      );
    }
  }
}

/// Scrolling glass content for renderer regressions: 15 standalone shapes,
/// or the same shapes merged in [LiquidGlassBlendGroup]s.
class _ScrollingGlass extends StatelessWidget {
  const _ScrollingGlass({required this.blended});

  final bool blended;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 220),
          sliver: SliverList.list(
            children: [
              for (var row = 0; row < 5; row++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 180),
                  child: blended
                      ? const LiquidGlassBlendGroup(child: _Row())
                      : const _Row(),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row();

  @override
  Widget build(BuildContext context) {
    Widget glass(LiquidShape shape, double width) {
      return LiquidGlass(
        shape: shape,
        child: SizedBox(width: width, height: 64),
      );
    }

    return Row(
      spacing: 12,
      children: [
        glass(const LiquidRoundedSuperellipse(radius: 32), 180),
        glass(const LiquidOval(), 64),
        glass(const LiquidOval(), 64),
      ],
    );
  }
}
