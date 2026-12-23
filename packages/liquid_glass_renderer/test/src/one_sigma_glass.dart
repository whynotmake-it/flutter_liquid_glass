// The bands one_sigma_parity_test.dart and one_sigma_capture_test.dart
// draw: glass on a path that draws one Gaussian and no fill (the backdrop
// filter, fake glass, an Impeller-blurred copy) against the same glass over
// a copy it blurs from levels and fills, its own recipe. One-sigma glass is
// drawn over a full-size copy Impeller blurs (`oneSigmaPolicy`), which draws
// what reading the backdrop draws (one_sigma_parity_test's first test) and
// lets one process draw every cell.

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';

const oneSigmaKey = ValueKey('screen');
const oneSigmaMargin = 64.0;
const oneSigmaPolicy = PlanPolicy(shaderBlurs: false, maxCopyShare: 1);

enum OneSigmaLook {
  regularLight('regular-light'),
  regularDark('regular-dark'),
  clear('clear');

  const OneSigmaLook(this.label);

  final String label;

  GlassOptics settings(double slider) => this == clear
      ? GlassOptics.ios27Clear(sliderPosition: slider)
      : GlassOptics.ios27Regular(sliderPosition: slider);

  GlassAppearance get appearance => switch (this) {
    regularLight => const GlassAppearance(
      colorModel: Ios27RegularLook(
        brightness: Brightness.light,
      ),
    ),
    regularDark => const GlassAppearance(
      colorModel: Ios27RegularLook(
        brightness: Brightness.dark,
      ),
    ),
    clear => const GlassAppearance(
      colorModel: Ios27ClearLook(
        brightness: Brightness.light,
      ),
    ),
  };
}

enum OneSigmaBackdrop { cells, strokes, photo }

Size oneSigmaBand(double side) =>
    Size(2.5 * side + 2 * oneSigmaMargin, side + 2 * oneSigmaMargin);

