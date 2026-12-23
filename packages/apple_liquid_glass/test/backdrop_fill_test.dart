import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/rendering.dart';

const _matrix = <double>[
  1, 0, 0, 0, -15.3, //
  0, 1, 0, 0, -15.3, //
  0, 0, 1, 0, -15.3, //
  0, 0, 0, 1, 0, //
];
const _fallback = Color(0xFFFFFFFF);

Widget _fill(
  GlassRenderer renderer, {
  bool reduceTransparency = false,
  ValueListenable<double>? strength,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: GlassScope(
    renderer: renderer,
    child: GlassTraitsOverride(
      data: GlassTraitsOverrideData(reduceTransparency: reduceTransparency),
      child: SizedBox(
        width: 100,
        height: 40,
        child: GlassBackdropFill(
          matrix: _matrix,
          fallback: _fallback,
          strength: strength,
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('the liquid renderer reads what lies under the fill through '
      "its matrix, with the renderer's backdrop filter", (tester) async {
    await tester.pumpWidget(_fill(const LiquidGlassRenderer()));
    final filter = tester.widget<LiquidGlassBackdropFilter>(
      find.byType(LiquidGlassBackdropFilter),
    );
    expect(
      filter.effect,
      const LiquidGlassFilterEffect.image(
        ColorFilter.matrix(_matrix),
        reach: 0,
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('the flat renderer and Reduce Transparency fill with the '
      'fallback and read no backdrop', (tester) async {
    for (final widget in [
      _fill(const FlatGlassRenderer()),
      _fill(const LiquidGlassRenderer(), reduceTransparency: true),
    ]) {
      await tester.pumpWidget(widget);
      expect(find.byType(LiquidGlassBackdropFilter), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        tester.widget<ColoredBox>(find.byType(ColoredBox).last).color,
        _fallback,
      );
    }
  });

  testWidgets('a fill at a strength follows the renderer and Reduce '
      'Transparency as they change', (tester) async {
    final strength = ValueNotifier<double>(1);
    addTearDown(strength.dispose);
    for (final (renderer, reduceTransparency) in [
      (const LiquidGlassRenderer(), false),
      (const LiquidGlassRenderer(), true),
      (const LiquidGlassRenderer(), false),
      (const FlatGlassRenderer(), false),
      (const LiquidGlassRenderer(), false),
    ]) {
      await tester.pumpWidget(
        _fill(
          renderer,
          reduceTransparency: reduceTransparency,
          strength: strength,
        ),
      );
      final reads = renderer is LiquidGlassRenderer && !reduceTransparency;
      expect(
        tester.renderObject(find.byType(GlassBackdropFill)),
        reads
            ? isA<RenderLiquidGlassBackdropFilter>()
            : isNot(isA<RenderLiquidGlassBackdropFilter>()),
      );
    }
  });

  test('a fill at a share of its strength is that share of the way from '
      'the identity, and its fallback that share of its opacity', () {
    const details = GlassBackdropFillDetails(
      matrix: _matrix,
      fallback: Color(0x80FF0000),
    );
    expect(details.matrixAt(0), [
      1, 0, 0, 0, 0, //
      0, 1, 0, 0, 0, //
      0, 0, 1, 0, 0, //
      0, 0, 0, 1, 0, //
    ]);
    expect(details.matrixAt(0.5)[4], closeTo(-7.65, 1e-9));
    expect(details.matrixAt(1), _matrix);
    expect(details.fallbackAt(0.5).a, closeTo(0x80 / 255 / 2, 1e-9));
  });
}
