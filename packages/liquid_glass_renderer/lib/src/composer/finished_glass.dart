import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/frame_clock.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/work.dart';

/// Finishes the glass of one view that draws the same frame after frame over
/// an image: what its shader draws goes once into an image at the screen's
/// pixels, and the scene shows that.
///
/// A scene is drawn whole whatever moved in it, so glass at rest over an
/// image runs its shader over all of its copy again in every frame: a sheet
/// in each frame of a slider dragged under it. On the Pixel 6a the finished
/// sheet of the gallery's slider page took 160 mW off the 790 the page drew.
///
/// NEAR: the image holds 8 bits a channel of premultiplied color, so where
/// glass is see-through, as along its edge, it lies up to a channel level
/// off what the shader draws. In the Pixel's screenshots of three gallery
/// pages two pixels of a bar's rim lay four levels off, and nothing else that
/// held still lay more than one.
@internal
final class GlassFinisher {
  late PlanPolicy _policy;
  late FrameClock _clock;
  late double _room;
  int _pass = 0;
  bool _drew = false;
  double _held = 0;
  final _finished = <FinishedGlass>{};

  // The glass that waits: the frame its image pays from, and the frame that
  // last changed it.
  final _waiting = <({int pays, int stillSince})>[];

  int get _frame => _clock.frame;

  /// Whether glass that drew the same since it was last shown is finished in
  /// the frame [clock] stands at.
  bool isDue(FrameClock clock) => _waiting.any(
    (glass) => clock.frame >= glass.pays && _isStill(glass.stillSince, clock),
  );

  /// Whether glass shown in the frame [clock] stands at is finished within
  /// [PlanPolicy.stepFrames] that change nothing.
  bool settles(FrameClock clock) => _waiting.any(
    (glass) => glass.pays - clock.frame <= PlanPolicy.stepFrames,
  );

  bool _isStill(int since, FrameClock clock) =>
      clock.since(since) >= _policy.finishAfter;

  /// Begins showing the glass of the frame [clock] stands at under [basis]:
  /// every glass over an image is shown again. What the last pass did not
  /// show, as the glass of a page another covered, is let go of: it would be
  /// drawn again as it comes back, and holds room for what shows.
  void begin(FrameClock clock, PlanBasis basis) {
    _policy = basis.policy;
    _clock = clock;
    final screen = basis.screen.size * basis.devicePixelRatio;
    _room = _policy.finishedShare * screen.width * screen.height;
    for (final glass in _finished.toList()) {
      if (glass._pass != _pass) glass.drop();
    }
    _pass++;
    _drew = false;
    _waiting.clear();
  }
}

/// One glass a [GlassFinisher] finishes.
@internal
final class FinishedGlass {
  GlassFinisher? _finisher;
  Object? _key;
  int _pass = -1;
  int _keyedAt = 0;
  int _misses = 0;
  int _drawnAt = 0;
  double _pixels = 0;
  ui.Image? _image;
  final _layer = LayerHandle<PictureLayer>();

  /// The layer that shows the finished glass, or null while its shader draws.
  PictureLayer? get layer => _layer.layer;

  /// What showing it does in every frame.
  Map<LiquidGlassPassKind, LiquidGlassPassWork> get work => {
    LiquidGlassPassKind.finished: LiquidGlassPassWork(
      pixels: _pixels.round(),
      reads: _pixels.round(),
    ),
  };

  /// The finished glass where [finisher] holds it or draws it this frame,
  /// null where the shader draws.
  ///
  /// [key] is equal while the shader draws the same pixels, whose frames
  /// count from [stillSince], what last changed them: an image bought for
  /// glass at rest changes the key and none of its pixels. [draw] draws the
  /// glass in the screen's device pixels, of which the image holds [device],
  /// and [show] records the picture of [bounds] that lays the image out again.
  PictureLayer? of(
    GlassFinisher finisher,
    Object key, {
    required int stillSince,
    required DeviceBox device,
    required Rect bounds,
    required void Function(Canvas canvas) draw,
    required ui.Picture Function(void Function(Canvas canvas) image) show,
  }) {
    // Shown in every pass, glass that draws the same binds the same atlas. A
    // page is drawn over once no glass holds it, so glass back after a pass
    // without it may bind the same place of a page with other shapes in it.
    if (!identical(_finisher, finisher) ||
        _pass != finisher._pass - 1 ||
        _key != key ||
        finisher._held > finisher._room) {
      drop();
      _finisher = finisher;
      _key = key;
      _keyedAt = finisher._frame;
    }
    _pass = finisher._pass;
    if (layer case final held?) return held;
    final policy = finisher._policy;
    final pixels = device.width * device.height;
    if (device.isEmpty || finisher._held + pixels > finisher._room) return null;
    final pays = [
      stillSince + (policy.finishRent(pixels) << _misses),
      _keyedAt + 1,
      if (finisher._drew) finisher._frame + 1,
    ].reduce(math.max);
    if (finisher._frame < pays ||
        !finisher._isStill(stillSince, finisher._clock)) {
      finisher._waiting.add((pays: pays, stillSince: stillSince));
      return null;
    }
    finisher
      .._drew = true
      .._held += pixels
      .._finished.add(this);
    _pixels = pixels;
    _drawnAt = finisher._frame;
    final recorder = ui.PictureRecorder();
    draw(Canvas(recorder)..translate(-device.left, -device.top));
    final picture = recorder.endRecording();
    final image = _image = picture.toImageSync(
      device.width.round(),
      device.height.round(),
    );
    picture.dispose();
    if (!kReleaseMode) {
      GlassWork.addPass(LiquidGlassPassKind.glass, passOver(device.size));
    }
    return _layer.layer = PictureLayer(bounds)
      ..picture = show(
        (canvas) => canvas.drawImage(
          image,
          device.topLeft,
          ui.Paint()
            ..filterQuality = ui.FilterQuality.none
            ..isAntiAlias = false,
        ),
      );
  }

  /// Lets go of the finished glass: the shader draws what is shown next.
  void drop() {
    _key = null;
    final finisher = _finisher;
    if (_image == null || finisher == null) return;
    // Glass that changed before its image paid for itself waits longer for
    // the next.
    final paid =
        finisher._frame - _drawnAt >= finisher._policy.finishRent(_pixels);
    _misses = paid ? 0 : math.min(_misses + 1, PlanPolicy.maxWaitDoublings);
    finisher
      .._held -= _pixels
      .._finished.remove(this);
    _pixels = 0;
    _layer.layer = null;
    _image?.dispose();
    _image = null;
  }
}
