import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shared.dart';

/// Captures the submitted scene, without a second layer-tree traversal.
class SubmittedSceneBinding extends AutomatedTestWidgetsFlutterBinding
    with SubmittedSceneCapture {}

/// Shared submitted-scene capture for host and device integration tests.
mixin SubmittedSceneCapture on RendererBinding {
  /// Whether this is `flutter_tester`'s binding rather than a device's.
  ///
  /// `flutter_tester` (Linux and macOS alike) rasterizes some fade sequences
  /// wrong that Metal and Vulkan render correctly. Cases that check those
  /// sequences skip here and run only on a device.
  bool get isFlutterTester => this is! LiveTestWidgetsFlutterBinding;

  bool captureNextScene = false;
  Future<ui.Image>? captured;
  int captureWidth = 1080;
  int captureHeight = 2100;

  /// The backdrop ids the backdrop filters of the last scene built pushed,
  /// in order: equal ids share one backdrop, null reads one of its own.
  final backdropIds = <int?>[];

  /// Asks for the next scene built; the test's own pump builds it, and
  /// [capturedImage] or [capturedPixels] reads it.
  void armCapture() {
    captured = null;
    captureNextScene = true;
  }

  /// The scene [armCapture] asked for, which the caller disposes; fails
  /// unless a pump since built it.
  Future<ui.Image> capturedImage(WidgetTester tester) async {
    expect(
      captureNextScene,
      isFalse,
      reason: 'a pump since armCapture builds the scene it asked for',
    );
    final image = (await tester.runAsync(() => captured!))!;
    captured = null;
    return image;
  }

  /// The pixels of the scene [armCapture] asked for.
  Future<RgbaImage> capturedPixels(WidgetTester tester) async {
    final image = await capturedImage(tester);
    try {
      return await rgbaImageOf(tester, image);
    } finally {
      image.dispose();
    }
  }

  /// The pixels of the next frame, which this schedules and pumps.
  Future<RgbaImage> nextFramePixels(WidgetTester tester) async {
    armCapture();
    scheduleFrame();
    await tester.pump();
    return capturedPixels(tester);
  }

  /// The bytes of [nextFramePixels].
  Future<Uint8List> nextFrameBytes(WidgetTester tester) async =>
      (await nextFramePixels(tester)).bytes;

  /// Lays the view out at [physicalSize] and [devicePixelRatio] and
  /// captures scenes of that size, both as they were again after the test.
  void captureView(
    WidgetTester tester,
    Size physicalSize, {
    required double devicePixelRatio,
  }) {
    final size = (captureWidth, captureHeight);
    captureWidth = physicalSize.width.round();
    captureHeight = physicalSize.height.round();
    tester.view
      ..physicalSize = physicalSize
      ..devicePixelRatio = devicePixelRatio;
    addTearDown(() {
      tester.view.reset();
      captureNextScene = false;
      captured = null;
      captureWidth = size.$1;
      captureHeight = size.$2;
    });
  }

  /// The bytes of the scene [pump] builds.
  Future<Uint8List> bytesOf(
    WidgetTester tester,
    Future<void> Function() pump,
  ) async {
    armCapture();
    await pump();
    return (await capturedPixels(tester)).bytes;
  }

  @override
  ui.SceneBuilder createSceneBuilder() {
    backdropIds.clear();
    return _CaptureBuilder(super.createSceneBuilder(), this);
  }
}

/// Returns [image] once two reads of it give the same pixels.
///
/// On a Pixel 6a (Impeller on Vulkan) a read right after `Scene.toImage`
/// sometimes returns what the image's texture held before the scene was
/// drawn into it, the previous capture; read a moment later, it holds the
/// scene.
Future<ui.Image> _drawn(ui.Image image) async {
  ByteData? last;
  for (var read = 0; read < 10; read++) {
    final bytes = (await image.toByteData())!;
    if (last != null && _samePixels(last, bytes)) break;
    last = bytes;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  return image;
}

bool _samePixels(ByteData a, ByteData b) {
  if (a.lengthInBytes != b.lengthInBytes) return false;
  final x = a.buffer.asUint8List(a.offsetInBytes, a.lengthInBytes);
  final y = b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes);
  for (var i = 0; i < x.length; i++) {
    if (x[i] != y[i]) return false;
  }
  return true;
}

class _CaptureBuilder extends Fake implements ui.SceneBuilder {
  _CaptureBuilder(this.delegate, this.binding);
  final ui.SceneBuilder delegate;
  final SubmittedSceneCapture binding;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #build) {
      final scene = delegate.build();
      if (binding.captureNextScene) {
        binding.captureNextScene = false;
        final image = scene.toImage(
          binding.captureWidth,
          binding.captureHeight,
        );
        binding.captured = binding.isFlutterTester ? image : image.then(_drawn);
      }
      return scene;
    }
    if (invocation.memberName == #pushBackdropFilter) {
      binding.backdropIds.add(invocation.namedArguments[#backdropId] as int?);
    }
    final method = switch (invocation.memberName) {
      #pushTransform => delegate.pushTransform,
      #pushOffset => delegate.pushOffset,
      #pushClipRect => delegate.pushClipRect,
      #pushClipRRect => delegate.pushClipRRect,
      #pushClipRSuperellipse => delegate.pushClipRSuperellipse,
      #pushClipPath => delegate.pushClipPath,
      #pushOpacity => delegate.pushOpacity,
      #pushColorFilter => delegate.pushColorFilter,
      #pushImageFilter => delegate.pushImageFilter,
      #pushBackdropFilter => delegate.pushBackdropFilter,
      #pushShaderMask => delegate.pushShaderMask,
      #pop => delegate.pop,
      #addRetained => delegate.addRetained,
      #addPicture => delegate.addPicture,
      #addTexture => delegate.addTexture,
      #addPerformanceOverlay => delegate.addPerformanceOverlay,
      _ => throw UnsupportedError('${invocation.memberName}'),
    };
    return Function.apply(
      method,
      invocation.positionalArguments,
      invocation.namedArguments,
    );
  }
}
