@Tags(['composer'])
library;

import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const _view = Size(300, 240);
const _zoom = 1.25;

// Each box with the point of the view it magnifies at its centre. Two
// boxes, so that one of their copies lies off the corner of its image.
const _loupes = [
  (box: Rect.fromLTWH(180, 150, 60, 40), focus: Offset(150, 120)),
  (box: Rect.fromLTWH(40, 150, 60, 40), focus: Offset(100, 130)),
];

/// Red grows with x across the view and green with y down it, so a pixel
/// tells where in the view it was drawn from.
class _Coded() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final view = Offset.zero & _view;
    canvas
      ..drawRect(
        view,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(_view.width, 0), [
            const Color(0xFF000000),
            const Color(0xFFFF0000),
          ]),
      )
      ..drawRect(
        view,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, _view.height), [
            const Color(0xFF000000),
            const Color(0xFF00FF00),
          ]),
      );
  }

  @override
  bool shouldRepaint(_Coded oldDelegate) => false;
}

// Magnifies the view about [focus] and shows it at [box]'s centre, in the
// coordinates of the view, as a loupe does.
Matrix4 _lens(Rect box, Offset focus) =>
    Matrix4.translationValues(box.center.dx, box.center.dy, 0)
      ..scaleByDouble(_zoom, _zoom, 1, 1)
      ..translateByDouble(-focus.dx, -focus.dy, 0, 1);

Widget _scene() => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      Positioned.fill(child: CustomPaint(painter: _Coded())),
      for (final (:box, :focus) in _loupes)
        Positioned.fromRect(
          rect: box,
          child: LiquidGlassBackdropFilter(
            effect: LiquidGlassFilterEffect.image(
              ui.ImageFilter.matrix(_lens(box, focus).storage),
              reach: 60,
            ),
            child: const SizedBox.expand(),
          ),
        ),
    ],
  ),
);

void main() {
  final binding = SubmittedSceneBinding();

  tearDown(() => debugLiquidGlassReadsCopies = false);

  for (final copies in [false, true]) {
    testWidgets(
      'matrix filters in boxes off the view origin magnify in the '
      "view's coordinates${copies ? ', drawn from an image' : ''}",
      (tester) async {
        debugLiquidGlassReadsCopies = copies;
        const dpr = 3.0;
        useView(tester, _view * dpr, pixelRatio: dpr);
        binding
          ..captureWidth = (_view.width * dpr).round()
          ..captureHeight = (_view.height * dpr).round();
        await tester.pumpWidget(_scene());
        final layers = tester.layers
            .whereType<LiquidGlassBackdropFilterLayer>()
            .toList();
        if (copies) {
          for (var frame = 0; frame < 120; frame++) {
            if (layers.every((l) => l.debugImageCopy != null)) break;
            tester.binding.scheduleFrame();
            await tester.pump();
          }
          final places = [
            for (final layer in layers) layer.debugImageCopy?.place.at,
          ];
          expect(places, everyElement(isNotNull));
          expect(places, contains(isNot(Offset.zero)));
        }
        final pixels = await binding.nextFrameBytes(tester);
        Offset drawnFrom(Offset at) {
          final x = (at.dx * dpr).floor();
          final y = (at.dy * dpr).floor();
          final i = (y * binding.captureWidth + x) * 4;
          return Offset(
            pixels[i] / 255 * _view.width,
            pixels[i + 1] / 255 * _view.height,
          );
        }

        for (final (:box, :focus) in _loupes) {
          for (final d in const [
            Offset(-25, -15),
            Offset(25, 15),
            Offset(20, -12),
            Offset.zero,
          ]) {
            final shown = drawnFrom(box.center + d);
            final source = focus + d / _zoom;
            final at = '$d in $box';
            expect(shown.dx, closeTo(source.dx, 2), reason: 'x at $at');
            expect(shown.dy, closeTo(source.dy, 2), reason: 'y at $at');
          }
          final outside = box.topLeft - const Offset(10, 10);
          expect(drawnFrom(outside).dx, closeTo(outside.dx, 2));
          expect(drawnFrom(outside).dy, closeTo(outside.dy, 2));
        }
      },
      skip: skipProperGlassTests,
    );
  }
}
