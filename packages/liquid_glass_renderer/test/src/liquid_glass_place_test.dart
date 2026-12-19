import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_blend_group.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

const _regular = LiquidGlassSettings.ios27Regular();
const _clear = LiquidGlassSettings.ios27Clear();

// Regular glass on the outer layer, clear glass on a layer nested in it:
// the first and last capsules draw at the outer layer's place, the middle
// one on its nearest layer. [shift] moves the last capsule.
Widget _scene({required bool fake, double shift = 0}) => Directionality(
  textDirection: TextDirection.ltr,
  child: LiquidGlassTheme.merge(
    fallback: fake
        ? LiquidGlassFallback.always
        : LiquidGlassFallback.whereUnavailable,
    child: Align(
      alignment: Alignment.topLeft,
      child: LiquidGlassLayer(
        child: LiquidGlassBlendGroup(
          child: Builder(
            builder: (context) {
              final regular = LiquidGlassPlace.maybeOf(context)!;
              return LiquidGlassLayer(
                settings: _clear,
                child: LiquidGlassBlendGroup(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      regular.wrap(
                        const LiquidGlass(
                          shape: LiquidRoundedSuperellipse.capsule,
                          child: SizedBox(key: Key('a'), width: 60, height: 40),
                        ),
                      ),
                      const LiquidGlass(
                        shape: LiquidRoundedSuperellipse.capsule,
                        child: SizedBox(key: Key('b'), width: 60, height: 40),
                      ),
                      SizedBox(width: 10 + shift),
                      regular.wrap(
                        const LiquidGlass(
                          shape: LiquidRoundedSuperellipse.capsule,
                          child: SizedBox(key: Key('c'), width: 60, height: 40),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  ),
);

void main() {
  for (final fake in [false, true]) {
    testWidgets('glass wrapped in a place taken above a nested layer draws '
        'on the outer layer, in its blend group (fake: $fake)', (tester) async {
      await tester.pumpWidget(_scene(fake: fake));
      await tester.pump();

      LiquidGlassSettings settingsOf(String key) =>
          LiquidGlassLayer.settingsOf(tester.element(find.byKey(Key(key))));
      expect(settingsOf('a'), _regular);
      expect(settingsOf('b'), _clear);
      expect(settingsOf('c'), _regular);

      final shapes = tester.allRenderObjects
          .whereType<RenderLiquidGlass>()
          .toSet()
          .toList();
      final groups = tester.allRenderObjects
          .whereType<RenderLiquidGlassBlendGroup>()
          .toSet()
          .toList();
      expect(shapes, hasLength(3));
      expect(groups, hasLength(2));
      expect(groups.first.gatheredShapes, [shapes[0], shapes[2]]);
      expect(groups.last.gatheredShapes, [shapes[1]]);

      // The outer group follows a shape below the inner layer's repaint
      // boundary in the frame it moves.
      Rect? lastBounds() => groups.first.geometry?.shapes.last.shapeBounds;
      final before = lastBounds();
      await tester.pumpWidget(_scene(fake: fake, shift: 30));
      expect(lastBounds(), isNotNull);
      expect(lastBounds()!.left - before!.left, closeTo(30, 1e-6));
    }, skip: skipProperGlassTests);
  }
}
