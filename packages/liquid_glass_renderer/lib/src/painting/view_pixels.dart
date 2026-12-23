import 'dart:ui';

import 'package:liquid_glass_renderer/src/painting/screen_place.dart';
import 'package:meta/meta.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4;

/// A rect of the screen's device pixels whose edges lie on whole pixels.
///
/// Only [ViewPixels] rounds a logical rect into one, so a box is rounded once
/// and whatever is laid out from it counts whole pixels.
@internal
extension type const DeviceBox._(Rect rect) {
  /// The left edge, in device pixels.
  double get left => rect.left;

  /// The top edge, in device pixels.
  double get top => rect.top;

  /// The right edge, in device pixels.
  double get right => rect.right;

  /// The bottom edge, in device pixels.
  double get bottom => rect.bottom;

  /// The width, in device pixels.
  double get width => rect.width;

  /// The height, in device pixels.
  double get height => rect.height;

  /// The top left corner.
  Offset get topLeft => rect.topLeft;

  /// The size, in device pixels.
  Size get size => rect.size;

  /// Whether the box holds no pixel.
  bool get isEmpty => rect.isEmpty;

  /// The pixels both boxes hold.
  DeviceBox intersect(DeviceBox other) =>
      DeviceBox._(rect.intersect(other.rect));

  /// The box moved by [by], whole device pixels.
  DeviceBox movedBy(Offset by) => DeviceBox._(rect.shift(by));

  /// The box grown to whole cells of [share] device pixels along each side,
  /// on a grid anchored at the screen's origin.
  DeviceBox outTo(int share) => share == 1
      ? this
      : DeviceBox._(
          Rect.fromLTRB(
            (left / share).floorToDouble() * share,
            (top / share).floorToDouble() * share,
            (right / share).ceilToDouble() * share,
            (bottom / share).ceilToDouble() * share,
          ),
        );

  /// The pixels across the box of a copy whose pixels hold [share] device
  /// pixels along each side.
  (int, int) pixelsOn(int share) =>
      ((width / share).round(), (height / share).round());

  /// The box grown to hold [pixels], a rect whose edges lie on whole device
  /// pixels.
  DeviceBox holding(Rect pixels) => DeviceBox._(rect.expandToInclude(pixels));
}

// Impeller reuses an offscreen target only at exactly the same size, and
// allocating one stalls the frame (11-36 ms on a Pixel 10).
const _pixelBucket = 64;

// How far off whole pixels of a copy an edge [ViewPixels.cover] keeps on
// them lies, in that copy's pixels: a rect laid out from a box and scaled
// back lands a hair off them. [ViewPixels.nearest] takes an edge as far off
// a tie for one on it.
const _hair = 1e-6;

// The most device pixels along each side one pixel of a copy holds.
const _mostShare = 16;

// The least a rect reaches along each side, in device pixels, that holds
// some of the screen ([ViewPixels.holdsPixels]): twice the four hairs of the
// coarsest copy's pixels the two covers a read's layer is laid out by round
// off its edges.
const _leastHeld = 8 * _mostShare * _hair;

/// The screen's device pixels: the one ratio a frame's glass lays its copies
/// out at.
@internal
extension type const ViewPixels(double devicePixelRatio) {
  /// [rect] (logical pixels) grown to whole cells of [share] device pixels
  /// along each side, on a grid anchored at the screen's origin.
  ///
  /// A rect laid out from a box and scaled back lands a hair off its pixels
  /// (837 / 2.625 * 2.625 is 836.999...); it stays on them, or covering it
  /// again would grow it by a pixel.
  DeviceBox cover(Rect rect, {int share = 1}) {
    final pixels = devicePixelRatio / share;
    return DeviceBox._(
      Rect.fromLTRB(
        (rect.left * pixels + _hair).floorToDouble() * share,
        (rect.top * pixels + _hair).floorToDouble() * share,
        (rect.right * pixels - _hair).ceilToDouble() * share,
        (rect.bottom * pixels - _hair).ceilToDouble() * share,
      ),
    );
  }

  /// How many device pixels hold some of [rect] (logical pixels).
  int countIn(Rect rect) {
    final (width, height) = cover(rect).pixelsOn(1);
    return width * height;
  }

  /// [by] (logical pixels) in device pixels where it is a whole number of
  /// them along each side, or null.
  Offset? wholePixels(Offset by) {
    final pixels = by * devicePixelRatio;
    final whole = Offset(pixels.dx.roundToDouble(), pixels.dy.roundToDouble());
    final off = pixels - whole;
    const slack = 1e-3;
    return off.dx.abs() <= slack && off.dy.abs() <= slack ? whole : null;
  }

  /// Whether [rect] (logical pixels) holds some of the screen's pixels at
  /// every share a copy of it is laid out at: it reaches further along each
  /// side than [cover] rounds off its edges at sixteen device pixels a side.
  /// A sliver under that, a 7800th of a device pixel, shows no level of any
  /// pixel.
  bool holdsPixels(Rect rect) =>
      rect.width * devicePixelRatio > _leastHeld &&
      rect.height * devicePixelRatio > _leastHeld;

