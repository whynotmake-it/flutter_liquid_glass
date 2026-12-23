import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/shape_set.dart';

// A shape's row: [width] by [height], its distances scaled by [scale], the
// first of its blend group where [first].
List<double> _row(
  double width,
  double height, {
  required bool first,
  double scale = 1,
}) => ShapeSet.row(
  type: RawShapeType.roundedRectangle,
  width: width,
  height: height,
  radius: 0,
  center: Offset.zero,
  distanceScale: scale,
  blend: 10,
  startsGroup: first,
);

ShapeSet _set(List<List<double>> rows, {List<double>? visibilities}) =>
    ShapeSet.rows(
      shapes: [for (final row in rows) ...row],
      boxes: List.filled(rows.length * 4, 0),
      appearances: [
        for (final visibility
            in visibilities ?? List<double>.filled(rows.length, 1))
          WornAppearance(
            tint: const Color(0x00000000),
            visibility: visibility,
            colorModel: const WornColorModel.direct(
              blursAs: Ios27RegularLook(
                brightness: Brightness.light,
              ),
            ),
          ),
      ],
    );

void main() {
  test('glass that blends takes its lens from the smallest of its group', () {
    final set = _set([
      _row(160, 100, first: true),
      _row(70, 70, first: false),
      _row(300, 200, first: true),
      _row(44, 400, first: true),
      _row(120, 120, first: false),
      _row(64, 500, first: false),
    ]);
    expect(
      [for (var i = 0; i < set.count; i++) set.lensOf(i)],
      [35, 35, 100, 22, 22, 22],
    );
  });

  test('the lens is as large as the shape is drawn', () {
    final set = _set([
      _row(100, 100, first: true, scale: 0.5),
      _row(80, 80, first: false),
    ]);
    expect(set.lensOf(0), 25);
    expect(set.lensOf(1), 25);
  });

  test('glass that shows less moves the lens of its group by that share', () {
    List<double> lenses(double visibility) {
      final set = _set(
        [
          _row(96, 96, first: true),
          _row(96, 96, first: false),
          _row(40, 40, first: false),
        ],
        visibilities: [1, 1, visibility],
      );
      return [for (var i = 0; i < set.count; i++) set.lensOf(i)];
    }

    // Glass that just started to show leaves its neighbours' lens almost as
    // it was, rather than taking all of it down to its own at once.
    expect(lenses(0.01), everyElement(closeTo(47.72, 1e-9)));
    expect(lenses(0.5), everyElement(34));
    expect(lenses(1), everyElement(20));
  });

  test('glass that fades as one keeps the lens of its smallest shape', () {
    final set = _set(
      [_row(96, 96, first: true), _row(40, 40, first: false)],
      visibilities: [0.3, 0.3],
    );
    expect(set.lensOf(0), 20);
    final lone = _set([_row(40, 40, first: true)], visibilities: [0.01]);
    expect(lone.lensOf(0), 20);
  });
}
