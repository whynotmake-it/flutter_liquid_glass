import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

void main() => runRoundedClipReadTests(SubmittedSceneBinding());

/// Shared host/device workload: what reads its backdrop inside a rounded
/// sheet, after a scroll view's rect clip that cuts nothing, keeps to the
/// sheet's corners, and so does what glass draws after its read. Impeller
/// 3.50 drops the rounded clip from a backdrop read there, and from what
/// the pass the read restarts draws next: Flutter's own `BackdropFilter`
/// fills the corners.
void runRoundedClipReadTests(SubmittedSceneCapture binding) {
  for (final copies in [false, true]) {
    for (final reader in _Reader.values) {
      testWidgets(
        '${reader.description} in a rounded sheet over a scroll view keeps '
        'to its corners (copies=$copies)',
        (tester) async {
          await tester.runAsync(precacheLiquidGlass);
          final oldSize = (binding.captureWidth, binding.captureHeight);
          tester.view
            ..physicalSize = _view
            ..devicePixelRatio = 1;
          addTearDown(() {
            tester.view.reset();
            binding
              ..captureNextScene = false
              ..captured = null
              ..captureWidth = oldSize.$1
              ..captureHeight = oldSize.$2;
          });
          binding
            ..captureWidth = _view.width.toInt()
            ..captureHeight = _view.height.toInt();
          debugLiquidGlassReadsCopies = copies;

          Future<Uint8List> capture(_Reader? reader) async {
            await tester.pumpWidget(_scene(reader));
            await tester.pump();
            final pixels = await binding.nextFramePixels(tester);
            await tester.pumpWidget(const SizedBox());
            return pixels.bytes;
          }

          final plain = await capture(null);
          final shot = await capture(reader);
          int apart(Offset point) {
            final at =
                ((point.dy.toInt() * _view.width.toInt()) + point.dx.toInt()) *
                4;
            var most = 0;
            for (var channel = 0; channel < 3; channel++) {
              final d = (shot[at + channel] - plain[at + channel]).abs();
              if (d > most) most = d;
            }
            return most;
          }

          expect(
            apart(const Offset(140, 68)),
            greaterThan(20),
            reason: 'The reader draws inside the sheet.',
          );
          for (final corner in _corners) {
            expect(
              apart(corner),
              lessThanOrEqualTo(1),
              reason: 'A corner of the sheet at $corner is left as it was.',
            );
          }
        },
        skip: reader.isReal && skipProperGlassTests,
        tags: copies ? 'composer' : null,
      );
    }
  }
}

enum _Reader {
  filter('a LiquidGlassBackdropFilter'),
  real('real glass'),
  realContent('real glass with content'),
  fake('fake glass'),
  fakeContent('fake glass with content');

  const _Reader(this.description);

  final String description;

  bool get isReal => this == real || this == realContent;

  bool get hasContent => this == realContent || this == fakeContent;

  Widget get widget => switch (this) {
    filter => const LiquidGlassBackdropFilter(
      effect: LiquidGlassFilterEffect.frost(sigma: 8),
      child: SizedBox.expand(),
    ),
    _ => RawGlassLayer(
      fake: !isReal,
      settings: const GlassOptics(blur: 8),
      child: RawGlass(
        shape: const LiquidRoundedRectangle(radius: 0),
        child: hasContent
            ? const ColoredBox(color: Color(0x80FF0000))
            : const SizedBox.expand(),
      ),
    ),
  };
}

const _view = Size(320, 240);

const _sheet = Rect.fromLTWH(40, 60, 200, 120);

/// Points in the sheet's rect but outside its rounded corners.
const _corners = [
  Offset(41, 61),
  Offset(238, 61),
  Offset(41, 178),
  Offset(238, 178),
  Offset(44, 64),
];

Widget _scene(_Reader? reader) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      Positioned.fill(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var row = 0; row < 30; row++)
              Expanded(
                child: ColoredBox(
                  color: row.isEven
                      ? const Color(0xFF101010)
                      : const Color(0xFFF0F0F0),
                ),
              ),
          ],
        ),
      ),
      Positioned.fromRect(
        rect: _sheet,
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(30)),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ClipRect(
                child: CustomPaint(painter: _Spot(), child: SizedBox.expand()),
              ),
              ?reader?.widget,
            ],
          ),
        ),
      ),
    ],
  ),
);

class _Spot extends CustomPainter {
  const _Spot();

  @override
  void paint(ui.Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromCenter(center: size.center(Offset.zero), width: 20, height: 20),
    Paint()..color = const Color(0x80FF0000),
  );

  @override
  bool shouldRepaint(_Spot oldDelegate) => false;
}
