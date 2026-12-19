import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/fake_glass_color.dart';
import 'package:liquid_glass_renderer/src/widgets/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

const _dpr = 2.0;
const _scene = Size(600, 200);

/// A 140 pt dark pill three times: next to a 40 pt pill in its layer, the
/// same while it starts to fade (FakeGlass then gives it a filter of its
/// own), and alone in its layer.
class _Pills extends StatelessWidget {
  const _Pills({required this.fake});

  final bool fake;

  static const _appearance = GlassAppearance(
    colorModel: Ios27RegularLook(
      brightness: Brightness.dark,
    ),
  );

  Widget _pill(double left, double size, {double visibility = 1}) => Positioned(
    left: left,
    top: 100 - size / 2,
    child: RawGlass(
      appearance: _appearance.copyWith(visibility: visibility),
      shape: const LiquidRoundedSuperellipse(radius: 20),
      child: SizedBox.square(dimension: size),
    ),
  );

  // The layer's own appearance is dark too, so FakeGlass paints its fully
  // visible pills with one shared filter, and a fading one with its own.
  Widget _layer(List<Widget> pills) => RawGlassLayer(
    fake: fake,
    defaultAppearance: _appearance,
    settings: const GlassOptics.ios27Regular(),
    child: Stack(children: pills),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    // A flat backdrop: blur and refraction leave it as it is, so the face
    // color is all the glass changes.
    color: const Color(0xFF8C8C8C),
    child: Stack(
      children: [
        Positioned.fill(child: _layer([_pill(10, 140), _pill(155, 40)])),
        Positioned.fill(
          child: _layer([_pill(210, 140, visibility: .99), _pill(355, 40)]),
        ),
        Positioned.fill(child: _layer([_pill(450, 140)])),
      ],
    ),
  );
}

void main() {
  // A shape wears the model of its own size (GlassColorModel.at),
  // whatever the sizes of the other shapes in its layer.
  for (final fake in [true, false]) {
    testWidgets(
      'a dark ${fake ? 'fake' : 'real'} pill looks the same whatever shares '
      'its layer',
      (tester) async {
        useView(tester, _scene * _dpr, pixelRatio: _dpr);
        final key = GlobalKey();
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: RepaintBoundary(
              key: key,
              child: _Pills(fake: fake),
            ),
          ),
        );
        await tester.pump();
        final image = await boundaryImage(
          tester,
          find.byKey(key),
          pixelRatio: _dpr,
        );

        List<int> pixel(double x, double y) {
          final (:r, :g, :b, a: _) = image.rgbaAt(
            (x * _dpr).round(),
            (y * _dpr).round(),
          );
          return [r, g, b];
        }

        final shared = pixel(80, 100);
        final fading = pixel(280, 100);
        final alone = pixel(520, 100);
        expect(shared, isNot(equals([0x8C, 0x8C, 0x8C])), reason: 'glass');
        for (var c = 0; c < 3; c++) {
          expect(
            (shared[c] - alone[c]).abs(),
            lessThanOrEqualTo(1),
            reason: 'channel $c: next to a small pill $shared, alone $alone',
          );
          // 1% of fade moves the face at most a level or two toward the
          // backdrop.
          expect(
            (shared[c] - fading[c]).abs(),
            lessThanOrEqualTo(2),
            reason: 'channel $c: visible $shared, starting to fade $fading',
          );
        }
      },
      skip: !fake && skipProperGlassTests,
    );
  }

  test('the FakeGlass filter takes its color from the appearance alone', () {
    const settings = GlassOptics.ios27Regular();
    List<double>? colorOf(double worn, double shortSide) {
      final effect = fakeGlassBackdropFilter(
        FakeGlassLook.of(settings),
        _Pills._appearance.wear(Size.square(worn)),
        devicePixelRatio: _dpr,
        shapeShortSide: shortSide,
      );
      expect(effect, isA<LiquidGlassFrostFilterEffect>());
      return (effect! as LiquidGlassFrostFilterEffect).colorMatrix;
    }

    // The blur follows the layer's size; the color follows the size the
    // appearance is worn at.
    expect(colorOf(140, 40), colorOf(140, 140));
    expect(colorOf(40, 140), colorOf(60, 140));
    expect(colorOf(40, 140), isNot(colorOf(140, 140)));
  });

  // A fully visible FakeGlass shape is painted with the layer's shared
  // filter; once it starts to fade it gets a filter of its own, which must
  // blur like the shared one did.
  testWidgets('a FakeGlass shape keeps its blur when it starts to fade', (
    tester,
  ) async {
    useView(tester, _scene * _dpr, pixelRatio: _dpr);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: _Pills(fake: true),
      ),
    );
    await tester.pump();
    final layers = tester
        .renderObjectList<RenderConsolidatedFakeGlassLayer>(
          find.byType(ConsolidatedFakeGlassLayer),
        )
        .toList();
    // The middle layer: the 140 pt pill fading next to a 40 pt pill.
    final fading = layers[1];
    expect(fading.debugSeparateFrosts, hasLength(1));
    final own = fading.debugSeparateFrosts.single!.sigma;
    expect(own, closeTo(fading.debugSharedFrost!.sigma, 0.01));
    // And the same blur as the first layer's fully visible pills.
    expect(own, closeTo(layers[0].debugSharedFrost!.sigma, 0.01));
  });
}
