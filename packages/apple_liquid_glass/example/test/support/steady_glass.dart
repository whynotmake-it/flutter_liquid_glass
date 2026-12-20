import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';

/// The binding of tests that read the scenes the app submits: each scene
/// built while [onScene] is set goes to it, so a test sees what the view
/// showed, with no second walk of the layer tree.
class SceneCaptureBinding() extends AutomatedTestWidgetsFlutterBinding {
  /// Called with each scene built, before the view shows it.
  void Function(ui.Scene scene)? onScene;

  @override
  ui.SceneBuilder createSceneBuilder() =>
      _CapturingBuilder(super.createSceneBuilder(), this);
}

class _CapturingBuilder(
  final ui.SceneBuilder _builder,
  final SceneCaptureBinding _binding,
) extends Fake implements ui.SceneBuilder {
  @override
  Object? noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #build) {
      final scene = _builder.build();
      _binding.onScene?.call(scene);
      return scene;
    }
    final method = switch (invocation.memberName) {
      #pushTransform => _builder.pushTransform,
      #pushOffset => _builder.pushOffset,
      #pushClipRect => _builder.pushClipRect,
      #pushClipRRect => _builder.pushClipRRect,
      #pushClipRSuperellipse => _builder.pushClipRSuperellipse,
      #pushClipPath => _builder.pushClipPath,
      #pushOpacity => _builder.pushOpacity,
      #pushColorFilter => _builder.pushColorFilter,
      #pushImageFilter => _builder.pushImageFilter,
      #pushBackdropFilter => _builder.pushBackdropFilter,
      #pushShaderMask => _builder.pushShaderMask,
      #pop => _builder.pop,
      #addRetained => _builder.addRetained,
      #addPicture => _builder.addPicture,
      #addTexture => _builder.addTexture,
      #addPerformanceOverlay => _builder.addPerformanceOverlay,
      #addPlatformView => _builder.addPlatformView,
      _ => throw UnsupportedError('${invocation.memberName}'),
    };
    return Function.apply(
      method,
      invocation.positionalArguments,
      invocation.namedArguments,
    );
  }
}

/// How far glass may stand from the same glass read from the scene in every
/// frame, in channel levels over 4 x 4 device pixels: an image of a copy and
/// the copy in the frame differ by up to 3 (nested_share_switch_test in the
/// renderer).
const steadyGlassBound = 3;

/// A frame in which glass stood further than its bound from the same frame
/// with every read drawn from the scene.
final class const GlassFlicker({
  /// The frame, counted from 1 by the script's frame calls.
  required final int frame,

  /// Device pixels over the bound, counted in blocks of 4 x 4.
  required final int pixels,

  /// The largest difference, in channel levels over a block.
  required final int levels,

  /// The logical box of those pixels.
  required final Rect box,

  /// What each read over [box] drew from, and from what in the frame before.
  required final List<String> reads,
}) {
  @override
  String toString() =>
      'frame $frame: $pixels px up to $levels levels in $box'
      '${reads.map((read) => '\n  $read').join()}';
}

/// What a script does between frames, given the call that pumps each frame
/// that counts.
typedef GlassScript = Future<void> Function(Future<void> Function() frame);

