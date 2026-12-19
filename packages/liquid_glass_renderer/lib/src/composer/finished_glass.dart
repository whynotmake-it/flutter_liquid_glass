import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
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
  late double _room;
  int _frame = 0;
  int _pass = 0;
  int _dueAt = _never;
  bool _drew = false;
  double _held = 0;

  static const int _never = 1 << 52;

  /// The first frame that finishes glass which draws the same until then.
  int get dueAt => _dueAt;

  /// Begins showing the glass of [frame] under [basis]: every glass over an
  /// image is shown again.
  void begin(int frame, PlanBasis basis) {
    _policy = basis.policy;
    final screen = basis.screen.size * basis.devicePixelRatio;
    _room = _policy.finishedShare * screen.width * screen.height;
    _frame = frame;
    _pass++;
    _dueAt = _never;
    _drew = false;
  }
}

/// One glass a [GlassFinisher] finishes.
@internal
final class FinishedGlass {
  GlassFinisher? _finisher;
  Object? _key;
  int _pass = -1;
  int _alikeSince = 0;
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
  /// [key] is equal while the shader draws the same pixels. [draw] draws the
  /// glass in the screen's device pixels, of which the image holds [device],
  /// and [show] records the picture of [bounds] that lays the image out again.
  PictureLayer? of(
    GlassFinisher finisher,
    Object key, {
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
      _alikeSince = finisher._frame;
    }
    _pass = finisher._pass;
    if (layer case final held?) return held;
    final policy = finisher._policy;
    final pixels = device.width * device.height;
    if (device.isEmpty || finisher._held + pixels > finisher._room) return null;
    final rent = policy.finishRent(pixels);
    final due = math.max(
      _alikeSince + (rent << _misses),
      finisher._frame + (finisher._drew ? 1 : 0),
    );
    if (finisher._frame < due) {
      finisher._dueAt = math.min(finisher._dueAt, due);
      return null;
    }
    finisher
      .._drew = true
      .._held += pixels;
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
    finisher._held -= _pixels;
    _pixels = 0;
    _layer.layer = null;
    _image?.dispose();
    _image = null;
  }
}