  /// [box] in logical pixels.
  Rect logical(DeviceBox box) => Rect.fromLTRB(
    box.left / devicePixelRatio,
    box.top / devicePixelRatio,
    box.right / devicePixelRatio,
    box.bottom / devicePixelRatio,
  );

  /// [point] (logical pixels) moved up and left to the corner of the device
  /// pixel it lies in.
  Offset cornerOf(Offset point) => Offset(
    (point.dx * devicePixelRatio).floorToDouble() / devicePixelRatio,
    (point.dy * devicePixelRatio).floorToDouble() / devicePixelRatio,
  );

  /// [rect] (logical pixels, in any space the screen's pixels are whole in)
  /// grown out to whole pixels.
  Rect outward(Rect rect) => logical(cover(rect));

  /// [rect] (logical pixels, in any space the screen's pixels are whole in)
  /// shrunk to the whole pixels it covers, empty where it covers none.
  Rect inward(Rect rect) {
    final pixels = devicePixelRatio;
    final inside = Rect.fromLTRB(
      (rect.left * pixels - _hair).ceilToDouble() / pixels,
      (rect.top * pixels - _hair).ceilToDouble() / pixels,
      (rect.right * pixels + _hair).floorToDouble() / pixels,
      (rect.bottom * pixels + _hair).floorToDouble() / pixels,
    );
    return inside.isEmpty ? Rect.zero : inside;
  }

  /// The device pixels along each side of [size] (logical pixels) grown to
  /// whole pixels: [whole], counted.
  ({int width, int height}) pixelsOf(Size size) => (
    width: (size.width * devicePixelRatio).ceil(),
    height: (size.height * devicePixelRatio).ceil(),
  );

  /// [size] (logical pixels) grown to whole pixels.
  Size whole(Size size) => Size(
    (size.width * devicePixelRatio).ceilToDouble() / devicePixelRatio,
    (size.height * devicePixelRatio).ceilToDouble() / devicePixelRatio,
  );

  /// The buffer of glass whose layer-local [bounds] (logical pixels) reach
  /// [padding] further: its edges on the nearest whole pixels.
  Rect bufferOf(Rect bounds, double padding) =>
      nearest(bounds.inflate(padding));

  /// [buffer] with its size grown to whole pixels from its top left.
  Rect wholeSized(Rect buffer) => buffer.topLeft & whole(buffer.size);

  /// [rect] (logical pixels, in any space the screen's pixels are whole in)
  /// with each edge moved to the nearest whole pixel.
  ///
  /// Half-pixel ties go the same way on both sides of zero: roundToDouble
  /// rounds them away from zero, so a buffer moved across the origin would
  /// change size by a pixel, and a retained translated buffer must match one
  /// rasterized at the destination. An edge a hair off a tie goes the way of
  /// the tie: a control's edge often lies half a pixel in (44 points are 115.5
  /// pixels at 2.625), and one that moves by whole pixels lands a hair to
  /// either side of it.
  Rect nearest(Rect rect) => Rect.fromLTRB(
    _nearest(rect.left),
    _nearest(rect.top),
    _nearest(rect.right),
    _nearest(rect.bottom),
  );

  double _nearest(double edge) =>
      (edge * devicePixelRatio + 0.5 + _hair).floorToDouble() /
      devicePixelRatio;

  /// [rect] (logical pixels) grown outward to multiples of 64 device pixels,
  /// for a render target that would otherwise change size every frame.
  Rect bucket(Rect rect) {
    final logicalBucket = _pixelBucket / devicePixelRatio;
    return Rect.fromLTRB(
      (rect.left / logicalBucket).floorToDouble() * logicalBucket,
      (rect.top / logicalBucket).floorToDouble() * logicalBucket,
      (rect.right / logicalBucket).ceilToDouble() * logicalBucket,
      (rect.bottom / logicalBucket).ceilToDouble() * logicalBucket,
    );
  }
}

/// [rect], in the coordinates [toDevice] maps to device pixels, grown to the
/// whole device pixels around it, or shrunk to those inside it when
/// [inward]; null where [toDevice] turns it ([Turned]).
@internal
Rect? onWholeDevicePixels(Rect rect, Matrix4 toDevice, {bool inward = false}) {
  if (ScreenPlace.of(toDevice) is Turned) return null;
  final m = toDevice.storage;
  double snap(double at, double axisScale, double shift, {required bool up}) {
    final pixel = at * axisScale + shift;
    return ((up ? pixel.ceilToDouble() : pixel.floorToDouble()) - shift) /
        axisScale;
  }

  return Rect.fromLTRB(
    snap(rect.left, m[0], m[12], up: inward),
    snap(rect.top, m[5], m[13], up: inward),
    snap(rect.right, m[0], m[12], up: !inward),
    snap(rect.bottom, m[5], m[13], up: !inward),
  );
}
