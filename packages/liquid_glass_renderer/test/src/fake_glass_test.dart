import 'package:alchemist/alchemist.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/rendering/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

void main() {
  group('fake glass', () {
    for (final shape in <LiquidShape>[
      const LiquidOval(),
      const LiquidRoundedRectangle(radius: 24),
      const LiquidRoundedSuperellipse(radius: 24),
    ]) {
      testWidgets('loads one analytic surface shader for $shape', (
        tester,
      ) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: _fake(
                appearance: const GlassAppearance(
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                  ),
                ),
                shape: shape,
                settings: const GlassOptics(blur: 0),
                child: const SizedBox.square(dimension: 80),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final layer = tester.allRenderObjects
            .whereType<RenderConsolidatedFakeGlassLayer>()
            .toSet()
            .single;
        expect(layer.debugSurfaceShader, isNotNull);
      });
    }

    goldenTest(
      'renders with zero blur',
      skip: skipGoldenTests,
      fileName: 'fake_glass_zero_blur',
      pumpBeforeTest: pumpOnce,
      builder: () => GoldenTestGroup(
        scenarioConstraints: testScenarioConstraints,
        children: [
          GoldenTestScenario(
            name: 'blur 0 with glass color',
            child: buildWithGridPaper(
              _fake(
                settings: const GlassOptics(blur: 0),
                appearance: const GlassAppearance(
                  tint: Color.fromARGB(128, 0, 0, 255),
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                    glintStrength: 0,
                  ),
                ),
                shape: const LiquidRoundedSuperellipse(radius: 40),
                child: const SizedBox.square(dimension: 300),
              ),
            ),
          ),
          GoldenTestScenario(
            name: 'blur 0 with child content',
            child: buildWithGridPaper(
              _fake(
                settings: const GlassOptics(blur: 0),
                shape: const LiquidRoundedSuperellipse(radius: 40),
                appearance: const GlassAppearance(
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                    glintStrength: 0,
                  ),
                ),
                child: const SizedBox.square(
                  dimension: 300,
                  child: ColoredBox(color: Colors.red),
                ),
              ),
            ),
          ),
          GoldenTestScenario(
            name: 'blur 0 with default saturation',
            child: buildWithGridPaper(
              _fake(
                settings: const GlassOptics(blur: 0),
                appearance: const GlassAppearance(
                  tint: Color.fromARGB(128, 0, 0, 255),
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                    saturation: 1.5,
                    glintStrength: 0,
                  ),
                ),
                shape: const LiquidRoundedSuperellipse(radius: 40),
                child: const SizedBox.square(dimension: 300),
              ),
            ),
          ),
        ],
      ),
    );

    goldenTest(
      'shadow visibility scales with appearance',
      skip: skipGoldenTests,
      fileName: 'fake_glass_shadow_visibility',
      pumpBeforeTest: pumpOnce,
      builder: () => GoldenTestGroup(
        scenarioConstraints: testScenarioConstraints,
        children: [
          for (final visibility in [0.0, 0.5, 1.0])
            GoldenTestScenario(
              name: 'visibility ${visibility.toStringAsFixed(1)}',
              child: buildWithGridPaper(
                _fake(
                  settings: const GlassOptics(blur: 0),
                  appearance: GlassAppearance(
                    tint: const Color.fromARGB(128, 0, 0, 255),
                    visibility: visibility,
                    colorModel: const GlassColorModel.direct(
                      brightness: Brightness.light,
                      glintStrength: 0,
                    ),
                  ),
                  shadows: const [ShapeShadow(blurRadius: 20, spreadRadius: 5)],
                  shape: const LiquidRoundedSuperellipse(radius: 40),
                  child: const SizedBox.square(dimension: 300),
                ),
              ),
            ),
        ],
      ),
    );

    goldenTest(
      'blur visibility composites over the sharp backdrop',
      skip: skipGoldenTests,
      fileName: 'fake_glass_blur_visibility',
      pumpBeforeTest: pumpOnce,
      builder: () => GoldenTestGroup(
        scenarioConstraints: testScenarioConstraints,
        children: [
          for (final visibility in [0.0, 0.5, 1.0])
            GoldenTestScenario(
              name: 'visibility ${visibility.toStringAsFixed(1)}',
              child: buildWithGridPaper(
                _fake(
                  settings: const GlassOptics(blur: 12),
                  appearance: GlassAppearance(
                    visibility: visibility,
                    colorModel: const GlassColorModel.direct(
                      brightness: Brightness.light,
                      glintStrength: 0,
                    ),
                  ),
                  shape: const LiquidRoundedSuperellipse(radius: 40),
                  child: const SizedBox.square(dimension: 300),
                ),
              ),
            ),
        ],
      ),
    );

    goldenTest(
      'offset shadow is cut out behind glass',
      skip: skipGoldenTests,
      fileName: 'fake_glass_offset_shadow_cutout',
      pumpBeforeTest: pumpOnce,
      builder: () => GoldenTestGroup(
        scenarioConstraints: testScenarioConstraints,
        children: [
          for (final visibility in [0.0, 0.5, 1.0])
            GoldenTestScenario(
              name: 'visibility ${visibility.toStringAsFixed(1)}',
              child: buildWithGridPaper(
                _fake(
                  settings: const GlassOptics(blur: 0),
                  appearance: GlassAppearance(
                    tint: const Color.fromARGB(128, 0, 0, 255),
                    visibility: visibility,
                    colorModel: const GlassColorModel.direct(
                      brightness: Brightness.light,
                      glintStrength: 0,
                    ),
                  ),
                  shadows: const [
                    ShapeShadow(offset: Offset(16, 16), blurRadius: 24),
                  ],
                  shape: const LiquidRoundedSuperellipse(radius: 40),
                  child: const SizedBox.square(dimension: 300),
                ),
              ),
            ),
        ],
      ),
    );

    goldenTest(
      'renders contour lighting matrix',
      skip: skipGoldenTests,
      fileName: 'fake_glass_lighting_matrix',
      pumpBeforeTest: pumpOnce,
      builder: () => GoldenTestGroup(
        scenarioConstraints: testScenarioConstraints,
        children: [
          GoldenTestScenario(
            name: 'combined contour lighting',
            child: const _FakeLightingMatrix(),
          ),
        ],
      ),
    );

    goldenTest(
      'matches RealGlass lighting with identical settings',
      skip: skipGoldenTests,
      fileName: 'fake_glass_real_comparison',
      pumpBeforeTest: pumpOnce,
      builder: () => GoldenTestGroup(
        scenarioConstraints: testScenarioConstraints,
        children: [
          for (final brightness in [Brightness.light, Brightness.dark])
            for (final fake in [false, true])
              GoldenTestScenario(
                name:
                    '${brightness.name.toUpperCase()} · '
                    '${fake ? 'FAKE — candidate' : 'REAL — reference'}',
                child: _comparisonBackdrop(
                  brightness,
                  _comparisonSurface(fake: fake, brightness: brightness),
                ),
              ),
        ],
      ),
    );

    goldenTest(
      'keeps the layer-owned surface throughout a visibility fade',
      skip: skipGoldenTests,
      fileName: 'fake_glass_layer_visibility',
      pumpBeforeTest: pumpOnce,
      builder: () => GoldenTestGroup(
        scenarioConstraints: BoxConstraints.tight(const Size(260, 220)),
        children: [
          for (final visibility in [0.25, 0.5, 0.75, 1.0])
            GoldenTestScenario(
              name: 'visibility ${visibility.toStringAsFixed(2)}',
              child: _layerVisibilitySurface(visibility),
            ),
        ],
      ),
    );
  });
}

