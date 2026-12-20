import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Whether a test of what real glass draws skips: a flutter_tester without
/// shader image filters (no Impeller) draws fake glass, which reads no copies.
final bool skipWithoutCopies = !ui.ImageFilter.isShaderFilterSupported;

/// A test view that keeps the last scene it renders as an image, for a test
/// that reads the pixels the real renderer draws: [logicalSize] at
/// [pixelRatio], the image [logicalSize] times [pixelRatio], truncated.
///
/// Pump into it with `View(view: view, child: ...)` and
/// `wrapWithView: false`. The image goes at the test's end, or at
/// [release].
///
/// Flutter_tester's software Vulkan crashes under frames drawn back to
/// back, as an app's engine never draws them: it keeps its frames at most
/// two ahead of the raster thread. A test that pumps glass frame after frame
/// paces them, by [pacedFrame] or by [rastered].
final class CapturingView(
  final WidgetTester _tester, {
  required final Size logicalSize,
  required final double pixelRatio,
}) extends TestFlutterView {
  /// Creates a view of [logicalSize] at [pixelRatio] in place of the
  /// tester's.
  this
    : super(
        view: _tester.view,
        platformDispatcher: _tester.platformDispatcher,
        display: _tester.view.display,
      ) {
    physicalSize = logicalSize * pixelRatio;
    devicePixelRatio = pixelRatio;
    addTearDown(release);
  }

  ui.Image? _last;

  /// The last scene rendered, as an image, until [release].
  ui.Image get last => _last ?? (throw StateError('Nothing was rendered.'));

  /// Disposes of the last image.
  void release() {
    _last?.dispose();
    _last = null;
  }

  @override
  void render(ui.Scene scene, {Size? size}) {
    _last?.dispose();
    _last = scene.toImageSync(
      (logicalSize.width * pixelRatio).toInt(),
      (logicalSize.height * pixelRatio).toInt(),
    );
  }

  /// Pumps an empty view: a view keeps what it holds by a global key, so
  /// only an empty view between two pages makes the second one new.
  Future<void> empty() => _tester.pumpWidget(
    View(view: this, child: const SizedBox()),
    wrapWithView: false,
  );

  /// The pixels of the last scene.
  Future<RgbaPixels> pixels() =>
      readPixels(_tester, last, pixelRatio: pixelRatio);

  /// Waits until the last scene is drawn, by reading it.
  Future<void> rastered() => _tester.runAsync(last.toByteData);
}

/// Pumps a frame of [duration], then lets 30 ms of real time pass, so the
/// raster thread keeps up (see [CapturingView]).
Future<void> pacedFrame(WidgetTester tester, [Duration? duration]) async {
  await tester.pump(duration);
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 30)),
  );
}

/// Lets 200 ms of real time pass after glass is first pumped, for what it
/// loads off the frame.
Future<void> loadGlass(WidgetTester tester) => tester.runAsync(
  () => Future<void>.delayed(const Duration(milliseconds: 200)),
);

/// The RGBA bytes of [image], drawn at [pixelRatio].
Future<RgbaPixels> readPixels(
  WidgetTester tester,
  ui.Image image, {
  double pixelRatio = 1,
}) async {
  final data = (await tester.runAsync(image.toByteData))!;
  return RgbaPixels(
    data.buffer.asUint8List(),
    width: image.width,
    height: image.height,
    pixelRatio: pixelRatio,
  );
}

/// The pixels of the [RepaintBoundary] [boundary] finds, drawn at
/// [pixelRatio].
Future<RgbaPixels> boundaryPixels(
  WidgetTester tester,
  Finder boundary, {
  double pixelRatio = 1,
}) async {
  final box = tester.renderObject<RenderRepaintBoundary>(boundary);
  final image = (await tester.runAsync(
    () => box.toImage(pixelRatio: pixelRatio),
  ))!;
  try {
    return await readPixels(tester, image, pixelRatio: pixelRatio);
  } finally {
    image.dispose();
  }
}

/// The RGBA bytes of an image, row by row, four bytes a pixel.
final class RgbaPixels(
  /// The bytes, red, green, blue and alpha of each pixel.
  final Uint8List bytes, {

  /// The pixels in a row.
  required final int width,

  /// The rows.
  required final int height,

  /// The pixels to a logical pixel.
  final double pixelRatio = 1,
}) {
  /// The channels of the pixel at column [x] and row [y].
  ({int r, int g, int b, int a}) rgbaAt(int x, int y) {
    final at = (y * width + x) * 4;
    return (r: bytes[at], g: bytes[at + 1], b: bytes[at + 2], a: bytes[at + 3]);
  }

  /// The channels of the pixel that holds [point], in logical pixels.
  ({int r, int g, int b, int a}) at(Offset point) =>
      rgbaAt((point.dx * pixelRatio).floor(), (point.dy * pixelRatio).floor());
}
