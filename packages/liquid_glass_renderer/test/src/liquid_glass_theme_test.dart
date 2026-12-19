import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

void main() {
  testWidgets('a merged theme captured into a route lays its own values over '
      'the theme where the route shows, and follows it', (tester) async {
    late BuildContext destination;
    late BuildContext presenter;
    CapturedThemes? captured;
    late LiquidGlassThemeData seen;
    final probe = Builder(
      builder: (context) {
        seen = LiquidGlassTheme.of(context);
        return const SizedBox();
      },
    );
    Widget app(double slider) => LiquidGlassTheme(
      data: LiquidGlassThemeData(sliderPosition: slider),
      child: Builder(
        builder: (context) {
          destination = context;
          return Column(
            children: [
              LiquidGlassTheme.merge(
                reduceTransparency: true,
                child: Builder(
                  builder: (context) {
                    presenter = context;
                    return const SizedBox();
                  },
                ),
              ),
              ?captured?.wrap(probe),
            ],
          );
        },
      ),
    );
    await tester.pumpWidget(app(0.2));
    captured = InheritedTheme.capture(from: presenter, to: destination);
    await tester.pumpWidget(app(0.2));
    expect(seen.reduceTransparency, isTrue);
    expect(seen.sliderPosition, 0.2);
    await tester.pumpWidget(app(0.6));
    expect(seen.reduceTransparency, isTrue);
    expect(seen.sliderPosition, 0.6);
  });

  testWidgets('while the system prefers reduced resource usage glass draws '
      'fake glass whatever policy a nested theme sets', (tester) async {
    late LiquidGlassThemeData seen;
    await tester.pumpWidget(
      LiquidGlassTheme.merge(
        prefersReducedResourceUsage: true,
        child: LiquidGlassTheme.merge(
          fallback: LiquidGlassFallback.whereUnavailable,
          child: Builder(
            builder: (context) {
              seen = LiquidGlassTheme.of(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(seen.fallback, LiquidGlassFallback.whereUnavailable);
    expect(seen.effectiveFallback, LiquidGlassFallback.always);
    expect(
      const LiquidGlassThemeData(
        fallback: LiquidGlassFallback.whereUnavailable,
      ).effectiveFallback,
      LiquidGlassFallback.whereUnavailable,
    );
  });
}
