import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer_example/loupe/liquid_glass_loupe.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget app(Widget child) => MediaQuery(
    data: const MediaQueryData(),
    child: Directionality(textDirection: TextDirection.ltr, child: child),
  );

  testWidgets('a source attaches to and detaches from its link', (
    tester,
  ) async {
    final link = LiquidGlassLoupeLink();
    expect(link.hasSource, isFalse);
    await tester.pumpWidget(
      app(LiquidGlassLoupeSource(link: link, child: const SizedBox())),
    );
    expect(link.hasSource, isTrue);

    final other = LiquidGlassLoupeLink();
    await tester.pumpWidget(
      app(LiquidGlassLoupeSource(link: other, child: const SizedBox())),
    );
    expect(link.hasSource, isFalse);
    expect(other.hasSource, isTrue);

    await tester.pumpWidget(app(const SizedBox()));
    expect(other.hasSource, isFalse);
  });

  testWidgets('a loupe without a source paints only its glass', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(Center(child: LiquidGlassLoupe(link: LiquidGlassLoupeLink()))),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(LiquidGlassLoupe)),
      const Size(116, 86),
    );
  });

  testWidgets('a loupe inside its own source is rejected', (tester) async {
    final link = LiquidGlassLoupeLink();
    await tester.pumpWidget(
      app(
        LiquidGlassLoupeSource(
          link: link,
          child: Center(child: LiquidGlassLoupe(link: link)),
        ),
      ),
    );
    expect(tester.takeException(), isAssertionError);
  });

  testWidgets('the Liquid Glass slider does not reach the loupe', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        Center(
          child: LiquidGlassTheme.merge(
            sliderPosition: 1,
            child: LiquidGlassLoupe(link: LiquidGlassLoupeLink()),
          ),
        ),
      ),
    );
    final layer = find.descendant(
      of: find.byType(LiquidGlassLoupe),
      matching: find.byType(LiquidGlassLayer),
    );
    expect(
      LiquidGlassTheme.of(tester.element(layer)).sliderPosition,
      0,
      reason: 'the iOS 27 loupe is identical at every slider position',
    );
  });

  test('the default optics are the iOS 27 loupe fit', () {
    const settings =
        LiquidGlassLoupe.defaultSettings as LiquidGlassCustomSettings;
    expect(settings.refractionHeight, 8);
    expect(settings.refractionAmount, 34.5);
    expect(settings.lens.dispersion, -0.06);
    expect(settings.blur, 0);
    expect(settings.lens.shrink, 0);
  });
}
