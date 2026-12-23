import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

/// The opaque ground of a page, a sheet or a card: a layer that fills [rect]
/// with one opaque [color].
///
/// It draws what a picture of that fill draws, and tells the frame's composer
/// what no picture does: nothing under it shows there. Glass over a ground
/// reads what lies on the ground and nothing below it, so where the ground
/// moves with all it holds, as a page that slides in, the glass keeps what
/// it drew and moves along. Where no composer is installed it is a picture as
/// any other.
///
/// A render object that fills itself with an opaque color adds one in place
/// of drawing the rect (`PaintingContext.addLayer`) before it paints its
/// children, and always needs compositing then.
final class LiquidGlassGroundLayer extends PictureLayer {
  /// Fills [rect], in the coordinates the layer is added in, with [color].
  LiquidGlassGroundLayer(super.rect, {required this.color})
    : assert(color.a == 1, 'A ground hides all that lies under it.') {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(rect, Paint()..color = color);
    picture = recorder.endRecording();
  }

  /// The color it fills with.
  final Color color;

  /// What it fills, in the coordinates it was added in.
  Rect get rect => canvasBounds;
}
