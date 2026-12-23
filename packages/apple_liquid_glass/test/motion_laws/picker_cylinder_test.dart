import 'dart:math' as math;

import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a 216 point picker turns its rows in a table 291 tall: 19 rows of '
      '32 a turn on a radius of 97.27; under 216 rows are 24', () {
    final cylinder = GlassPickerCylinder.of(216);
    expect(cylinder.row, 32);
    expect(cylinder.tableHeight, 291);
    expect(cylinder.rowsPerTurn, 19);
    expect(cylinder.radius, moreOrLessEquals(97.27, epsilon: 0.015));
    expect(GlassPickerCylinder.of(180).row, 24);
    expect(GlassPickerCylinder.of(180).rowsPerTurn, 22);
  });

  test(
    "a 216 point wheel's rows turn and recede as the iOS 27.2 simulator's "
    'transforms show them, its table a sixth of a point below the middle',
    () {
      // Picker passport, "Wheel law": each row's sin and cos of its turn and
      // its depth, four rows above the band and four below.
      final cylinder = GlassPickerCylinder.of(216);
      const shift = 1 / 6;
      for (final (rows, sin, cos, depth) in [
        (-1, 0.3231, 0.9464, -5.2155),
        (-2, 0.6129, 0.7902, -20.4053),
        (-3, 0.8362, 0.5484, -43.9235),
        (-4, 0.9690, 0.2472, -73.2214),
        (1, 0.3263, 0.9453, -5.3243),
        (2, 0.6156, 0.7881, -20.6111),
        (3, 0.8381, 0.5455, -44.2040),
        (4, 0.9698, 0.2438, -73.5462),
      ]) {
        final distance = rows.abs() * cylinder.row + rows.sign * shift;
        final angle = distance / cylinder.row * cylinder.rowAngle;
        expect(math.sin(angle), moreOrLessEquals(sin, epsilon: 1e-4));
        expect(math.cos(angle), moreOrLessEquals(cos, epsilon: 1e-4));
        expect(
          -cylinder.radius * (1 - math.cos(angle)),
          moreOrLessEquals(depth, epsilon: 0.01),
        );
      }
    },
  );

  test('taller rows keep the table and turn further: 50 point rows tilt to '
      '0.867 and 0.50, 44 point rows to 0.90, 0.62 and 0.22', () {
    for (final (row, tilts) in [
      (50.0, [0.867, 0.50]),
      (44.0, [0.90, 0.62, 0.22]),
    ]) {
      final cylinder = GlassPickerCylinder(height: 216, row: row);
      for (var i = 0; i < tilts.length; i++) {
        expect(
          math.cos((i + 1) * cylinder.rowAngle),
          moreOrLessEquals(tilts[i], epsilon: 0.005),
          reason: 'row $row, neighbour ${i + 1}',
        );
      }
    }
  });

  test("the iPhone 16 Pro's 172 point time wheels: rows 32 apart, their "
      'neighbours 31.3, 56.7 and 71.9 points from the middle', () {
    const cylinder = GlassPickerCylinder(height: 172, row: 32);
    expect(cylinder.rowsPerTurn, 16);
    expect(cylinder.radius, moreOrLessEquals(82.55, epsilon: 0.01));
    for (final (rows, measured) in [(1, 31.3), (2, 56.7), (3, 71.9)]) {
      expect(
        cylinder.offsetOf(rows * 32.0),
        moreOrLessEquals(measured, epsilon: 0.35),
        reason: 'row $rows',
      );
    }
  });

  test('a list wheel turns by the row angle whether its diameter is under '
      'its height or over it', () {
    for (final (height, extent) in [(216.0, 216.0), (90.0, 90.0)]) {
      final cylinder = GlassPickerCylinder.of(height);
      final ratio = cylinder.diameterRatioIn(extent);
      final visible = ratio < 1 ? math.pi / 2 : math.asin(1 / ratio);
      // A list wheel turns a row d along it by 2 d visible / (extent
      // squeeze).
      final angle =
          2 * cylinder.row * visible / (extent * cylinder.squeezeIn(extent));
      expect(angle, moreOrLessEquals(cylinder.rowAngle, epsilon: 1e-12));
    }
    expect(GlassPickerCylinder.of(90).diameterRatioIn(90), greaterThan(1));
  });
}
