@Tags(['macos_pixels'])
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

const _key = ValueKey('solid');
const _view = Size(300, 200);
const _gray = Color(0xFF7A8290);

Widget _scene(LiquidGlassBackdrop backdrop) => Directionality(
  textDirection: TextDirection.ltr,
  child: RepaintBoundary(
    key: _key,
    child: SizedBox.fromSize(
      size: _view,
      child: ColoredBox(
        color: _gray,
        child: RawGlassLayer(
          settings: const GlassOptics.ios27Regular(),
          backdrop: backdrop,
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: const Rect.fromLTWH(40, 50, 200, 90),
                child: const RawGlass(
                  shape: LiquidRoundedSuperellipse(radius: 30),
                  child: SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

Future<Uint8List> _render(
  WidgetTester tester,
  LiquidGlassBackdrop backdrop,
) async {
  useView(tester, _view);
  await tester.pumpWidget(_scene(backdrop));
  await tester.pump();
  return boundaryPixels(tester, find.byKey(_key));
}

void main() {
  testWidgets('glass over a solid backdrop paints what reading it draws', (
    tester,
  ) async {
    // flutter_tester renders a process's first backdrop filter reliably
    // only: the reference reads the backdrop first.
    final reading = await _render(tester, const LiquidGlassBackdrop.read());
    final layer = glassLayerOf(tester);
    expect(layer.debugBackdropFilterLayer, isNotNull);

    final solid = await _render(tester, const LiquidGlassBackdrop.solid(_gray));
    expect(layer.debugBackdropFilterLayer, isNull);
    expect(largestDifference(reading, solid), lessThanOrEqualTo(1));

    // The glass shades the declared color, not what lies behind it.
    final other = await _render(
      tester,
      const LiquidGlassBackdrop.solid(Color(0xFF203040)),
    );
    expect(largestDifference(reading, other), greaterThan(32));
  }, skip: skipProperGlassTests);
}