/// The frames of [script] in which glass drawn as the plan decides stands
/// further than [bound] channel levels from the same frame with every read
/// drawn from the scene: an image that holds what the scene does not, or
/// shows it a step off, is a flicker where it is let go of.
///
/// The script runs twice from an empty screen, reads drawn from the scene
/// the first time and as the plan decides the second, and each frame it
/// counts is 1/120 s. Each run starts a fresh [MotionClock]: one shared by
/// both moves its frames by up to a microsecond in the second, enough to
/// lay text on the next pixel. Both runs must draw the same frames, and the
/// second must draw some read from an image; a difference out of every
/// read's footprint fails the test. The test's binding is a
/// [SceneCaptureBinding].
Future<List<GlassFlicker>> glassFlickers(
  WidgetTester tester,
  GlassScript script, {
  int bound = steadyGlassBound,
}) async {
  final binding = tester.binding as SceneCaptureBinding;
  final copies = debugLiquidGlassReadsCopies;
  final policy = debugGlassPolicy;
  addTearDown(() {
    debugLiquidGlassReadsCopies = copies;
    debugGlassPolicy = policy;
    binding.onScene = null;
  });
  debugLiquidGlassReadsCopies = true;

  debugGlassPolicy = policy.copyWith(
    maxPasses: 1 << 20,
    forceSource: (_, _) => ReadForce.scene,
  );
  final scenes = <Uint8List>[];
  await _record(tester, binding, script, scenes.add);

  debugGlassPolicy = policy;
  LiquidGlassFrameReport? report;
  void hear(LiquidGlassFrameReport heard) => report = heard;
  LiquidGlassFrameReports.addListener(hear);
  addTearDown(() => LiquidGlassFrameReports.removeListener(hear));
  final flickers = <GlassFlicker>[];
  var before = const <_ReadNote>[];
  var strays = 0;
  var frame = 0;
  var fromImages = 0;
  await _record(tester, binding, script, (blocks) {
    final reads = [
      for (final read in report?.reads ?? const <LiquidGlassReadReport>[])
        _ReadNote(read),
    ];
    fromImages += reads.where((read) => read.fromImage).length;
    frame++;
    if (frame > scenes.length) {
      fail('the plan drew more frames than the scene alone');
    }
    final ratio = tester.view.devicePixelRatio;
    final columns = (tester.view.physicalSize.width / _block).ceil();
    final found = _over(blocks, scenes[frame - 1], bound, columns);
    if (found != null) {
      final box = Rect.fromLTRB(
        found.left * _block / ratio,
        found.top * _block / ratio,
        (found.right + 1) * _block / ratio,
        (found.bottom + 1) * _block / ratio,
      );
      final over = [
        for (final read in reads)
          if (read.covers(box)) read.since(before),
        for (final read in before)
          if (read.covers(box) && !reads.any(read.same)) read.gone,
      ];
      if (over.isEmpty) {
        strays += found.blocks;
      } else {
        flickers.add(
          GlassFlicker(
            frame: frame,
            pixels: found.blocks * _block * _block,
            levels: found.levels,
            box: box,
            reads: over,
          ),
        );
      }
    }
    before = reads;
  });
  expect(frame, scenes.length, reason: 'both runs draw the same frames');
  expect(
    fromImages,
    isPositive,
    reason:
        'the plan drew no read from an image: the script compares the '
        'frame with itself',
  );
  expect(
    strays,
    0,
    reason: 'blocks out of every read differed: the runs went apart',
  );
  return flickers;
}

const _step = Duration(microseconds: 8333);

// The side of the blocks frames are compared in, in device pixels.
const _block = 4;

// Runs [script] from an empty screen and hands [onFrame] the mean of each
// block of each counted frame: of the last scene the view showed.
Future<void> _record(
  WidgetTester tester,
  SceneCaptureBinding binding,
  GlassScript script,
  void Function(Uint8List blocks) onFrame,
) async {
  await tester.pumpWidget(const SizedBox());
  MotionClock.debugReset();
  ui.Image? shown;
  binding.onScene = (scene) {
    final size = tester.view.physicalSize;
    shown?.dispose();
    shown = scene.toImageSync(size.width.round(), size.height.round());
  };
  Uint8List? last;
  await script(() async {
    if (last == null) await _loadImages(tester);
    await tester.pump(_step);
    final image = shown;
    if (image != null) {
      shown = null;
      final data = (await tester.runAsync(image.toByteData))!;
      last = _means(Uint8List.sublistView(data), image.width, image.height);
      image.dispose();
    }
    onFrame(last ?? fail('no scene was shown before the first counted frame'));
  });
  binding.onScene = null;
  shown?.dispose();
}

