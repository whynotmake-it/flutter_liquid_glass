import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';
import 'package:liquid_glass_renderer/src/rendering/running_under_flutter_test.dart';

import 'shared.dart';

const _view = Size(300, 200);
const _boundary = Key('boundary');

/// The layers that draw what they hold in a pass of its own.
final _passes = <String, Widget Function(Widget child)>{
  'a color filter': (child) => ColorFiltered(
    colorFilter: const ColorFilter.mode(Color(0x30FF0000), BlendMode.srcATop),
    child: child,
  ),
  'a shader mask': (child) => ShaderMask(
    shaderCallback: const LinearGradient(
      colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
    ).createShader,
    child: child,
  ),
  'a clip that saves a layer': (child) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    clipBehavior: Clip.antiAliasWithSaveLayer,
    child: child,
  ),
  'an opacity': (child) => Opacity(opacity: 0.8, child: child),
  // flutter_tester loses samples of a backdrop read inside another's pass,
  // other ones each time it runs. Metal does not.
  if (!runningUnderFlutterTest)
    'a frost': (child) => LiquidGlassBackdropFilter(
      effect: const LiquidGlassFilterEffect.frost(sigma: 4),
      child: child,
    ),
};

void main() {
  setUp(() => debugLiquidGlassReadsCopies = false);

  // The panel's corner lies at [corner], the glass always in one place.
  Widget scene(Widget Function(Widget) pass, Offset corner) => Directionality(
    textDirection: TextDirection.ltr,
    child: RepaintBoundary(
      key: _boundary,
      child: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: Color(0xFF204080))),
          Positioned.fromRect(
            rect: Rect.fromPoints(corner, const Offset(280, 180)),
            child: ClipRect(
              child: pass(
                Stack(
                  children: [
                    const Positioned.fill(
                      child: ColoredBox(color: Color(0xFFF0C040)),
                    ),
                    glassButton(100 - corner.dx, 100 - corner.dy),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  for (final MapEntry(key: name, value: pass) in _passes.entries) {
    testWidgets('glass in $name draws where it lies', (tester) async {
      useView(tester, _view);
      Future<List<int>> glassUnder(Offset corner) async {
        await tester.pumpWidget(scene(pass, corner));
        await tester.pump();
        final all = await boundaryPixels(tester, find.byKey(_boundary));
        return [
          for (var y = 95; y < 145; y++)
            ...all.sublist(4 * (y * 300 + 95), 4 * (y * 300 + 185)),
        ];
      }

      final atOrigin = await glassUnder(Offset.zero);
      expect(
        largestDifference(await glassUnder(const Offset(40, 60)), atOrigin),
        lessThanOrEqualTo(2),
      );
    }, skip: skipProperGlassTests);
  }

  testWidgets(
    'glass in a frost that stops reading a copy moves to its pass in '
    'that frame',
    (tester) async {
      useView(tester, _view);
      debugLiquidGlassReadsCopies = true;
      Widget page({required bool filtered}) => Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: Color(0xFF204080))),
            BackdropFilter(
              enabled: filtered,
              filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(40, 60, 0, 0),
                child: ClipRect(
                  child: LiquidGlassBackdropFilter(
                    effect: const LiquidGlassFilterEffect.frost(sigma: 4),
                    child: Stack(
                      children: [
                        const Positioned.fill(
                          child: ColoredBox(color: Color(0x40F0C040)),
                        ),
                        glassButton(60, 40),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      await tester.pumpWidget(page(filtered: false));
      await tester.pump();
      final glass = glassLayerOf(tester);
      expect(glass.planned, SiteReads.copy);

      await tester.pumpWidget(page(filtered: true));
      expect(glass.planned, SiteReads.backdrop);
      final first = glass.debugBackdropDraw;
      glass.markNeedsPaint();
      await tester.pump();
      expect(glass.debugBackdropDraw, first);
    },
    skip: skipProperGlassTests,
    tags: 'composer',
  );
}
