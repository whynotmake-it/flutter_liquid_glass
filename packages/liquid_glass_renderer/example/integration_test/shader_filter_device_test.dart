import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';

import 'device_tests.dart';

const _view = Size(320, 240);

/// Device pixels as far outside the box as the comparison reaches, so that
/// its edges are held too.
const _edge = 2.0;

/// The opacity the faded panel lies under.
const _fade = .6;

/// A view of a pixel ratio with the filter in a box of logical pixels,
/// whose edges may lie on the middles of device pixels (`ties`).
typedef _Screen = ({double devicePixelRatio, Rect box, bool ties});

const _screens = <_Screen>[
  (devicePixelRatio: 1, box: Rect.fromLTWH(37, 53, 200, 120), ties: false),
  (
    devicePixelRatio: 2,
    box: Rect.fromLTWH(37.1, 53.15, 200, 120),
    ties: false,
  ),
  (
    devicePixelRatio: 2,
    box: Rect.fromLTWH(37.25, 53.25, 200, 120),
    ties: true,
  ),
  (devicePixelRatio: 1, box: Rect.fromLTWH(220, 53, 200, 120), ties: false),
];

/// A shader of the example's, which places something against `uRect`
/// (`placed`) or reads only around each fragment.
typedef _Shader = ({
  String asset,
  List<double> floats,
  double reach,
  bool tinted,
  bool placed,
});

const _shaders = <_Shader>[
  (
    asset: 'shaders/pixelate.frag',
    floats: [12],
    reach: 12,
    tinted: false,
    placed: true,
  ),
  (
    asset: 'shaders/aberration.frag',
    floats: [6],
    reach: 6,
    tinted: false,
    placed: false,
  ),
  (
    asset: 'shaders/tint.frag',
    floats: [],
    reach: 0,
    tinted: true,
    placed: true,
  ),
];

enum _Draw {
  /// Flutter's BackdropFilter in a ClipRect, the shader given the box.
  flutter('Flutter BackdropFilter'),

  /// LiquidGlassFilterEffect.shader with no copies.
  backdrop('.shader over the backdrop'),

  /// LiquidGlassFilterEffect.shader from a copy in the frame.
  frame('.shader from a copy in the frame'),

  /// LiquidGlassFilterEffect.shader from an image of a resting copy.
  image('.shader from an image'),

  /// LiquidGlassFilterEffect.image of the same shader filter, from copies.
  imageFilter('.image of the shader filter');

  const _Draw(this.label);

  final String label;
}

void main() {
  final binding = deviceTests();

  for (final screen in _screens) {
    for (final shader in _shaders) {
      final name =
          '${shader.asset} at ${screen.devicePixelRatio}x, '
          '${screen.box.topLeft}';
      // NEAR (LiquidGlassShaderFilterEffect): a boundary placed on the
      // middle of a pixel may fall on either side of it.
      final strict = !(shader.placed && screen.ties);
      testWidgets('$name, drawn every way, matches Flutter', (tester) async {
        final dpr = screen.devicePixelRatio;
        final physical = _view * dpr;
        binding
          ..captureWidth = physical.width.toInt()
          ..captureHeight = physical.height.toInt();
        tester.view
          ..physicalSize = physical
          ..devicePixelRatio = dpr;
        addTearDown(tester.view.reset);
        final program = (await tester.runAsync(
          () => ui.FragmentProgram.fromAsset(shader.asset),
        ))!;
        final tint = shader.tinted
            ? (await tester.runAsync(_tintImage))!
            : null;
        if (tint != null) addTearDown(tint.dispose);
        final onDevice = Rect.fromLTRB(
          screen.box.left * dpr,
          screen.box.top * dpr,
          screen.box.right * dpr,
          screen.box.bottom * dpr,
        );
        final flutterShader = program.fragmentShader()
          ..setFloat(2, onDevice.left)
          ..setFloat(3, onDevice.top)
          ..setFloat(4, onDevice.right)
          ..setFloat(5, onDevice.bottom);
        for (var i = 0; i < shader.floats.length; i++) {
          flutterShader.setFloat(6 + i, shader.floats[i]);
        }
        if (tint != null) flutterShader.setImageSampler(1, tint);
        addTearDown(flutterShader.dispose);
        final flutterFilter = ui.ImageFilter.shader(flutterShader);
        final effect = LiquidGlassFilterEffect.shader(
          program,
          reach: shader.reach,
          floats: shader.floats,
          images: [?tint],
        );

        Future<Uint8List> capture(
          _Draw draw, {
          bool faded = false,
          bool filtered = true,
        }) async {
          debugLiquidGlassReadsCopies = draw != _Draw.backdrop;
          await tester.pumpWidget(
            _scene(screen.box, faded: faded, switch (draw) {
              _ when !filtered => const SizedBox.expand(),
              _Draw.flutter => ClipRect(
                child: BackdropFilter(
                  filter: flutterFilter,
                  child: const SizedBox.expand(),
                ),
              ),
              _Draw.imageFilter => LiquidGlassBackdropFilter(
                effect: LiquidGlassFilterEffect.image(
                  flutterFilter,
                  reach: shader.reach,
                ),
                child: const SizedBox.expand(),
              ),
              _ => LiquidGlassBackdropFilter(
                effect: effect,
                child: const SizedBox.expand(),
              ),
            }),
          );
          await tester.pump();
          if (draw != _Draw.flutter && filtered) {
            final layer = tester.layers
                .whereType<LiquidGlassBackdropFilterLayer>()
                .single;
            if (draw == _Draw.image) {
              for (var frame = 0; frame < 240; frame++) {
                if (layer.debugImageCopy != null) break;
                tester.binding.scheduleFrame();
                await tester.pump();
              }
            }
            final how = !layer.serves
                ? 'reads the backdrop'
                : layer.debugImageCopy == null
                ? 'draws a copy in the frame'
                : 'draws an image of a copy';
            debugPrint('$name, ${draw.label}${faded ? ', faded' : ''}: $how');
            switch (draw) {
              case _ when faded:
                expect(layer.serves, isTrue);
              case _Draw.backdrop:
                expect(layer.serves, isFalse);
              case _Draw.frame:
                expect(layer.serves, isTrue);
                expect(layer.debugImageCopy, isNull);
              case _Draw.image:
                expect(layer.debugImageCopy, isNotNull);
              case _Draw.flutter || _Draw.imageFilter:
                break;
            }
          }
          binding
            ..captureNextScene = true
            ..scheduleFrame();
          await tester.pump();
          final image = (await tester.runAsync(() => binding.captured!))!;
          final bytes = (await tester.runAsync(image.toByteData))!;
          image.dispose();
          await tester.pumpWidget(const SizedBox());
          return bytes.buffer.asUint8List();
        }

        ({int most, double mean, int off, int count}) apart(
          Uint8List a,
          Uint8List b,
        ) => _apart(a, b, physical.width.toInt(), onDevice.inflate(_edge));

        final flutter = await capture(_Draw.flutter);
        for (final draw in _Draw.values.skip(1)) {
          final off = apart(await capture(draw), flutter);
          debugPrint(
            '$name, ${draw.label} against Flutter: most ${off.most}, mean '
            '${off.mean.toStringAsFixed(2)}, ${off.off} of ${off.count} '
            'pixels off by more than 2',
          );
          if (draw != _Draw.imageFilter && strict) {
            expect(off.most, lessThanOrEqualTo(2), reason: draw.label);
          }
        }
        final plain = await capture(_Draw.flutter, filtered: false);
        final faded = apart(
          await capture(_Draw.image, faded: true),
          _faded(flutter, plain, _fade),
        );
        debugPrint(
          "$name, under an opacity from its own corner, against Flutter's "
          'filter faded over the backdrop: most ${faded.most}, mean '
          '${faded.mean.toStringAsFixed(2)}',
        );
        if (strict) expect(faded.most, lessThanOrEqualTo(2));
      });
    }
  }
}

