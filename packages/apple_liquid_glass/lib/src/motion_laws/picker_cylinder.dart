import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// The cylinder an iOS 27 picker wheel turns its rows on, `UIPickerView`'s
/// and `UIDatePicker`'s wheels alike.
///
/// UIKit lays the rows of a wheel [height] points tall out in a table
/// [tableHeight] tall, 37.5 points past the wheel at either end, and turns
/// them on that table: n = ceil(2 tableHeight / row) rows a full turn, on
/// a radius of 1.05 tableHeight / pi. A row whose center lies d along the
/// wheel from the middle turns by 2 pi d / row / n about the wheel's axis,
/// R sin of that out from the middle and R (1 - cos) of it back, seen
/// through [perspective]. A 216 point picker with rows 32 apart turns them
/// in a table 291 tall: 19 rows a turn, 18.95 degrees apart, on a radius
/// of 97.26.
///
/// Measured: the law and the table UIKit's picker layout makes 75 points taller
/// than the wheel (picker passport, "Wheel geometry"), as the iOS 27.2
/// simulator and the iPhone 16 Pro's time wheels draw them. NEAR: UIKit's table
/// lands on the pixel grid, a sixth of a point below the middle on a 3x screen,
/// which turns its rows 0.1 degrees; this cylinder is centered.
///
/// See also:
///
///  * `GlassPicker` and `GlassDatePicker`, which show wheels on it.
///  * `RawGlassWheel`, the wheel both are built on.
@immutable
final class const GlassPickerCylinder({
  /// The wheel's height.
  required final double height,

  /// The distance between two rows along the wheel.
  required final double row,
}) {
  /// The cylinder of a wheel [height] points tall with rows [row] apart.
  this;

  /// The cylinder of a picker [height] points tall: rows 32 apart, 24
  /// under 216.
  factory GlassPickerCylinder.of(double height) =>
      GlassPickerCylinder(height: height, row: height < 216 ? 24 : 32);

  /// How strongly the wheel recedes from the viewer: UIKit's m34 of
  /// -0.0011 on the table.
  ///
  /// Measured on the iOS 27.2 simulator (picker passport, "Wheel law").
  static const double perspective = 0.0011;

  static const double _tableOverhang = 75;

  /// The height of the table the rows turn on.
  double get tableHeight => height + _tableOverhang;

  /// The rows one full turn holds.
  int get rowsPerTurn => (2 * tableHeight / row).ceil();

  /// The cylinder's radius.
  double get radius => 1.05 * tableHeight / math.pi;

  /// The angle between two rows, in radians.
  double get rowAngle => 2 * math.pi / rowsPerTurn;

  /// How far from the middle of the wheel, as seen, the center of a row
  /// [distance] along the wheel from it sits.
  double offsetOf(double distance) {
    final angle = distance / row * rowAngle;
    final depth = radius * (1 - math.cos(angle));
    return radius * math.sin(angle) / (1 + perspective * depth);
  }

  /// The diameter over the height of a list wheel [extent] tall that turns
  /// on this cylinder.
  double diameterRatioIn(double extent) => 2 * radius / extent;

  /// The squeeze that turns a list wheel [extent] tall by [rowAngle] a row.
  double squeezeIn(double extent) {
    final ratio = diameterRatioIn(extent);
    final visible = ratio < 1 ? math.pi / 2 : math.asin(1 / ratio);
    return 2 * row * visible / (extent * rowAngle);
  }

  @override
  bool operator ==(Object other) =>
      other is GlassPickerCylinder &&
      other.height == height &&
      other.row == row;

  @override
  int get hashCode => Object.hash(height, row);

  @override
  String toString() => 'GlassPickerCylinder(height: $height, row: $row)';
}
