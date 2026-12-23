@Tags(['composer'])
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';
import 'package:liquid_glass_renderer/src/rendering/running_under_flutter_test.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_programs.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';

import 'shared.dart';

const _view = Size(300, 200);
const _panel = Rect.fromLTWH(20, 60, 260, 100);
const _boundary = Key('boundary');

// A page of stripes under a frosted panel that holds [inside], with [before]
// under the panel and [after] over it.
Widget _scene({
  List<Widget> inside = const [],
  List<Widget> before = const [],
  List<Widget> after = const [],
  bool frosted = true,
  double shift = 0,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: RepaintBoundary(
    key: _boundary,
    child: Stack(
      children: [
        for (var row = 0; row < 12; row++)
          Positioned(
            left: 0,
            right: 0,
            top: row * 20 + shift,
            height: 20,
            child: RepaintBoundary(
              child: ColoredBox(
                color: row.isEven
                    ? const Color(0xFF204080)
                    : const Color(0xFFF0C040),
              ),
            ),
          ),
        ...before,
        Positioned.fromRect(
          rect: _panel,
          child: ClipRect(
            child: BackdropFilter(
              enabled: frosted,
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: ColoredBox(color: Color(0x40FFFFFF)),
                  ),
                  ...inside,
                ],
              ),
            ),
          ),
        ),
        ...after,
      ],
    ),
  ),
);

// flutter_tester loses samples of a backdrop read inside another's pass, other
// ones each time it runs, so what such glass shows is checked on Metal alone.
final _drawsNestedReads = !runningUnderFlutterTest;

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);

  List<RenderLiquidGlassLayer> glasses(WidgetTester tester) => tester
      .allRenderObjects
      .whereType<RenderLiquidGlassLayer>()
      .toSet()
      .toList();

  Future<List<int>> pixels(WidgetTester tester, Widget scene) async {
    await tester.pumpWidget(scene);
    await tester.pump();
    return boundaryPixels(tester, find.byKey(_boundary));
  }

  // Glass over the panel shows what glass in it does, away from its edges.
  Future<int> fromGlassOver(
    WidgetTester tester,
    double left,
    double top,
  ) async {
    final inside = await pixels(
      tester,
      _scene(inside: [glassButton(left, top)]),
    );
    final over = await pixels(
      tester,
      _scene(after: [glassButton(_panel.left + left, _panel.top + top)]),
    );
    return largestDifference(inside, over);
  }

  for (final copies in [true, false]) {
    testWidgets('glass a backdrop filter holds reads what the filter drew, '
        'copies ${copies ? 'on' : 'off'}', (tester) async {
      debugLiquidGlassReadsCopies = copies;
      useView(tester, _view);
      await tester.pumpWidget(_scene(inside: [glassButton(40, 30)]));
      expect(
        glasses(tester).single.planned,
        copies ? SiteReads.backdrop : SiteReads.nothing,
      );
      if (!_drawsNestedReads) return;
      expect(await fromGlassOver(tester, 40, 30), lessThanOrEqualTo(2));
    }, skip: skipProperGlassTests);
  }

  testWidgets('glass before, in and after a backdrop filter reads what lies '
      'under each', (tester) async {
    useView(tester, _view);
    await tester.pumpWidget(
      _scene(
        before: [glassButton(30, 80)],
        inside: [glassButton(10, 30), glassButton(170, 30)],
        after: [glassButton(180, 130)],
      ),
    );
    final [before, first, second, after] = glasses(tester);
    expect(before.planned, SiteReads.copy);
    BackdropKey? keyOf(RenderLiquidGlassLayer glass) =>
        glass.debugBackdropFilterLayer!.backdropKey;
    expect(keyOf(first), same(keyOf(second)));
    expect(keyOf(after), isNot(same(keyOf(first))));
  }, skip: skipProperGlassTests);

  testWidgets('glass follows the page once a backdrop filter goes over it', (
    tester,
  ) async {
    useView(tester, _view);
    Widget scene({required bool frosted, double shift = 0}) => _scene(
      frosted: frosted,
      shift: shift,
      inside: [glassButton(40, 30)],
    );
    // The stripes repeat every 40 pixels.
    Future<List<int>> glassAt(double shift) async {
      final all = await pixels(tester, scene(frosted: true, shift: shift));
      return [
        for (var y = 95; y < 125; y++)
          ...all.sublist(4 * (y * 300 + 65), 4 * (y * 300 + 135)),
      ];
    }

    await tester.pumpWidget(scene(frosted: false));
    await tester.pump();
    expect(glasses(tester).single.planned, SiteReads.copy);
    await tester.pumpWidget(scene(frosted: true));
    expect(glasses(tester).single.planned, SiteReads.backdrop);
    if (!_drawsNestedReads) return;
    final still = await glassAt(0);
    expect(largestDifference(await glassAt(20), still), greaterThan(40));
    expect(largestDifference(await glassAt(40), still), lessThanOrEqualTo(4));
  }, skip: skipProperGlassTests);

  testWidgets("an app's shader filter in a backdrop filter draws where it "
      'lies', (tester) async {
    useView(tester, _view);
    await tester.pumpWidget(
      _scene(
        inside: [
          Positioned(
            left: 20,
            top: 30,
            width: 80,
            height: 40,
            child: LiquidGlassBackdropFilter(
              effect: LiquidGlassFilterEffect.shader(
                GlassShaderPrograms.cached(ShaderProgram.backdropFrost.key)!,
                reach: 6,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.layers
          .whereType<LiquidGlassBackdropFilterLayer>()
          .single
          .shaderRect,
      const Rect.fromLTWH(20, 30, 80, 40),
    );
  }, skip: skipProperGlassTests);
}
