import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:liquid_glass_renderer/painting.dart';

/// Rounded boxes laid out for inner loops: per box its center, half
/// extents and the radius of its top corners and of its bottom corners,
/// each clamped to half its thickness.
///
/// A sheet's glass rounds its top corners less than its bottom ones, as
/// UIKit's one SDF element of a floating sheet does; every point of a box
/// lies on the side of its center that gives it its radius.
///
/// The menu's fused outline, the plain union of rounded boxes and the
/// popover's field measure distances and optical corners through it.
@internal
class OutlineBoxes(List<RRect> shapes) {
  /// Lays out [shapes], whose top corners share one circular radius and
  /// whose bottom corners share one.
  this : length = shapes.length, _data = Float64List(shapes.length * 6) {
    for (var i = 0; i < shapes.length; i++) {
      final shape = shapes[i];
      assertRowUniformCorners(shape);
      final hx = shape.width / 2;
      final hy = shape.height / 2;
      final half = math.min(hx, hy);
      _data[i * 6] = shape.center.dx;
      _data[i * 6 + 1] = shape.center.dy;
      _data[i * 6 + 2] = hx;
      _data[i * 6 + 3] = hy;
      _data[i * 6 + 4] = math.min(shape.tlRadiusX, half);
      _data[i * 6 + 5] = math.min(shape.blRadiusX, half);
    }
  }

  /// The number of boxes.
  final int length;

  final Float64List _data;

  /// The x of box [i]'s center.
  double centerX(int i) => _data[i * 6];

  /// The y of box [i]'s center.
  double centerY(int i) => _data[i * 6 + 1];

  /// Half the width of box [i].
  double halfX(int i) => _data[i * 6 + 2];

  /// Half the height of box [i].
  double halfY(int i) => _data[i * 6 + 3];

  /// The radius of box [i]'s top corners, at most [halfMinor].
  double topRadius(int i) => _data[i * 6 + 4];

  /// The radius of box [i]'s bottom corners, at most [halfMinor].
  double bottomRadius(int i) => _data[i * 6 + 5];

  /// The radius of box [i]'s corners on the side of its center [y] lies.
  double radiusAt(int i, double y) =>
      y < _data[i * 6 + 1] ? _data[i * 6 + 4] : _data[i * 6 + 5];

  /// The half thickness of box [i].
  double halfMinor(int i) => math.min(_data[i * 6 + 2], _data[i * 6 + 3]);

  /// The corner radius box [i]'s optical normals turn on for an exact
  /// [radius] of its: [radius] times
  /// [LiquidGlassField.opticalCornerScale], at most [halfMinor].
  double opticalOf(int i, double radius) =>
      math.min(radius * LiquidGlassField.opticalCornerScale, halfMinor(i));

  /// The optical radius of box [i]'s corners on the side of its center [y]
  /// lies ([opticalOf]).
  double opticalRadiusAt(int i, double y) => opticalOf(i, radiusAt(i, y));

  /// Whether box [i]'s optical normals ever differ from its exact ones:
  /// false for a capsule or a circle, whose corners are already as round
  /// as its thickness allows.
  bool turns(int i) {
    final half = halfMinor(i);
    final top = _data[i * 6 + 4];
    final bottom = _data[i * 6 + 5];
    return (top > 0 && top < half) || (bottom > 0 && bottom < half);
  }

  /// The signed distance from (x, y) to box [i].
  double distance(int i, double x, double y) {
    final r = radiusAt(i, y);
    final qx = (x - _data[i * 6]).abs() - _data[i * 6 + 2] + r;
    final qy = (y - _data[i * 6 + 1]).abs() - _data[i * 6 + 3] + r;
    return boxDistance(qx, qy, r);
  }

  /// Whether (x, y) lies where box [i]'s optical normals can differ from
  /// its exact ones: in the square of a corner of the optical radius.
  bool inOpticalCorner(int i, double x, double y) {
    final optical = opticalRadiusAt(i, y);
    return (x - _data[i * 6]).abs() > _data[i * 6 + 2] - optical &&
        (y - _data[i * 6 + 1]).abs() > _data[i * 6 + 3] - optical;
  }

  /// Whether [x] may lie in the columns of box [i]'s optical corners, top
  /// or bottom: the horizontal half of [inOpticalCorner], which a row
  /// then decides ([inOpticalCornerRows]).
  bool inOpticalCornerColumns(int i, double x) =>
      (x - _data[i * 6]).abs() >
      _data[i * 6 + 2] -
          math.max(
            opticalOf(i, _data[i * 6 + 4]),
            opticalOf(i, _data[i * 6 + 5]),
          );

  /// Whether [y] lies in the rows of box [i]'s optical corners: the
  /// vertical half of [inOpticalCorner].
  bool inOpticalCornerRows(int i, double y) =>
      (y - _data[i * 6 + 1]).abs() > _data[i * 6 + 3] - opticalRadiusAt(i, y);

