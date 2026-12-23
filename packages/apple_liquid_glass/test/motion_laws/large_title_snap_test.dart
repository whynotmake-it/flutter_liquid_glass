import 'package:apple_liquid_glass/src/motion_laws/large_title_snap.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a release snaps to the nearer end of the title, and one at an end '
      'stays', () {
    expect(LargeTitleSnap.target(25, 52), 0);
    expect(LargeTitleSnap.target(30, 52), 52);
    expect(LargeTitleSnap.target(0.4, 52), isNull);
    expect(LargeTitleSnap.target(51.6, 52), isNull);
  });
}
