import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

const _key = ValueKey('screen');
const _glass = Rect.fromLTWH(40, 40, 120, 70);

const _clear = GlassOptics(
  refractionHeight: 0,
  refractionAmount: 0,
  blur: 0,
);

Widget _scene(GlassOptics settings, List<Rect> white) => Directionality(
  textDirection: TextDirection.ltr,
  child: RepaintBoundary(
    key: _key,
    child: Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFF000000))),
        for (final rect in white)
          Positioned.fromRect(
            rect: rect,
            child: const ColoredBox(color: Color(0xFFFFFFFF)),
          ),
        Positioned.fill(
          child: RawGlassLayer(
            settings: settings,
            defaultAppearance: appearanceWithoutLighting,
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: _glass,
                  child: const RawGlass(
                    appearance: GlassAppearance(
                      colorModel: GlassColorModel.direct(
                        brightness: Brightness.light,
                      ),
                    ),
                    shape: LiquidRoundedRectangle(radius: 35),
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

Future<RgbaImage> _pixels(
  WidgetTester tester,
  GlassOptics settings,
  List<Rect> white,
) async {
  await tester.pumpWidget(_scene(settings, white));
  await tester.pump();
  return boundaryImage(tester, find.byKey(_key));
}

void main() {
  testWidgets('a pull shows what lies just outside the glass inside its edge '
      'and leaves its middle in place', (tester) async {
    useView(tester, const Size(200, 150));
    // A stripe 2 to 6 px above the glass, and a mark on its center.
    const white = [
      Rect.fromLTWH(0, 34, 200, 4),
      Rect.fromLTWH(98, 73, 4, 4),
    ];
    final plain = await _pixels(tester, _clear, white);
    expect(plain.rgbaAt(100, 42).r, lessThan(10));
    expect(plain.rgbaAt(100, 75).r, greaterThan(245));

    final pulled = await _pixels(
      tester,
      _clear.copyWith(lens: const LiquidGlassLens(pull: 9, pullDepth: 36)),
      white,
    );
    // 2.5 px deep the glass reads 5.7 px farther out: the stripe.
    expect(pulled.rgbaAt(100, 42).r, greaterThan(200));
    // 20.5 px deep it reads 1.6 px farther out: the page under the glass.
    expect(pulled.rgbaAt(100, 60).r, lessThan(10));
    expect(pulled.rgbaAt(100, 75).r, greaterThan(245));
  }, skip: skipProperGlassTests);

  testWidgets('an aberration parts a line crossing the top edge blue to its '
      'left and red to its right, and one crossing the bottom the other way '
      'round', (tester) async {
    useView(tester, const Size(200, 150));
    const white = [Rect.fromLTWH(99, 0, 2, 150)];
    final plain = await _pixels(tester, _clear, white);
    expect(plain.rgbaAt(103, 46).r, lessThan(10));
    expect(plain.rgbaAt(96, 46).b, lessThan(10));
    expect(plain.rgbaAt(100, 46).r, greaterThan(245));

    final parted = await _pixels(
      tester,
      _clear.copyWith(
        lens: const LiquidGlassLens(aberration: 3, aberrationDepth: 30),
      ),
      white,
    );
    // 6.5 px under the top edge red reads up to 2.9 px to the left and
    // blue as far to the right.
    expect(parted.rgbaAt(103, 46).r, greaterThan(50));
    expect(parted.rgbaAt(103, 46).b, lessThan(10));
    expect(parted.rgbaAt(96, 46).b, greaterThan(50));
    expect(parted.rgbaAt(96, 46).r, lessThan(10));
    // 6.5 px over the bottom edge red reads to the right.
    expect(parted.rgbaAt(103, 103).b, greaterThan(50));
    expect(parted.rgbaAt(103, 103).r, lessThan(10));
    expect(parted.rgbaAt(96, 103).r, greaterThan(50));
    expect(parted.rgbaAt(96, 103).b, lessThan(10));
    // The line itself dims: each color reads mostly beside it.
    expect(parted.rgbaAt(100, 46).r, lessThan(200));
  }, skip: skipProperGlassTests);

  testWidgets('an aberration parts a line crossing the left end red below '
      'and blue above, and one crossing the right end the other way round', (
    tester,
  ) async {
    useView(tester, const Size(200, 150));
    const white = [Rect.fromLTWH(0, 74, 200, 2)];
    final parted = await _pixels(
      tester,
      _clear.copyWith(
        lens: const LiquidGlassLens(aberration: 3, aberrationDepth: 30),
      ),
      white,
    );
    // 6.5 px inside the left end red reads up to 2.9 px above.
    expect(parted.rgbaAt(46, 78).r, greaterThan(50));
    expect(parted.rgbaAt(46, 78).b, lessThan(10));
    expect(parted.rgbaAt(46, 71).b, greaterThan(50));
    expect(parted.rgbaAt(46, 71).r, lessThan(10));
    // 6.5 px inside the right end red reads below.
    expect(parted.rgbaAt(153, 78).b, greaterThan(50));
    expect(parted.rgbaAt(153, 78).r, lessThan(10));
    expect(parted.rgbaAt(153, 71).r, greaterThan(50));
    expect(parted.rgbaAt(153, 71).b, lessThan(10));
  }, skip: skipProperGlassTests);

  testWidgets('an aberration reads the page past the edge of the glass, so a '
      'white page stays white up to the rim', (tester) async {
    useView(tester, const Size(200, 150));
    const white = [Rect.fromLTWH(0, 0, 200, 150)];
    final parted = await _pixels(
      tester,
      _clear.copyWith(
        lens: const LiquidGlassLens(aberration: 3, aberrationDepth: 30),
      ),
      white,
    );
    // About 3 px inside the four arcs, and 1.5 px inside the top and the
    // left end.
    for (final (x, y) in [
      (52, 52),
      (148, 52),
      (52, 98),
      (148, 98),
      (100, 41),
      (41, 75),
    ]) {
      expect(parted.rgbaAt(x, y).r, greaterThan(245), reason: 'red at $x, $y');
      expect(parted.rgbaAt(x, y).b, greaterThan(245), reason: 'blue at $x, $y');
    }
  }, skip: skipProperGlassTests);
}
