import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The top of the scroll view's first row (keyed 0), which a pull moves.
double firstRowTop(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(const ValueKey(0))).dy;

/// Puts a finger down mid-screen and pulls it down [by] points, 20 points
/// a frame; the finger stays down.
Future<TestGesture> pullRefresh(WidgetTester tester, double by) async {
  final gesture = await tester.startGesture(const Offset(201, 300));
  for (var moved = 0.0; moved < by; moved += 20) {
    await gesture.moveBy(const Offset(0, 20));
    await tester.pump(glassPumpStep);
  }
  return gesture;
}
