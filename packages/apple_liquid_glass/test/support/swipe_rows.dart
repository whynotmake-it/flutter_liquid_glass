import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The width of the host the raw swipe tests lay a row out in.
const swipeHostWidth = 400.0;

/// The width of each action the raw swipe tests build.
const swipeActionWidth = 80.0;

/// The open strip of two actions: UIKit's 10 point margins and gap around
/// the buttons.
const swipeStrip = 10 + swipeActionWidth + 10 + swipeActionWidth + 10;

/// A drag with no speed at its release opens the row only past half its
/// strip, 25 points of slop before it: this one opens it.
const swipeOpen = 150.0;

/// A WidgetsApp that lays [child] out top left in a [swipeHostWidth] square,
/// built anew on every pump.
Widget swipeHost(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, _) => Directionality(
        textDirection: direction,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: swipeHostWidth, height: 400, child: child),
        ),
      ),
    );

/// Drags the row that shows [name] by [dx], with no slop, and waits for it
/// to rest.
Future<void> swipeRow(WidgetTester tester, String name, double dx) async {
  await tester.drag(find.text(name), Offset(dx, 0), touchSlopX: 0);
  await tester.settleMotion();
}

/// The left edge of the text [name].
double leftOf(WidgetTester tester, String name) =>
    tester.getTopLeft(find.text(name)).dx;
