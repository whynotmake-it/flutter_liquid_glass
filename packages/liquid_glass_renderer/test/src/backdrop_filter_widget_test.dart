import 'dart:ui' as ui;
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_programs.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_uniforms.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';

import 'shared.dart';

void main() {
  testWidgets('reads its own backdrop in its bounds', (tester) async {
    _useView(tester);
    await tester.pumpWidget(_scene());
    expect(_layer(tester).clip, _box);
  }, skip: skipProperGlassTests);

  testWidgets('disabled, it paints its child with no filter layer', (
    tester,
  ) async {
    _useView(tester);
    Widget scene({required bool enabled}) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(
          width: 100,
          height: 40,
          child: LiquidGlassBackdropFilter(
            effect: const LiquidGlassFilterEffect.frost(sigma: 8),
            enabled: enabled,
            child: const ColoredBox(color: Color(0xFF00FF00)),
          ),
        ),
      ),
    );
    await tester.pumpWidget(scene(enabled: false));
    expect(tester.layers.whereType<LiquidGlassBackdropFilterLayer>(), isEmpty);
    expect(find.byType(ColoredBox), findsOneWidget);
    await tester.pumpWidget(scene(enabled: true));
    expect(
      tester.layers.whereType<LiquidGlassBackdropFilterLayer>(),
      hasLength(1),
    );
  }, skip: skipProperGlassTests);

  testWidgets('a new effect reaches its layer without a layout', (
    tester,
  ) async {
    _useView(tester);
    await tester.pumpWidget(_scene(sigma: 8));
    final layer = _layer(tester);
    await tester.pumpWidget(_scene(sigma: 12));
    expect(identical(_layer(tester), layer), isTrue);
    expect(
      (layer.effect as LiquidGlassFrostFilterEffect).sigma,
      12,
    );
  }, skip: skipProperGlassTests);

  group('a shader of the app', () {
    ui.FragmentProgram program() =>
        GlassShaderPrograms.cached(ShaderProgram.backdropFrost.key)!;

    test('takes its uniforms where the effect says: uRect at float 2, the '
        "app's floats from 6, its images from the second sampler", () {
      expect(AppShaderUniforms.rect, 2);
      expect(AppShaderUniforms.floats, 6);
      expect(AppShaderUniforms.images, 1);
    });

    test('is equal while its program, reach, floats and images are', () {
      final shader = program();
      expect(
        LiquidGlassFilterEffect.shader(shader, reach: 4, floats: const [1, 2]),
        LiquidGlassFilterEffect.shader(shader, reach: 4, floats: const [1, 2]),
      );
      expect(
        LiquidGlassFilterEffect.shader(shader, reach: 4, floats: const [1, 2]),
        isNot(
          LiquidGlassFilterEffect.shader(shader, reach: 4, floats: const [1]),
        ),
      );
      expect(
        LiquidGlassFilterEffect.shader(shader, reach: 4),
        isNot(LiquidGlassFilterEffect.shader(shader, reach: 5)),
      );
    }, skip: skipProperGlassTests);

    Widget scrolled(ScrollController controller) => Directionality(
      textDirection: TextDirection.ltr,
      child: ListView(
        controller: controller,
        children: [
          for (var row = 0; row < 40; row++)
            SizedBox(
              height: 20,
              child: row == 4
                  ? Stack(
                      children: [
                        Positioned.fill(child: ColoredBox(color: _stripe(row))),
                        Positioned(
                          left: 40,
                          width: 200,
                          top: 0,
                          bottom: 0,
                          child: LiquidGlassBackdropFilter(
                            effect: LiquidGlassFilterEffect.shader(
                              program(),
                              reach: 6,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ],
                    )
                  : ColoredBox(color: _stripe(row)),
            ),
        ],
      ),
    );

    testWidgets(
      'over the backdrop, takes its rect on the screen and follows it when '
      'a scroll moves it without a paint',
      (tester) async {
        _useView(tester);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(scrolled(controller));
        final layer = _layer(tester);
        expect(layer.shaderRect, const Rect.fromLTWH(40, 80, 200, 20));
        controller.jumpTo(50);
        await tester.pump();
        expect(identical(_layer(tester), layer), isTrue);
        expect(layer.shaderRect, const Rect.fromLTWH(40, 30, 200, 20));
      },
      skip: skipProperGlassTests,
    );
  });
}

const _view = Size(320, 240);

const _box = Rect.fromLTWH(40, 60, 200, 120);

void _useView(WidgetTester tester) {
  tester.view
    ..physicalSize = _view
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Color _stripe(int row) =>
    row.isEven ? const Color(0xFFD03030) : const Color(0xFF3050E0);

Widget _filter(double sigma) => LiquidGlassBackdropFilter(
  effect: LiquidGlassFilterEffect.frost(sigma: sigma),
  child: const SizedBox.expand(),
);

Widget _scene({
  double sigma = 8,
  bool filtered = true,
  bool flutters = false,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      Positioned.fill(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var row = 0; row < 30; row++)
              Expanded(child: ColoredBox(color: _stripe(row))),
          ],
        ),
      ),
      Positioned.fromRect(
        rect: _box,
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(30)),
          child: switch ((filtered, flutters)) {
            (true, true) => ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                child: const SizedBox.expand(),
              ),
            ),
            (true, false) => _filter(sigma),
            (false, _) => const SizedBox.expand(),
          },
        ),
      ),
    ],
  ),
);

LiquidGlassBackdropFilterLayer _layer(WidgetTester tester) =>
    tester.layers.whereType<LiquidGlassBackdropFilterLayer>().single;
