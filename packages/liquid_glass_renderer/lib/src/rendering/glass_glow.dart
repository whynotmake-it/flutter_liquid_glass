import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';
import 'package:liquid_glass_renderer/src/rendering/frame_shapes.dart';
import 'package:meta/meta.dart';

/// Paints [glow] inside the canvas's clip, which the caller sets to the
/// glass's silhouette, faded by [visibility].
///
/// iOS composes a touch glow over its glass as a plus blend, then a color
/// dodge: the wash adds to every channel, and the spot multiplies them by
/// `1 + gain exp(-r^2 / (2 sigma^2))`, clamped at white, which is a color
/// dodge of white at the level `1 - 1 / multiplier`.
@internal
void paintGlassGlow(
  Canvas canvas,
  DrawnGlow glow, {
  required double visibility,
}) {
  if (visibility == 0) return;
  if (glow.drawsWash) {
    final wash = (glow.wash * visibility).clamp(0.0, 1.0);
    canvas.drawPaint(
      Paint()
        ..color = Color.from(alpha: 1, red: wash, green: wash, blue: wash)
        ..blendMode = BlendMode.plus,
    );
  }
  if (glow.drawsSpot) {
    final reach = glow.sigma * _spotReach;
    Color white(double t) {
      final d = t * _spotReach;
      final multiplier = 1 + glow.gain * math.exp(-0.5 * d * d);
      final level = visibility * (1 - 1 / multiplier);
      return Color.from(alpha: 1, red: level, green: level, blue: level);
    }

    canvas.drawCircle(
      glow.center,
      reach,
      Paint()
        ..blendMode = BlendMode.colorDodge
        ..shader = ui.Gradient.radial(glow.center, reach, [
          for (final t in _spotStops)
            if (t < 1) white(t) else const Color(0xFF000000),
        ], _spotStops),
    );
  }
}

/// Paints the glow of each of [shapes] that glows, cut to its own
/// silhouette, or to [body], the edge of the one body the shapes form, with
/// the layer's origin at [offset].
@internal
void paintShapeGlows(
  Canvas canvas,
  Iterable<FrameShape> shapes,
  Offset offset, {
  Path? body,
}) {
  for (final drawn in shapes) {
    final glow = drawn.glow;
    if (glow == null) continue;
    final shape = drawn.shape;
    canvas
      ..save()
      ..translate(offset.dx, offset.dy);
    if (body != null) canvas.clipPath(body);
    canvas.transform(drawn.toLayer.storage);
    if (body == null) {
      canvas.clipPath(
        shape.shape.getOuterPath(Offset.zero & shape.renderObject.paintSize),
      );
    }
    paintGlassGlow(canvas, glow, visibility: shape.appearance.visibility);
    canvas.restore();
  }
}

// The spot ends three and a half sigmas out, where it lifts a channel by
// less than a level.
const double _spotReach = 3.5;

// Sixteen even steps hold the spot within a level of its Gaussian at gains
// up to 2.
const List<double> _spotStops = [
  0, 1 / 16, 2 / 16, 3 / 16, 4 / 16, 5 / 16, 6 / 16, 7 / 16, //
  8 / 16, 9 / 16, 10 / 16, 11 / 16, 12 / 16, 13 / 16, 14 / 16, 15 / 16, 1,
];
