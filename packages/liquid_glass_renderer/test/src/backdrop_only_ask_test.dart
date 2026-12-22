import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/backdrop_filter_ask.dart';
import 'package:liquid_glass_renderer/src/composer/copy_frost.dart';
import 'package:liquid_glass_renderer/src/composer/site_placement.dart';
import 'package:liquid_glass_renderer/src/painting/frost_dissolve.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/plan/band_look.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';

import 'shared.dart';

void main() {
  test('a backdrop filter no copy can replay asks for the backdrop alone, '
      'scaled or turned', () {
    for (final (toScreen, cause) in [
      (Matrix4.diagonal3Values(2, 2, 1), LiquidGlassBackdropCause.scaled),
      (Matrix4.rotationZ(0.3), LiquidGlassBackdropCause.turned),
    ]) {
      final ask = backdropFilterAsk(
        clip: const Rect.fromLTWH(0, 0, 100, 40),
        at: SitePlacement(toScreen),
        filter: (
          filter: ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
          frost: null,
          color: null,
          reach: 12,
        ),
        devicePixelRatio: 3,
        blendMode: BlendMode.srcOver,
      );
      expect(ask.backdropOnly, cause, reason: '$cause');
    }
    final shifted = backdropFilterAsk(
      clip: const Rect.fromLTWH(0, 0, 100, 40),
      at: SitePlacement(Matrix4.translationValues(10, 20, 0)),
      filter: (
        filter: ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
        frost: null,
        color: null,
        reach: 12,
      ),
      devicePixelRatio: 3,
      blendMode: BlendMode.srcOver,
    );
    expect(shifted.backdropOnly, isNull);
  });

  test('a color filter drawn over its backdrop asks for a copy where it is '
      'scaled, and for the backdrop alone where it is turned', () {
    const color = ui.ColorFilter.matrix(<double>[
      0.5, 0.3, 0.2, 0, 20, //
      0.1, 0.6, 0.2, 0, -10, //
      0.3, 0.3, 0.3, 0, 5, //
      0, 0, 0, 1, 0, //
    ]);
    const filter = (filter: color, frost: null, color: color, reach: 0.0);
    final scaled = backdropFilterAsk(
      clip: const Rect.fromLTWH(0, 0, 100, 40),
      at: SitePlacement(
        Matrix4.diagonal3Values(2, 2, 1)..setTranslationRaw(10, 20, 0),
      ),
      filter: filter,
      devicePixelRatio: 3,
      blendMode: BlendMode.srcOver,
    );
    expect(scaled.backdropOnly, isNull);
    expect(scaled.drawn, const Rect.fromLTWH(10, 20, 200, 80));
    expect(scaled.reads, scaled.drawn);
    final turned = backdropFilterAsk(
      clip: const Rect.fromLTWH(0, 0, 100, 40),
      at: SitePlacement(Matrix4.rotationZ(0.3)),
      filter: filter,
      devicePixelRatio: 3,
      blendMode: BlendMode.srcOver,
    );
    expect(turned.backdropOnly, LiquidGlassBackdropCause.turned);
  });

  testWidgets('a frost or a band the shader draws asks for a copy under a '
      'scale of both axes alike, as wide as the scale makes it, or nearly '
      'alike, by the mean of the two, and for the backdrop alone under axes '
      'scaled further apart', (tester) async {
    await tester.runAsync(precacheLiquidGlass);
    final filter = (
      filter: ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
      frost: backdropFrost(sigma: 4),
      color: null,
      reach: 12.0,
    );
    const band = LiquidGlassFrostBand.soft(
      sigma: 4,
      edge: AxisDirection.up,
      fadeColor: Color(0x40FFFFFF),
      fadeStart: 0.5,
    );
    SiteAsk ask(Matrix4 toScreen, {bool asBand = false}) => backdropFilterAsk(
      clip: const Rect.fromLTWH(0, 0, 100, 40),
      at: SitePlacement(toScreen),
      filter: filter,
      devicePixelRatio: 3,
      blendMode: BlendMode.srcOver,
      band: asBand
          ? (shown, scale) => BandLook(
              band: band.scaledBy(scale),
              dissolve: FrostDissolve.none,
              shown: shown,
              devicePixelRatio: 3,
            )
          : null,
    );
    final toScreen = Matrix4.diagonal3Values(2, 2, 1)
      ..setTranslationRaw(10, 20, 0);
    final scaled = ask(toScreen);
    final wide = frostNeed(8, devicePixelRatio: 3)!;
    expect(scaled.backdropOnly, isNull);
    expect(scaled.drawn, const Rect.fromLTWH(10, 20, 200, 80));
    expect(scaled.look.need, wide);
    expect(scaled.reads, scaled.drawn.inflate(wide.reachAt(3)));
    expect(
      ask(Matrix4.diagonal3Values(2, 1, 1)).backdropOnly,
      LiquidGlassBackdropCause.scaled,
    );
    final scaledBand = ask(toScreen, asBand: true);
    final role = scaledBand.role! as BandSiteRole;
    expect(role.look.band.sigma, 8);
    expect(role.look.shown, scaledBand.drawn);
    expect(
      scaledBand.look.need,
      bandNeed(band.scaledBy(2), devicePixelRatio: 3),
    );
    expect(
      ask(
        Matrix4.diagonal3Values(2, 1, 1),
        asBand: true,
      ).backdropOnly,
      LiquidGlassBackdropCause.scaled,
    );
    final stretched = Matrix4.diagonal3Values(1.25, 1, 1);
    final mean = sqrt(1.25);
    final stretchedFrost = ask(stretched);
    expect(stretchedFrost.backdropOnly, isNull);
    expect(stretchedFrost.drawn, const Rect.fromLTWH(0, 0, 125, 40));
    expect(
      stretchedFrost.look.need,
      frostNeed(4 * mean, devicePixelRatio: 3),
    );
    final stretchedBand = ask(stretched, asBand: true);
    expect(stretchedBand.backdropOnly, isNull);
    expect(
      (stretchedBand.role! as BandSiteRole).look.band.sigma,
      closeTo(4 * mean, 1e-9),
    );
    expect(
      ask(Matrix4.diagonal3Values(1.27, 1, 1)).backdropOnly,
      LiquidGlassBackdropCause.scaled,
    );
  }, skip: skipProperGlassTests);

  test('an app shader asks for the backdrop alone under a scale or a turn, '
      'or composited otherwise than over, and says which', () {
    SiteAsk ask(Matrix4 toScreen, BlendMode blendMode) => shaderFilterAsk(
      clip: const Rect.fromLTWH(0, 0, 100, 40),
      at: SitePlacement(toScreen),
      reach: 4,
      blendMode: blendMode,
    );
    expect(
      ask(
        Matrix4.translationValues(10, 20, 0),
        BlendMode.srcOver,
      ).backdropOnly,
      isNull,
    );
    expect(
      ask(
        Matrix4.translationValues(10, 20, 0),
        BlendMode.multiply,
      ).backdropOnly,
      LiquidGlassBackdropCause.blendMode,
    );
    expect(
      ask(
        Matrix4.diagonal3Values(2, 2, 1),
        BlendMode.srcOver,
      ).backdropOnly,
      LiquidGlassBackdropCause.scaled,
    );
    expect(
      ask(
        Matrix4.rotationZ(0.3),
        BlendMode.srcOver,
      ).backdropOnly,
      LiquidGlassBackdropCause.turned,
    );
  });
}