/// A 4 x 4 image of four colors, which tint.frag stretches over the box.
Future<ui.Image> _tintImage() {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const colors = [
    Color(0xFFFFFFFF),
    Color(0xFFFF8080),
    Color(0xFF80FF80),
    Color(0xFF8080FF),
  ];
  for (var i = 0; i < 4; i++) {
    canvas.drawRect(
      Rect.fromLTWH((i % 2) * 2, (i ~/ 2) * 2, 2, 2),
      Paint()..color = colors[i],
    );
  }
  return recorder.endRecording().toImage(4, 4);
}

/// [over] at [opacity] over [under], channel by channel.
Uint8List _faded(Uint8List over, Uint8List under, double opacity) =>
    Uint8List.fromList([
      for (var i = 0; i < over.length; i++)
        (over[i] * opacity + under[i] * (1 - opacity)).round(),
    ]);

({int most, double mean, int off, int count}) _apart(
  Uint8List a,
  Uint8List b,
  int width,
  Rect within,
) {
  var most = 0;
  var sum = 0;
  var off = 0;
  var count = 0;
  final height = a.length ~/ (width * 4);
  final top = math.max(within.top.floor(), 0);
  final bottom = math.min(within.bottom.ceil(), height);
  final left = math.max(within.left.floor(), 0);
  final right = math.min(within.right.ceil(), width);
  for (var y = top; y < bottom; y++) {
    for (var x = left; x < right; x++) {
      var pixel = 0;
      for (var channel = 0; channel < 3; channel++) {
        final i = (y * width + x) * 4 + channel;
        final apart = (a[i] - b[i]).abs();
        if (apart > pixel) pixel = apart;
        sum += apart;
      }
      if (pixel > most) most = pixel;
      if (pixel > 2) off++;
      count++;
    }
  }
  return (most: most, mean: sum / (count * 3), off: off, count: count);
}

Widget _scene(Rect box, Widget filter, {bool faded = false}) => Directionality(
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
                      ? const Color(0xFFD03030)
                      : const Color(0xFF3050E0),
                ),
              ),
          ],
        ),
      ),
      Positioned.fill(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var column = 0; column < 40; column++)
              Expanded(
                child: ColoredBox(
                  color: column.isEven
                      ? const Color(0x8000C000)
                      : const Color(0x00000000),
                ),
              ),
          ],
        ),
      ),
      Positioned.fromRect(
        rect: box,
        child: faded ? Opacity(opacity: _fade, child: filter) : filter,
      ),
    ],
  ),
);
