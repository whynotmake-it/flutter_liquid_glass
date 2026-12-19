import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';

import 'hosted_band.dart';

const _hardBand = LiquidGlassFrostBand.hard(
  sigma: _sigma,
  edge: AxisDirection.up,
  fadeColor: Color(0x80FFFFFF),
  lineColor: Color(0x1A000000),
  saturation: 1.25,
  lighten: 0.03,
);

void main() {
  testWidgets('a band frosts at half resolution where that costs a little '
      'more blur, at the pixel ratio of its view', (tester) async {
    addTearDown(tester.view.reset);
    Future<LiquidGlassBackdropFilterLayer> band(double ratio) async {
      tester.view.devicePixelRatio = ratio;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 300,
              height: 60,
              child: HostedBand(_hardBand),
            ),
          ),
        ),
      );
      return tester
          .renderObject<RenderHostedBand>(find.byType(HostedBand))
          .backdropFilterLayer!;
    }

    // Impeller's blur falls short of the sigma it is asked for, so the band
    // asks for that much more.
    const asked = _sigma / ImpellerBlur.deliveredFraction;
    final pixel = await band(_pixel6aDevicePixelRatio);
    expect((pixel.effect as LiquidGlassFrostBand).sigma, _sigma);
    final frost = pixel.resolved!.frost!;
    expect(frost.sigma, greaterThan(asked * 1.05));
    expect(frost.sigma, lessThan(asked * 1.12));

    final iphone = await band(3);
    expect(iphone.resolved!.frost!.sigma, moreOrLessEquals(asked));
  });
}

const _pixel6aDevicePixelRatio = 2.625;

// A sigma that a Pixel 6a's ratio blurs just short of half resolution and
// an iPhone's past it.
const _sigma = 1.7;