Widget _scene(
  OneSigmaLook look,
  double side,
  double slider, {
  List<OneSigmaBackdrop> backdrops = OneSigmaBackdrop.values,
}) {
  final band = oneSigmaBand(side);
  return Directionality(
    textDirection: TextDirection.ltr,
    child: RepaintBoundary(
      key: oneSigmaKey,
      child: Stack(
        children: [
          for (final backdrop in backdrops) ...[
            Positioned(
              left: 0,
              top: band.height * backdrop.index,
              width: band.width,
              height: band.height,
              child: RepaintBoundary(
                child: CustomPaint(painter: _BackdropPainter(backdrop)),
              ),
            ),
            Positioned(
              left: oneSigmaMargin,
              top: band.height * backdrop.index + oneSigmaMargin,
              width: 2.5 * side,
              height: side,
              child: RawGlassLayer(
                settings: look.settings(slider),
                child: RawGlass(
                  shape: LiquidRoundedRectangle(radius: side / 2),
                  appearance: look.appearance,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

final class _BackdropPainter extends CustomPainter {
  const _BackdropPainter(this.backdrop);

  final OneSigmaBackdrop backdrop;

  @override
  void paint(Canvas canvas, Size size) {
    switch (backdrop) {
      case OneSigmaBackdrop.cells:
        _cells(canvas, size);
      case OneSigmaBackdrop.strokes:
        _strokes(canvas, size);
      case OneSigmaBackdrop.photo:
        _photo(canvas, size);
    }
  }

  static void _cells(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF5A5A5A),
    );
    final light = Paint()..color = const Color(0xFFC8C8C8);
    for (var y = 0.0; y < size.height; y += 8) {
      for (
        var x = (y / 8).round().isEven ? 0.0 : 8.0;
        x < size.width;
        x += 16
      ) {
        canvas.drawRect(Rect.fromLTWH(x, y, 8, 8), light);
      }
    }
  }

  static void _strokes(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final ink = Paint()
      ..color = const Color(0xFF1C1C1E)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final random = Random(7);
    for (var y = 6.0; y < size.height - 6; y += 13) {
      var x = 4.0;
      while (x < size.width - 8) {
        final glyph = 4 + random.nextDouble() * 4;
        for (var i = 0; i < 2; i++) {
          final a = Offset(
            x + random.nextDouble() * glyph,
            y + random.nextDouble() * 9,
          );
          final b = Offset(
            x + random.nextDouble() * glyph,
            y + random.nextDouble() * 9,
          );
          canvas.drawLine(a, b, ink);
        }
        x += glyph + 1.5 + (random.nextInt(6) == 0 ? 5 : 0);
      }
    }
  }

  static void _photo(Canvas canvas, Size size) {
    const step = 6.0;
    final columns = (size.width / step).ceil() + 1;
    final rows = (size.height / step).ceil() + 1;
    final random = Random(11);
    final waves = [
      for (var octave = 0; octave < 5; octave++)
        for (var i = 0; i < 3; i++)
          (
            fx: (random.nextDouble() - 0.5) * 2 * pi / (240 / (1 << octave)),
            fy: (random.nextDouble() - 0.5) * 2 * pi / (240 / (1 << octave)),
            phase: random.nextDouble() * 2 * pi,
            amplitude: 1 / (1 << octave),
            channel: random.nextInt(3),
          ),
    ];
    Color at(double x, double y) {
      final rgb = [0.5, 0.45, 0.4];
      for (final w in waves) {
        rgb[w.channel] +=
            0.22 * w.amplitude * sin(w.fx * x + w.fy * y + w.phase);
        final shade = 0.12 * w.amplitude * sin(w.fx * x - w.fy * y + w.phase);
        for (var c = 0; c < 3; c++) {
          rgb[c] += shade;
        }
      }
      return Color.from(
        alpha: 1,
        red: rgb[0].clamp(0, 1),
        green: rgb[1].clamp(0, 1),
        blue: rgb[2].clamp(0, 1),
      );
    }

    final positions = <Offset>[];
    final colors = <Color>[];
    final indices = <int>[];
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final p = Offset(column * step, row * step);
        positions.add(p);
        colors.add(at(p.dx, p.dy));
      }
    }
    for (var row = 0; row < rows - 1; row++) {
      for (var column = 0; column < columns - 1; column++) {
        final i = row * columns + column;
        indices.addAll([
          i,
          i + 1,
          i + columns,
          i + 1,
          i + columns + 1,
          i + columns,
        ]);
      }
    }
    canvas.drawVertices(
      ui.Vertices(
        ui.VertexMode.triangles,
        positions,
        colors: colors,
        indices: indices,
      ),
      BlendMode.dst,
      Paint(),
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) =>
      oldDelegate.backdrop != backdrop;
}

typedef OneSigmaDifference = ({double faceMean, int faceP99, double rimMean});

/// A band's pixels, drawn at [dpr] device pixels a point.
final class OneSigmaFrame {
  OneSigmaFrame(this.pixels, this.dpr);

  final RgbaImage pixels;
  final double dpr;
}

Future<OneSigmaFrame> drawOneSigma(
  WidgetTester tester,
  OneSigmaLook look,
  double side,
  double slider,
  double dpr, {
  List<OneSigmaBackdrop> backdrops = OneSigmaBackdrop.values,
}) async {
  final band = oneSigmaBand(side);
  final size = Size(band.width, band.height * OneSigmaBackdrop.values.length);
  tester.view.physicalSize = size * dpr;
  tester.view.devicePixelRatio = dpr;
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(_scene(look, side, slider, backdrops: backdrops));
  for (final layer
      in tester.allRenderObjects.whereType<RenderLiquidGlassLayer>()) {
    expect(layer.debugDrewOverCopy, debugLiquidGlassReadsCopies);
  }
  return OneSigmaFrame(
    await boundaryImage(tester, find.byKey(oneSigmaKey), pixelRatio: dpr),
    dpr,
  );
}

bool _inside(Offset p, Offset origin, Size size, double inset) {
  final r = size.height / 2 - inset;
  if (r <= 0) return false;
  final local = p - origin;
  final x = local.dx.clamp(size.height / 2, size.width - size.height / 2);
  return (local - Offset(x, size.height / 2)).distance <= r;
}

OneSigmaDifference oneSigmaDifference(
  OneSigmaFrame a,
  OneSigmaFrame b,
  double side,
  OneSigmaBackdrop backdrop,
) {
  final band = oneSigmaBand(side);
  final origin = Offset(
    oneSigmaMargin,
    band.height * backdrop.index + oneSigmaMargin,
  );
  final glass = Size(2.5 * side, side);
  final face = List.filled(256, 0);
  var rim = 0;
  var rimCount = 0;
  final top = (origin.dy * a.dpr).floor();
  final bottom = ((origin.dy + glass.height) * a.dpr).ceil();
  final left = (origin.dx * a.dpr).floor();
  final right = ((origin.dx + glass.width) * a.dpr).ceil();
  for (var y = top; y < bottom; y++) {
    for (var x = left; x < right; x++) {
      final p = Offset((x + 0.5) / a.dpr, (y + 0.5) / a.dpr);
      final inFace = _inside(p, origin, glass, 1);
      final inRim = !inFace && _inside(p, origin, glass, 0);
      if (!inFace && !inRim) continue;
      final pa = a.pixels.rgbaAt(x, y);
      final pb = b.pixels.rgbaAt(x, y);
      for (final d in [
        (pa.r - pb.r).abs(),
        (pa.g - pb.g).abs(),
        (pa.b - pb.b).abs(),
      ]) {
        if (inFace) {
          face[d]++;
        } else {
          rim += d;
          rimCount++;
        }
      }
    }
  }
  final count = face.fold(0, (s, n) => s + n);
  var sum = 0;
  var p99 = 0;
  var seen = 0;
  for (var d = 0; d < 256; d++) {
    sum += d * face[d];
    seen += face[d];
    if (seen <= count * 0.99) p99 = d + 1;
  }
  return (
    faceMean: sum / count,
    faceP99: min(p99, 255),
    rimMean: rimCount == 0 ? 0 : rim / rimCount,
  );
}

Future<Map<OneSigmaBackdrop, OneSigmaDifference>> oneSigmaCell(
  WidgetTester tester,
  OneSigmaLook look,
  double side,
  double slider,
  double dpr,
) async {
  final copy = await drawOneSigma(tester, look, side, slider, dpr);
  debugGlassPolicy = oneSigmaPolicy;
  final single = await drawOneSigma(tester, look, side, slider, dpr);
  debugGlassPolicy = const PlanPolicy();
  return {
    for (final backdrop in OneSigmaBackdrop.values)
      backdrop: oneSigmaDifference(copy, single, side, backdrop),
  };
}
