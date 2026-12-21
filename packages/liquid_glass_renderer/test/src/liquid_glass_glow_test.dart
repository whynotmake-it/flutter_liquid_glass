import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/rendering/debug.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'plan_watch.dart';
import 'shared.dart';

const _key = ValueKey('glow');
const _view = Size(260, 180);
const _glass = Rect.fromLTWH(30, 40, 200, 100);
final _spot = _glass.topLeft + _glow.center;
const _gray = Color(0xFF808080);
const _shape = LiquidRoundedSuperellipse(radius: 20);

const _glow = LiquidGlassGlow(
  center: Offset(50, 50),
  sigma: 20,
  gain: 0.5,
  wash: 0.1,
);

LiquidGlassShapeFrame _frame(LiquidGlassGlow? glow, {double visibility = 1}) =>
    LiquidGlassShapeFrame(shape: _shape, glow: glow, visibility: visibility);

Widget _scene(
  List<(Rect, ValueListenable<LiquidGlassShapeFrame>)> glass, {
  bool fake = false,
  GlassOptics settings = const GlassOptics.ios27Regular(),
  LiquidGlassField? field,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: RepaintBoundary(
      key: _key,
      child: SizedBox.fromSize(
        size: _view,
        child: ColoredBox(
          color: _gray,
          child: RawGlassLayer(
            settings: settings,
            field: field,
            fake: fake,
            // A paint over a solid color: no backdrop filter, so every
            // render of the process draws.
            backdrop: const LiquidGlassBackdrop.solid(_gray),
            child: Stack(
              children: [
                for (final (rect, frame) in glass)
                  Positioned.fromRect(
                    rect: rect,
                    child: RawGlass.live(
                      frame: frame,
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  ),
);

Future<Uint8List> _render(
  WidgetTester tester,
  List<(Rect, ValueListenable<LiquidGlassShapeFrame>)> glass, {
  bool fake = false,
  GlassOptics settings = const GlassOptics.ios27Regular(),
  LiquidGlassField? field,
}) async {
  useView(tester, _view);
  await tester.pumpWidget(
    _scene(glass, fake: fake, settings: settings, field: field),
  );
  await tester.pump();
  return boundaryPixels(tester, find.byKey(_key));
}

(double, double, double) _at(Uint8List rgba, Offset p) {
  final i = (p.dy.toInt() * _view.width.toInt() + p.dx.toInt()) * 4;
  return (rgba[i] / 255, rgba[i + 1] / 255, rgba[i + 2] / 255);
}

void _expectClose(
  (double, double, double) actual,
  (double, double, double) expected,
  String reason,
) {
  expect(actual.$1, closeTo(expected.$1, 3 / 255), reason: '$reason red');
  expect(actual.$2, closeTo(expected.$2, 3 / 255), reason: '$reason green');
  expect(actual.$3, closeTo(expected.$3, 3 / 255), reason: '$reason blue');
}

void _expectWithin(
  (double, double, double) actual,
  (double, double, double) expected,
  double bound,
  String reason,
) {
  expect(actual.$1, closeTo(expected.$1, bound + 1e-9), reason: '$reason red');
  expect(
    actual.$2,
    closeTo(expected.$2, bound + 1e-9),
    reason: '$reason green',
  );
  expect(
    actual.$3,
    closeTo(expected.$3, bound + 1e-9),
    reason: '$reason blue',
  );
}

void main() {
  testWidgets('a glow lights the glass as its CPU reference does', (
    tester,
  ) async {
    final plain = await _render(tester, [
      (_glass, ValueNotifier(_frame(null))),
    ]);
    final lit = await _render(tester, [(_glass, ValueNotifier(_frame(_glow)))]);

    for (final p in [
      _spot,
      const Offset(100, 100),
      const Offset(200, 90),
      const Offset(60, 120),
    ]) {
      _expectClose(
        _at(lit, p),
        _shade(_glow, _spot, p + const Offset(0.5, 0.5), _at(plain, p)),
        '$p',
      );
    }
    expect(
      _at(lit, _spot).$1,
      greaterThan(_at(lit, const Offset(200, 90)).$1),
      reason: 'the spot is brighter than the wash alone',
    );
    for (final p in const [Offset(10, 10), Offset(245, 90), Offset(130, 160)]) {
      expect(_at(lit, p), _at(plain, p), reason: '$p is outside the glass');
    }
  }, skip: skipProperGlassTests);

  testWidgets('a glow moves with its shape', (tester) async {
    final frame = ValueNotifier(_frame(_glow));
    addTearDown(frame.dispose);
    final before = await _render(tester, [(_glass, frame)]);
    const shift = Offset(10, 6);
    await tester.pumpWidget(_scene([(_glass.shift(shift), frame)]));
    await tester.pump();
    final after = await boundaryPixels(tester, find.byKey(_key));

    for (final p in [_spot, const Offset(100, 100), const Offset(60, 120)]) {
      _expectClose(_at(after, p + shift), _at(before, p), '$p');
    }
  }, skip: skipProperGlassTests);

  testWidgets('a glow lights only its own shape', (tester) async {
    const left = Rect.fromLTWH(20, 40, 100, 100);
    const right = Rect.fromLTWH(140, 40, 100, 100);
    final plain = await _render(tester, [
      (left, ValueNotifier(_frame(null))),
      (right, ValueNotifier(_frame(null))),
    ]);
    final lit = await _render(tester, [
      (left, ValueNotifier(_frame(_glow))),
      (right, ValueNotifier(_frame(null))),
    ]);

    expect(
      _at(lit, const Offset(70, 90)).$1,
      greaterThan(_at(plain, const Offset(70, 90)).$1),
    );
    for (final p in const [Offset(150, 50), Offset(190, 90)]) {
      expect(_at(lit, p), _at(plain, p), reason: '$p is on the other shape');
    }
  }, skip: skipProperGlassTests);

  testWidgets('a glow leaves the other glass in its box unlit', (
    tester,
  ) async {
    const other = Rect.fromLTWH(20, 40, 100, 100);
    const oval = Rect.fromLTWH(100, 40, 110, 100);
    LiquidGlassShapeFrame ovalFrame(LiquidGlassGlow? glow) =>
        LiquidGlassShapeFrame(shape: const LiquidOval(), glow: glow);
    final plain = await _render(tester, [
      (other, ValueNotifier(_frame(null))),
      (oval, ValueNotifier(ovalFrame(null))),
    ]);
    final lit = await _render(tester, [
      (other, ValueNotifier(_frame(null))),
      (oval, ValueNotifier(ovalFrame(_glow))),
    ]);

    expect(
      _at(lit, const Offset(155, 90)).$1,
      greaterThan(_at(plain, const Offset(155, 90)).$1),
    );
    for (final p in const [Offset(105, 52), Offset(105, 128)]) {
      _expectClose(_at(lit, p), _at(plain, p), '$p is outside the oval');
    }
  }, skip: skipProperGlassTests);

  test('the fence of a glow holds its outline', () {
    for (final (shape, size) in const [
      (LiquidRoundedSuperellipse(radius: 20), Size(200, 100)),
      (LiquidRoundedSuperellipse.capsule, Size(300, 62)),
      (LiquidRoundedSuperellipse.capsule, Size(62, 62)),
      (LiquidRoundedSuperellipse.capsule, Size(83, 62)),
      (LiquidRoundedSuperellipse.vertical(top: 30, bottom: 10), Size(120, 90)),
      (LiquidRoundedRectangle(radius: 16), Size(100, 44)),
      (LiquidOval(), Size(110, 62)),
    ]) {
      final corners = shape.fenceCornersIn(size);
      final fence = RRect.fromRectAndRadius(Offset.zero & size, corners);
      for (final metric
          in shape.getOuterPath(Offset.zero & size).computeMetrics()) {
        for (var d = 0.0; d < metric.length; d += 0.25) {
          final p = metric.getTangentForOffset(d)!.position;
          expect(
            fence.inflate(0.01).contains(p),
            isTrue,
            reason: '$shape at $size: $p',
          );
        }
      }
    }
  });

  testWidgets('a glow painted over a field stays inside its edge', (
    tester,
  ) async {
    debugGlassGlowsInShader = false;
    addTearDown(() => debugGlassGlowsInShader = true);
    final field = LiquidGlassField.fromPath(
      Path()..addOval(Rect.fromCircle(center: _spot, radius: 45)),
    );
    final plain = await _render(tester, [
      (_glass, ValueNotifier(_frame(null))),
    ], field: field);
    final lit = await _render(tester, [
      (_glass, ValueNotifier(_frame(_glow))),
    ], field: field);

    expect(_at(lit, _spot).$1, greaterThan(_at(plain, _spot).$1));
    for (final p in [
      _glass.center + const Offset(60, 0),
      _spot + const Offset(50, 0),
      _spot + const Offset(-40, -40),
    ]) {
      expect(_at(lit, p), _at(plain, p), reason: '$p is outside the body');
    }
  });

  testWidgets('fake glass lights its shape', (tester) async {
    final plain = await _render(tester, [
      (_glass, ValueNotifier(_frame(null))),
    ], fake: true);
    final lit = await _render(tester, [
      (_glass, ValueNotifier(_frame(_glow))),
    ], fake: true);

    expect(
      _at(lit, _spot).$1,
      greaterThan(_at(lit, const Offset(200, 90)).$1),
    );
    expect(
      _at(lit, const Offset(200, 90)).$1,
      greaterThan(_at(plain, const Offset(200, 90)).$1),
    );
    for (final p in const [Offset(10, 10), Offset(245, 90)]) {
      expect(_at(lit, p), _at(plain, p), reason: '$p is outside the glass');
    }
  });

  test('a glow without a wash or a spot draws nothing', () {
    expect(
      DrawnGlow.of(const LiquidGlassGlow(gain: 1)),
      isNull,
    );
    expect(DrawnGlow.of(const LiquidGlassGlow(sigma: 12)), isNull);
    expect(DrawnGlow.of(const LiquidGlassGlow()), isNull);
    expect(DrawnGlow.of(const LiquidGlassGlow(wash: 0.1)), isNotNull);
    expect(DrawnGlow.of(const LiquidGlassGlow(sigma: 12, gain: 1)), isNotNull);
    expect(DrawnGlow.of(null), isNull);
  });

  testWidgets(
    'a glow that moves reaches the retained glass without a '
    'repaint',
    _movesWithoutRepaint,
    skip: skipProperGlassTests,
  );

  testWidgets(
    'a glow that moves reaches glass drawn from a copy without a repaint',
    (tester) async {
      debugLiquidGlassReadsCopies = true;
      addTearDown(() => debugLiquidGlassReadsCopies = false);
      await _movesWithoutRepaint(tester);
      expect(glassLayerOf(tester).rig.hasSlot, isTrue);
    },
    tags: ['composer'],
    skip: skipProperGlassTests,
  );

  testWidgets('the shader lights a glow as its picture does', (tester) async {
    Future<(Uint8List, RenderLiquidGlassLayer)> render({
      required bool inShader,
    }) async {
      debugGlassGlowsInShader = inShader;
      addTearDown(() => debugGlassGlowsInShader = true);
      await tester.pumpWidget(const SizedBox());
      final pixels = await _render(tester, [
        (_glass, ValueNotifier(_frame(_glow))),
      ]);
      return (pixels, glassLayerOf(tester));
    }

    final (shaded, shader) = await render(inShader: true);
    expect(shader.debugBackdropDraw.glows.count, 1);
    expect(shader.debugGlowsPicture, isNull, reason: 'no picture of glows');
    final (painted, picture) = await render(inShader: false);
    expect(picture.debugBackdropDraw.glows.count, 0);
    expect(picture.debugGlowsPicture, isNotNull);

    for (final p in [
      _spot,
      const Offset(100, 100),
      const Offset(200, 90),
      const Offset(60, 120),
    ]) {
      _expectWithin(_at(shaded, p), _at(painted, p), 1 / 255, '$p');
    }
    // The shader lights the glass's own color before its rim's alpha lays
    // it over the backdrop, where the picture lights both: at most
    // a (1 - a) |C - B| (m - 1) apart.
    for (final p in const [Offset(30, 90), Offset(229, 90), Offset(130, 40)]) {
      _expectWithin(_at(shaded, p), _at(painted, p), 0.12, 'rim $p');
    }
  }, skip: skipProperGlassTests);

  testWidgets('glows past the shader slots are painted over the glass', (
    tester,
  ) async {
    const glow = LiquidGlassGlow(
      center: Offset(20, 20),
      sigma: 8,
      gain: 0.5,
      wash: 0.1,
    );
    final shapes = [
      for (var i = 0; i <= glowSlotCount; i++)
        Rect.fromLTWH(10 + 50.0 * i, 70, 40, 40),
    ];
    final plain = await _render(tester, [
      for (final rect in shapes) (rect, ValueNotifier(_frame(null))),
    ]);
    final lit = await _render(tester, [
      for (final rect in shapes) (rect, ValueNotifier(_frame(glow))),
    ]);
    final layer = glassLayerOf(tester);

    final glows = layer.debugBackdropDraw.glows;
    expect(glows.count, glowSlotCount);
    final slot = laneBlockFloats(GlowLane.values);
    for (var i = 0; i < glowSlotCount; i++) {
      expect(
        glows.floats[i * slot],
        closeTo(shapes[i].left + glow.center.dx, 0.01),
        reason: 'slot $i lights shape $i',
      );
    }
    expect(layer.debugGlowsPicture, isNotNull);
    for (final rect in shapes) {
      final spot = rect.topLeft + glow.center;
      _expectClose(
        _at(lit, spot),
        _shade(glow, spot, spot + const Offset(0.5, 0.5), _at(plain, spot)),
        '$rect',
      );
    }
  }, skip: skipProperGlassTests);

  testWidgets('a glow fades with the visibility of its shape', (tester) async {
    const visibility = 0.5;
    Future<Uint8List> render(LiquidGlassGlow? glow, {required bool inShader}) {
      debugGlassGlowsInShader = inShader;
      addTearDown(() => debugGlassGlowsInShader = true);
      return _render(tester, [
        (_glass, ValueNotifier(_frame(glow, visibility: visibility))),
      ], settings: const GlassOptics.ios27Regular(blur: 0));
    }

    final plain = await render(null, inShader: true);
    final shaded = await render(_glow, inShader: true);
    await tester.pumpWidget(const SizedBox());
    final painted = await render(_glow, inShader: false);

    for (final p in [_spot, const Offset(100, 100), const Offset(200, 90)]) {
      final (r, g, b) = _at(plain, p);
      final d = p + const Offset(0.5, 0.5) - _spot;
      final m =
          1 +
          _glow.gain *
              math.exp(-d.distanceSquared / (2 * _glow.sigma * _glow.sigma));
      final multiplier = m / (m - visibility * (m - 1));
      double channel(double c) =>
          math.min((c + _glow.wash * visibility) * multiplier, 1);
      _expectClose(_at(shaded, p), (channel(r), channel(g), channel(b)), '$p');
      _expectWithin(_at(shaded, p), _at(painted, p), 1 / 255, 'picture $p');
    }
  }, skip: skipProperGlassTests);

  testWidgets(
    'glass that shares a read lights the glows of all its glass',
    (
      tester,
    ) async {
      debugLiquidGlassReadsCopies = true;
      addTearDown(() => debugLiquidGlassReadsCopies = false);
      final watch = PlanWatch();
      const glow = LiquidGlassGlow(
        center: Offset(20, 20),
        sigma: 10,
        gain: 0.6,
        wash: 0.1,
      );
      // Two layers side by side, the glass of the second moving inside it.
      Widget page(LiquidGlassGlow? glow, {double inset = 10}) => Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: _key,
          child: Stack(
            children: [
              const ColoredBox(color: _gray, child: SizedBox.expand()),
              for (final (left, x) in [(10.0, 10.0), (130.0, inset)])
                Positioned(
                  left: left,
                  top: 40,
                  width: 120,
                  height: 100,
                  child: RawGlassLayer(
                    settings: const GlassOptics.ios27Regular(),
                    child: Stack(
                      children: [
                        Positioned(
                          left: x,
                          top: 20,
                          width: 80,
                          height: 40,
                          child: RawGlass.live(
                            frame: ValueNotifier(_frame(glow)),
                            child: const SizedBox.expand(),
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
      Future<Uint8List> show(LiquidGlassGlow? glow, {double inset = 10}) async {
        await tester.pumpWidget(page(glow, inset: inset));
        await tester.pump();
        return boundaryPixels(tester, find.byKey(_key));
      }

      useView(tester, _view);
      final plain = await show(null);
      final lit = await show(glow);

      expect(watch.last!.fates[1], isA<FollowFate>());
      expect((watch.last!.fates[0] as LeadFate).read.glows, 2);
      for (final left in [40.0, 160.0]) {
        final spot = Offset(left, 80);
        expect(
          _at(lit, spot).$1,
          greaterThan(_at(plain, spot).$1 + 0.05),
          reason: 'the glass of its spot at $spot glows',
        );
      }

      final second = tester.allRenderObjects
          .whereType<RenderLiquidGlassLayer>()
          .last;
      final encodes = second.debugEncodeCount;
      final moved = await show(glow, inset: 16);
      expect(watch.last!.fates[1], isA<FollowFate>());
      expect(second.debugEncodeCount, encodes, reason: 'no new encode');
      _expectWithin(
        _at(moved, const Offset(166, 80)),
        _at(lit, const Offset(160, 80)),
        3 / 255,
        'the glow moved with its glass',
      );
    },
    tags: ['composer'],
    skip: skipProperGlassTests,
  );

  testWidgets('two shapes of a layer each keep their glow', (tester) async {
    const left = Rect.fromLTWH(20, 40, 100, 100);
    const right = Rect.fromLTWH(140, 40, 100, 100);
    final plain = await _render(tester, [
      (left, ValueNotifier(_frame(null))),
      (right, ValueNotifier(_frame(null))),
    ]);
    final lit = await _render(tester, [
      (left, ValueNotifier(_frame(_glow))),
      (right, ValueNotifier(_frame(_glow))),
    ]);

    for (final glass in [left, right]) {
      final spot = glass.topLeft + _glow.center;
      _expectClose(
        _at(lit, spot),
        _shade(_glow, spot, spot + const Offset(0.5, 0.5), _at(plain, spot)),
        '$glass',
      );
    }
  }, skip: skipProperGlassTests);

  testWidgets('a shape glows beside a shape that shows less', (tester) async {
    const left = Rect.fromLTWH(20, 40, 100, 100);
    const right = Rect.fromLTWH(140, 40, 100, 100);
    final plain = await _render(tester, [
      (left, ValueNotifier(_frame(null))),
      (right, ValueNotifier(_frame(null, visibility: 0.5))),
    ]);
    final lit = await _render(tester, [
      (left, ValueNotifier(_frame(_glow))),
      (right, ValueNotifier(_frame(null, visibility: 0.5))),
    ]);
    final layer = glassLayerOf(tester);
    expect(layer.debugUsesShapeAppearances, isTrue);

    final spot = left.topLeft + _glow.center;
    _expectClose(
      _at(lit, spot),
      _shade(_glow, spot, spot + const Offset(0.5, 0.5), _at(plain, spot)),
      'the lit shape',
    );
    for (final p in const [Offset(150, 50), Offset(190, 90)]) {
      expect(_at(lit, p), _at(plain, p), reason: '$p is on the other shape');
    }
  }, skip: skipProperGlassTests);
}

/// The color [glow], its spot at [spot] in the view, gives the glass color
/// [rgb] at [point]: the wash adds to every channel, the spot multiplies them
/// by `1 + gain exp(-r^2 / (2 sigma^2))`, and white clamps them.
(double, double, double) _shade(
  LiquidGlassGlow glow,
  Offset spot,
  Offset point,
  (double, double, double) rgb,
) {
  final r = point - spot;
  final factor =
      1 +
      glow.gain * math.exp(-r.distanceSquared / (2 * glow.sigma * glow.sigma));
  double channel(double c) => math.min((c + glow.wash) * factor, 1);
  return (channel(rgb.$1), channel(rgb.$2), channel(rgb.$3));
}

Future<void> _movesWithoutRepaint(WidgetTester tester) async {
  final frame = ValueNotifier(_frame(_glow));
  addTearDown(frame.dispose);
  // Over the backdrop, where the glass draws through a filter.
  useView(tester, _view);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: _key,
        child: ColoredBox(
          color: _gray,
          child: RawGlassLayer(
            settings: const GlassOptics.ios27Regular(),
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: _glass,
                  child: RawGlass.live(
                    frame: frame,
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  final before = await boundaryPixels(tester, find.byKey(_key));
  final layer = glassLayerOf(tester);
  final shape = tester.allRenderObjects.whereType<RenderLiquidGlass>().single;
  expect(layer.link.lit, [shape]);

  const moved = LiquidGlassGlow(
    center: Offset(150, 50),
    sigma: 20,
    gain: 0.5,
    wash: 0.1,
  );
  frame.value = _frame(moved);
  expect(layer.debugNeedsPaint, isFalse);
  expect(shape.debugNeedsPaint, isFalse);
  expect(tester.binding.hasScheduledFrame, isTrue);
  await tester.pump();
  final after = await boundaryPixels(tester, find.byKey(_key));
  final spot = _glass.topLeft + moved.center;
  expect(_at(after, spot).$1, greaterThan(_at(before, spot).$1));
  expect(_at(after, _spot).$1, lessThan(_at(before, _spot).$1));

  frame.value = _frame(null);
  expect(layer.debugNeedsPaint, isFalse);
  await tester.pump();
  expect(layer.link.lit, isEmpty);
  final unlit = await boundaryPixels(tester, find.byKey(_key));
  expect(_at(unlit, spot).$1, lessThan(_at(after, spot).$1));
}