// Waits for the images the app asked for, so they land before the first
// counted frame in both runs alike.
Future<void> _loadImages(WidgetTester tester) async {
  final cache = PaintingBinding.instance.imageCache;
  for (var wait = 0; cache.pendingImageCount > 0; wait++) {
    if (wait == 400) fail('images still loading after 2 s');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
  }
  await tester.pump();
}

// The mean color of each block of the [width] x [height] pixels in [bytes],
// row by row, three channels a block.
Uint8List _means(Uint8List bytes, int width, int height) {
  final columns = (width / _block).ceil();
  final rows = (height / _block).ceil();
  final sums = Uint32List(columns * rows * 3);
  final counts = Uint16List(columns * rows);
  for (var y = 0; y < height; y++) {
    final row = (y ~/ _block) * columns;
    for (var x = 0; x < width; x++) {
      final at = (y * width + x) * 4;
      final block = row + x ~/ _block;
      sums[block * 3] += bytes[at];
      sums[block * 3 + 1] += bytes[at + 1];
      sums[block * 3 + 2] += bytes[at + 2];
      counts[block]++;
    }
  }
  return Uint8List.fromList([
    for (var i = 0; i < sums.length; i++) (sums[i] / counts[i ~/ 3]).round(),
  ]);
}

typedef _Found = ({
  int blocks,
  int levels,
  int left,
  int top,
  int right,
  int bottom,
});

// The blocks of [frame] further than [bound] from [scene], in rows of
// [columns].
_Found? _over(Uint8List frame, Uint8List scene, int bound, int columns) {
  var blocks = 0;
  var levels = 0;
  var left = 1 << 30;
  var top = 1 << 30;
  var right = -1;
  var bottom = -1;
  for (var block = 0; block < frame.length ~/ 3; block++) {
    final at = block * 3;
    final apart = math.max(
      (frame[at] - scene[at]).abs(),
      math.max(
        (frame[at + 1] - scene[at + 1]).abs(),
        (frame[at + 2] - scene[at + 2]).abs(),
      ),
    );
    if (apart <= bound) continue;
    blocks++;
    levels = math.max(levels, apart);
    final x = block % columns;
    final y = block ~/ columns;
    left = math.min(left, x);
    top = math.min(top, y);
    right = math.max(right, x);
    bottom = math.max(bottom, y);
  }
  if (blocks == 0) return null;
  return (
    blocks: blocks,
    levels: levels,
    left: left,
    top: top,
    right: right,
    bottom: bottom,
  );
}

// What a frame's report said of one read.
final class _ReadNote(LiquidGlassReadReport read) {
  final Rect area = read.footprint;
  final bool fromImage = switch (read.source) {
    LiquidGlassReadSource.image || LiquidGlassReadSource.heldImage => true,
    LiquidGlassReadSource.scene || LiquidGlassReadSource.backdrop => false,
  };
  final String text =
      '${read.source.name} nesting ${read.nesting} glass ${read.glassCount}'
      '${read.hasBand ? ' band' : ''}${read.changed ? ' changed' : ''}';

  bool covers(Rect box) => area.overlaps(box);

  // A read of the frame before is this one where it reads the same place
  // within a point, as a read follows its glass.
  bool same(_ReadNote other) =>
      (other.area.topLeft - area.topLeft).distance <= 1 &&
      (other.area.bottomRight - area.bottomRight).distance <= 1;

  String get _where =>
      'y${area.top.round()} h${area.height.round()} '
      'x${area.left.round()} w${area.width.round()}';

  String get gone => '$_where: $text -> gone';

  String since(List<_ReadNote> before) {
    final was = before.where(same).firstOrNull;
    if (was == null) return '$_where: new, $text';
    if (was.text == text) return '$_where: $text';
    return '$_where: ${was.text} -> $text';
  }
}
