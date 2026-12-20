import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a glass scope gives the theme and adaptive glass by default', (
    tester,
  ) async {
    late GlassRenderer renderer;
    late GlassThemeData theme;
    await tester.pumpWidget(
      GlassScope(
        theme: const GlassThemeData(primaryColor: Color(0xFF00FF00)),
        child: Builder(
          builder: (context) {
            renderer = GlassRendererScope.of(context);
            theme = GlassTheme.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(renderer, const AdaptiveGlassRenderer());
    expect(theme.primaryColor, const Color(0xFF00FF00));
  });

  testWidgets('a glass scope draws with the renderer it is given', (
    tester,
  ) async {
    late GlassRenderer renderer;
    await tester.pumpWidget(
      GlassScope(
        renderer: const FakeGlassRenderer(),
        child: Builder(
          builder: (context) {
            renderer = GlassRendererScope.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(renderer, const FakeGlassRenderer());
  });

  testWidgets("the scope's own traits reach its theme spring: under their "
      'Reduce Motion a new theme shows at once', (tester) async {
    final seen = <Color?>[];
    Widget scope(Color color) => GlassTestScope(
      traits: const GlassTraitsOverrideData(reduceMotion: true),
      theme: GlassThemeData(primaryColor: color),
      child: Builder(
        builder: (context) {
          seen.add(GlassTheme.of(context).primaryColor);
          return const SizedBox();
        },
      ),
    );
    await tester.pumpWidget(scope(const Color(0xFF000000)));
    await tester.pumpWidget(scope(const Color(0xFFFFFFFF)));
    expect(seen.last, const Color(0xFFFFFFFF));
  });

  testWidgets("the scope's default text is the body style in the label "
      'color of its traits, and follows a root forced dark', (tester) async {
    late BuildContext inside;
    Widget scope(Brightness brightness) => MediaQuery(
      data: const MediaQueryData(),
      child: GlassTestScope(
        traits: GlassTraitsOverrideData(brightness: brightness),
        child: Builder(
          builder: (context) {
            inside = context;
            return const SizedBox();
          },
        ),
      ),
    );
    Color label(Brightness brightness) => GlassDynamicColor.resolveWith(
      GlassColors.label,
      GlassTraits(brightness: brightness),
    );
    await tester.pumpWidget(scope(Brightness.light));
    final style = DefaultTextStyle.of(inside).style;
    expect(style.fontSize, GlassTextRole.body.size);
    expect(style.color, label(Brightness.light));
    expect(IconTheme.of(inside).color, label(Brightness.light));
    await tester.pumpWidget(scope(Brightness.dark));
    expect(DefaultTextStyle.of(inside).style.color, label(Brightness.dark));
    expect(IconTheme.of(inside).color, label(Brightness.dark));
  });
}