Widget _layerVisibilitySurface(double visibility) => buildWithGridPaper(
  RawGlassLayer(
    fake: true,
    settings: _lightingSettings.copyWith(
      blur: 7,
    ),
    defaultAppearance: _lightingAppearance.copyWith(visibility: visibility),
    child: const Center(
      child: RawGlass(
        shape: LiquidRoundedSuperellipse(radius: 32),
        child: SizedBox(width: 180, height: 96),
      ),
    ),
  ),
);

Widget _comparisonBackdrop(Brightness brightness, Widget child) => ColoredBox(
  color: brightness == Brightness.dark ? const Color(0xff101114) : Colors.white,
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      children: [
        Positioned.fill(
          child: GridPaper(
            color: brightness == Brightness.dark
                ? Colors.white54
                : Colors.black,
          ),
        ),
        Center(child: child),
      ],
    ),
  ),
);

Widget _comparisonSurface({
  required bool fake,
  required Brightness brightness,
}) {
  const shadows = [
    ShapeShadow(
      color: Color.from(alpha: 0.03, red: 0, green: 0, blue: 0),
      offset: Offset(0, 6),
      blurRadius: 12,
      spreadRadius: -1,
    ),
  ];
  return Center(
    child: RawGlassLayer(
      fake: fake,
      settings: const GlassOptics.ios27Regular(),
      defaultAppearance: GlassAppearance(
        colorModel: Ios27RegularLook(
          brightness: brightness,
        ),
      ),
      child: const LiquidGlassBlendGroup(
        blend: 10,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 16,
              children: [
                RawGlass(
                  shadows: shadows,
                  shape: LiquidRoundedSuperellipse(radius: 20),
                  child: SizedBox.square(dimension: 100),
                ),
                RawGlass(
                  shadows: shadows,
                  shape: LiquidRoundedRectangle(radius: 20),
                  child: SizedBox.square(dimension: 100),
                ),
              ],
            ),
            RawGlass(
              shadows: shadows,
              shape: LiquidRoundedSuperellipse(radius: 9000),
              child: SizedBox(width: 400, height: 64),
            ),
          ],
        ),
      ),
    ),
  );
}

