import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';

const _fade = Color(0x80102030);
const _line = Color(0x40FFFFFF);
const _clip = Rect.fromLTWH(10, 100, 300, 80);

LiquidGlassFrostBand _hard(
  AxisDirection edge, {
  double saturation = 1.25,
  double brightness = 0.05,
  double presence = 1,
}) => LiquidGlassFrostBand.hard(
  sigma: 2,
  edge: edge,
  fade: _fade,
  line: _line,
  saturation: saturation,
  lighten: brightness,
  presence: presence,
);

LiquidGlassFrostBand _soft(AxisDirection edge, {double fadeStart = 0.25}) =>
    LiquidGlassFrostBand.soft(
      sigma: 1.5,
      edge: edge,
      fade: _fade,
      fadeStart: fadeStart,
    );

// Not a constant, so that two effects built from it are not one canonical
// instance.
final _three = double.parse('3');

void main() {
  group('a backdrop filter', () {
    test('equals one of the same kind and numbers, and no other', () {
      final blur = ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3);
      expect(
        LiquidGlassFilterEffect.image(blur, reach: 3),
        LiquidGlassFilterEffect.image(blur, reach: 3),
      );
      expect(
        LiquidGlassFilterEffect.image(blur, reach: 3),
        isNot(LiquidGlassFilterEffect.image(blur, reach: 0)),
      );
      expect(
        LiquidGlassFilterEffect.frost(sigma: _three),
        LiquidGlassFilterEffect.frost(sigma: _three),
      );
      expect(
        LiquidGlassFilterEffect.frost(sigma: _three),
        isNot(LiquidGlassFilterEffect.frost(sigma: _three + 1)),
      );
      expect(_hard(AxisDirection.up), _hard(AxisDirection.up));
      expect(_hard(AxisDirection.up), isNot(_hard(AxisDirection.down)));
      expect(
        _hard(AxisDirection.up),
        isNot(_hard(AxisDirection.up, presence: 0.5)),
      );
      expect(_soft(AxisDirection.up), _soft(AxisDirection.up));
      expect(
        _soft(AxisDirection.up),
        isNot(_soft(AxisDirection.up, fadeStart: 0.5)),
      );
      expect(_soft(AxisDirection.up), isNot(_hard(AxisDirection.up)));
    });

    test('a band that does not blur resolves to its color alone', () {
      const band = LiquidGlassFrostBand.hard(
        sigma: 0,
        edge: AxisDirection.up,
        fade: _fade,
        line: _line,
        saturation: 1.25,
        lighten: 0.1,
      );
      final resolved = resolveBackdropEffect(band, devicePixelRatio: 3)!;
      expect(resolved.frost, isNull);
      expect(resolved.reach, 0);
      expect(resolved.filter, isA<ui.ColorFilter>());
    });

    test('a band that neither blurs nor colors leaves its backdrop', () {
      LiquidGlassFrostBand band({required double saturation}) =>
          LiquidGlassFrostBand.hard(
            sigma: 0,
            edge: AxisDirection.up,
            fade: _fade,
            line: _line,
            saturation: saturation,
            lighten: 0,
            presence: 0.5,
          );
      expect(backdropEffectLeavesBackdrop(band(saturation: 1)), isTrue);
      expect(backdropEffectLeavesBackdrop(band(saturation: 1.25)), isFalse);
      expect(
        LiquidGlassBackdropFilterLayer(
          effect: band(saturation: 1),
          clip: const Rect.fromLTWH(0, 0, 10, 10),
        ).leavesBackdrop,
        isTrue,
      );
    });

    test('a band that leaves its backdrop keeps its layer as its presence '
        'steps', () {
      LiquidGlassFrostBand band({double saturation = 1, double presence = 1}) =>
          LiquidGlassFrostBand.hard(
            sigma: 0,
            edge: AxisDirection.up,
            fade: _fade,
            line: _line,
            saturation: saturation,
            lighten: 0,
            presence: presence,
          );
      TestWidgetsFlutterBinding.ensureInitialized();
      final layer = LiquidGlassBackdropFilterLayer(
        effect: band(presence: 0.5),
        clip: const Rect.fromLTWH(0, 0, 10, 10),
      );
      layer.buildScene(ui.SceneBuilder()).dispose();
      expect(layer.debugSubtreeNeedsAddToScene, isFalse);
      layer.effect = band(presence: 0.6);
      expect(layer.debugSubtreeNeedsAddToScene, isFalse);
      layer.effect = band(saturation: 1.25, presence: 0.6);
      expect(layer.debugSubtreeNeedsAddToScene, isTrue);
      layer.dispose();
    });

    test('a band whose frost holds through a new fade or line makes no new '
        'filter', () {
      final layer = LiquidGlassBackdropFilterLayer(
        effect: _hard(AxisDirection.up),
        clip: const Rect.fromLTWH(0, 0, 10, 10),
      );
      final made = GlassWork.filters;
      layer.effect = const LiquidGlassFrostBand.hard(
        sigma: 2,
        edge: AxisDirection.up,
        fade: Color(0x80FF0000),
        line: _line,
        saturation: 1.25,
        lighten: 0.05,
      );
      expect(GlassWork.filters, made);
    });

    test('prints as the factory that builds it', () {
      expect(
        '${LiquidGlassFilterEffect.frost(sigma: _three)}',
        'LiquidGlassFilterEffect.frost(sigma: 3.0)',
      );
      expect(
        '${_soft(AxisDirection.up)}',
        startsWith('LiquidGlassFrostBand.soft(sigma: 1.5, '),
      );
      expect(
        '${_hard(AxisDirection.up)}',
        startsWith('LiquidGlassFrostBand.hard(sigma: 2.0, '),
      );
    });
  });

  group('a soft band', () {
    test('is whole from its edge to fadeStart and gone at its far side', () {
      expect(
        _soft(AxisDirection.up).fadeRows(_clip),
        (whole: 120.0, gone: 180.0),
      );
      expect(
        _soft(AxisDirection.down).fadeRows(_clip),
        (whole: 160.0, gone: 100.0),
      );
    });

    test('has no hairline and leaves the color under it', () {
      final band = _soft(AxisDirection.up);
      final (start, end) = band.lineRows(_clip, 2);
      expect(start, end);
      expect(band.drawnLine.a, 0);
      expect(band.colorMatrix, isNull);
    });

    test('paints a gradient over all of its rect', () {
      expect(
        (Canvas canvas) => _soft(
          AxisDirection.up,
        ).paintOver(canvas, _clip, devicePixelRatio: 2),
        paints..something(
          (method, arguments) =>
              method == #drawRect &&
              arguments[0] == _clip &&
              (arguments[1] as Paint).shader != null,
        ),
      );
    });
  });

  group('a hard band', () {
    test('is whole all over', () {
      expect(_hard(AxisDirection.up).fadeRows(_clip), isNull);
    });

    test('keeps a hairline one device pixel wide away from its edge', () {
      expect(_hard(AxisDirection.up).lineRows(_clip, 2), (179.5, 180.0));
      expect(_hard(AxisDirection.down).lineRows(_clip, 2), (100.0, 100.5));
    });

    test('paints its fade and, beside it, the hairline over the fade', () {
      final line = Color.alphaBlend(_line, _fade);
      expect(
        (Canvas canvas) => _hard(
          AxisDirection.up,
        ).paintOver(canvas, _clip, devicePixelRatio: 2),
        paints
          ..rect(rect: const Rect.fromLTRB(10, 100, 310, 179.5), color: _fade)
          ..rect(rect: const Rect.fromLTRB(10, 179.5, 310, 180), color: line),
      );
      expect(
        (Canvas canvas) => _hard(
          AxisDirection.down,
        ).paintOver(canvas, _clip, devicePixelRatio: 2),
        paints
          ..rect(rect: const Rect.fromLTRB(10, 100.5, 310, 180), color: _fade)
          ..rect(rect: const Rect.fromLTRB(10, 100, 310, 100.5), color: line),
      );
    });

    test('changes the color only by what it was given', () {
      expect(
        _hard(AxisDirection.up, saturation: 1, brightness: 0).colorMatrix,
        isNull,
      );
      final matrix = _hard(AxisDirection.up, presence: 0.5).colorMatrix!;
      expect(matrix, hasLength(20));
      expect(matrix[18], 0.5);
      expect(matrix[4], 0.05 * 255);
    });
  });
}
