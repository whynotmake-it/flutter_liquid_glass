import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter_test/flutter_test.dart';

/// The side of the smallest target a finger takes, in points: the Human
/// Interface Guidelines' 44, written here once for the tests that hold it.
const double touchTarget = 44;

/// Expects a body shorter than [touchTarget] to take a tap 1 point inside
/// the target it is centred in, above its centre, and, unless [beyond] is
/// false, none 1 point past the target below it; [acted] counts what the
/// taps did.
Future<void> expectTapExtension(
  WidgetTester tester,
  Finder body,
  int Function() acted, {
  bool beyond = true,
}) async {
  final center = tester.getCenter(body);
  expect(tester.getSize(body).height, lessThan(touchTarget));
  final before = acted();
  await tester.tapAt(center - const Offset(0, touchTarget / 2 - 1));
  await tester.settleMotion();
  expect(acted(), before + 1, reason: 'a tap 1 point inside the target acts');
  if (beyond) {
    await tester.tapAt(center + const Offset(0, touchTarget / 2 + 1));
    await tester.settleMotion();
    expect(acted(), before + 1, reason: 'a tap 1 point past the target');
  }
}