  /// The rotation from box [i]'s exact normal at (x, y) to its optical
  /// normal, the one a corner [LiquidGlassField.opticalCornerScale] times
  /// rounder gives, as (cos, sin) written into [out] at [at].
  void opticalTurn(int i, double x, double y, Float64List out, int at) {
    final exact = radiusAt(i, y);
    final optical = opticalOf(i, exact);
    final px = x - _data[i * 6];
    final py = y - _data[i * 6 + 1];
    final ax = px.abs() - _data[i * 6 + 2];
    final ay = py.abs() - _data[i * 6 + 3];
    writeOpticalTurn(
      exact: exact,
      optical: optical,
      ox: ax + optical,
      oy: ay + optical,
      ex: ax + exact,
      ey: ay + exact,
      mirrored: (px < 0) != (py < 0),
      out: out,
      at: at,
    );
  }
}

/// Writes into [out] at [at], as (cos, sin), the rotation from a rounded
/// box's exact normal at a point to its optical one.
///
/// [ex], [ey] are the point's offsets past the inner corner of the exact
/// radius [exact] along each axis, [ox], [oy] past that of the [optical]
/// radius, both measured in the box's quadrant; [mirrored] is true in the
/// two quadrants whose axes turn the other way. Outside the optical
/// corner, or where the optical radius is no rounder, the turn is none.
@internal
@pragma('vm:prefer-inline')
void writeOpticalTurn({
  required double exact,
  required double optical,
  required double ox,
  required double oy,
  required double ex,
  required double ey,
  required bool mirrored,
  required Float64List out,
  required int at,
}) {
  out[at] = 1;
  out[at + 1] = 0;
  if (optical <= exact || ox <= 0 || oy <= 0) return;
  double enx;
  double eny;
  if (ex > 0 && ey > 0) {
    final length = math.sqrt(ex * ex + ey * ey);
    enx = ex / length;
    eny = ey / length;
  } else if (ex > ey) {
    enx = 1;
    eny = 0;
  } else {
    enx = 0;
    eny = 1;
  }
  final length = math.sqrt(ox * ox + oy * oy);
  final onx = ox / length;
  final ony = oy / length;
  out[at] = enx * onx + eny * ony;
  out[at + 1] = (enx * ony - eny * onx) * (mirrored ? -1 : 1);
}

/// Normalizes the (cos, sin) pair at [at], blended from several turns.
@internal
void normalizeTurn(Float64List turn, int at) {
  final c = turn[at];
  final s = turn[at + 1];
  final length = math.sqrt(c * c + s * s);
  if (length < 1e-9) {
    turn[at] = 1;
    turn[at + 1] = 0;
  } else {
    turn[at] = c / length;
    turn[at + 1] = s / length;
  }
}

/// The signed distance of a rounded box from its corner-relative offsets
/// [qx], [qy] (the distance past the box's inner rectangle along each
/// axis) and its corner radius [r].
@internal
double boxDistance(double qx, double qy, double r) {
  double outside;
  if (qx > 0) {
    outside = qy > 0 ? math.sqrt(qx * qx + qy * qy) : qx;
  } else {
    outside = qy > 0 ? qy : 0;
  }
  final inner = qx > qy ? qx : qy;
  return outside + (inner < 0 ? inner : 0.0) - r;
}

/// Whether rounded box [outer] covers rounded box [inner]: every corner
/// circle of [inner] lies inside it, and with them, [outer] being convex,
/// all of [inner].
@internal
bool encloses(RRect outer, RRect inner) {
  final boxes = OutlineBoxes([outer, inner]);
  for (final (sx, sy) in const [
    (-1.0, -1.0),
    (1.0, -1.0),
    (-1.0, 1.0),
    (1.0, 1.0),
  ]) {
    final r = sy < 0 ? boxes.topRadius(1) : boxes.bottomRadius(1);
    final x = boxes.centerX(1) + sx * (boxes.halfX(1) - r);
    final y = boxes.centerY(1) + sy * (boxes.halfY(1) - r);
    if (boxes.distance(0, x, y) > -r) return false;
  }
  return true;
}

/// Asserts that [shape]'s top corners share one circular radius and its
/// bottom corners share one, which [OutlineBoxes] requires.
@internal
void assertRowUniformCorners(RRect shape) {
  assert(
    shape.tlRadiusX == shape.tlRadiusY &&
        shape.blRadiusX == shape.blRadiusY &&
        shape.tlRadius == shape.trRadius &&
        shape.blRadius == shape.brRadius,
    'Glass distance fields require circular corners, one radius for the top '
    'two and one for the bottom two.',
  );
}

/// Asserts that [shape]'s four corners share one circular radius, which
/// the distance fields of glass bodies require.
@internal
void assertUniformCorners(RRect shape) {
  assert(
    shape.tlRadiusX == shape.tlRadiusY &&
        shape.tlRadius == shape.trRadius &&
        shape.tlRadius == shape.blRadius &&
        shape.tlRadius == shape.brRadius,
    'Glass distance fields require uniform circular corner radii.',
  );
}