/// One shape of fake glass alone in its layer.
Widget _fake({
  required LiquidShape shape,
  required GlassAppearance appearance,
  required Widget child,
  GlassOptics settings = const GlassOptics(),
  List<ShapeShadow> shadows = const [],
}) => RawGlassLayer(
  fake: true,
  settings: settings,
  defaultAppearance: appearance,
  child: RawGlass(shape: shape, shadows: shadows, child: child),
);

const _lightingSettings = GlassOptics(blur: 0);
const _lightingAppearance = GlassAppearance(
  tint: Color.fromARGB(52, 245, 248, 255),
  colorModel: GlassColorModel.direct(
    brightness: Brightness.light,
    glintStrength: 0.25,
    contourStrength: 0.2,
    bevelShadowStrength: 0.04,
  ),
);

class _FakeLightingMatrix extends StatelessWidget {
  const _FakeLightingMatrix();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 420,
    height: 400,
    child: Column(
      children: [
        _row(const Color(0xfff7f7f7), Colors.black),
        _row(const Color(0xff101114), Colors.white),
      ],
    ),
  );

  Widget _row(Color background, Color labelColor) => Expanded(
    child: ColoredBox(
      color: background,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              background.computeLuminance() > 0.5 ? 'WHITE' : 'BLACK',
              style: TextStyle(color: labelColor, fontSize: 11),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _glass(const LiquidOval(), const Size.square(84)),
                _glass(
                  const LiquidRoundedSuperellipse(radius: 32),
                  const Size(142, 64),
                ),
                _glass(
                  const LiquidRoundedSuperellipse(radius: 28),
                  const Size(92, 116),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _glass(LiquidShape shape, Size size) => SizedBox.fromSize(
    size: size,
    child: _fake(
      shape: shape,
      settings: _lightingSettings,
      appearance: _lightingAppearance,
      child: const SizedBox.expand(),
    ),
  );
}
