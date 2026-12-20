import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter_test/flutter_test.dart';

List<double> _widths(double width, int count) => const SegmentedSelectorLayout()
    .geometry(width, (size) => size, List.filled(count, 30))
    .slots
    .map((slot) => slot.width)
    .toList();

void main() {
  test('equal segments take whole points, the floor of their share with '
      'what the last floor dropped, the last the ceiling (iPhone 16 Pro, '
      '362 points)', () {
    expect(_widths(362, 3), [120, 121, 121]);
    expect(_widths(362, 4), [90, 91, 90, 91]);
    expect(_widths(362, 5), [72, 72, 72, 72, 73]);
  });
}
