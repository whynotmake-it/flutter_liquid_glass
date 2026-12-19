import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

const _key = ValueKey('screen');
const _glass = Rect.fromLTWH(30, 40, 200, 120);

Widget _scene(double shrink) => Directionality(
  textDirection: TextDirection.ltr,
  child: RepaintBoundary(
    key: _key,
    child: Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1E3A8A), Color(0xFFF59E0B)],
                end: Alignment.bottomRight,
                begin: Alignment.topLeft,
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: RawGlassLayer(
            settings: const GlassOptics.ios27Regular().copyWith(
              lens: LiquidGlassLens(shrink: shrink),
            ),
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: _glass,
                  child: const RawGlass(
                    shape: LiquidRoundedSuperellipse(radius: 24),
                    child: SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  ),
);

Future<RgbaImage> _pixels(WidgetTester tester, double shrink) async {
  await tester.pumpWidget(_scene(shrink));
  await tester.pump();
  return boundaryImage(tester, find.byKey(_key));
}

void main() {
  testWidgets('deep glass draws the same pixels with and without the shortcut '
      'past its bevel and rim', (tester) async {
    useView(tester, const Size(260, 200));
    // A shrink too small to see turns the shortcut off.
    final plain = await _pixels(tester, 0);
    final full = await _pixels(tester, 0.0005);
    var worst = 0;
    final inside = _glass.deflate(30);
    for (var y = inside.top.toInt(); y < inside.bottom; y++) {
      for (var x = inside.left.toInt(); x < inside.right; x++) {
        final a = plain.rgbaAt(x, y);
        final b = full.rgbaAt(x, y);
        for (final delta in [a.r - b.r, a.g - b.g, a.b - b.b]) {
          if (delta.abs() > worst) worst = delta.abs();
        }
      }
    }
    expect(worst, lessThanOrEqualTo(2));
    expect(plain.rgbaAt(130, 100).a, 255);
  }, skip: skipProperGlassTests);
}
