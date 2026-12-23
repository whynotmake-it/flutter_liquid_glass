import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

void main() {
  testWidgets('nested visibility scopes multiply into shape appearance', (
    tester,
  ) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: LiquidGlassVisibility(
          visibility: 0.5,
          child: LiquidGlassVisibility(
            visibility: 0.4,
            child: RawGlassLayer(
              fake: true,
              defaultAppearance: GlassAppearance(
                colorModel: GlassColorModel.direct(
                  brightness: Brightness.light,
                ),
                visibility: 0.5,
              ),
              child: RawGlass(
                shape: LiquidOval(),
                child: SizedBox.square(dimension: 80),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final fade = tester.widget<Opacity>(
      find.descendant(
        of: find.byType(RawGlass),
        matching: find.byType(Opacity),
      ),
    );
    expect(fade.opacity, closeTo(0.1, 0.0001));
  });

  testWidgets('visibility scopes clamp before multiplying', (tester) async {
    var inherited = -1.0;
    await tester.pumpWidget(
      LiquidGlassVisibility(
        visibility: 2,
        child: LiquidGlassVisibility(
          visibility: -1,
          child: Builder(
            builder: (context) {
              inherited = LiquidGlassVisibility.of(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(inherited, 0);
  });
}
