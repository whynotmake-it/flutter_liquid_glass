import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/rendering.dart';

import 'capturing_view.dart';

/// The key of the [RepaintBoundary] a scroll-edge host test reads its page
/// from.
const scrollEdgePage = ValueKey('page');

/// The one scroll-edge band the page draws.
LiquidGlassBackdropFilterLayer scrollEdgeBand(WidgetTester tester) =>
    tester.layers.whereType<LiquidGlassBackdropFilterLayer>().single;

/// Pumps [page] afresh on a new controller, jumps it to [offset] and waits
/// for what the jump moves to rest.
Future<void> scrollPage(
  WidgetTester tester,
  Widget Function(ScrollController controller) page, {
  double offset = 200,
}) async {
  final controller = ScrollController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(page(controller));
  await tester.pump();
  controller.jumpTo(offset);
  await tester.settleMotion();
}

/// The page [scrollPage] scrolls, read at [pixelRatio] from the boundary
/// keyed [scrollEdgePage].
Future<RgbaPixels> scrolledPixels(
  WidgetTester tester,
  Widget Function(ScrollController controller) page, {
  double offset = 200,
  double pixelRatio = 1,
}) async {
  await scrollPage(tester, page, offset: offset);
  return boundaryPixels(
    tester,
    find.byKey(scrollEdgePage),
    pixelRatio: pixelRatio,
  );
}

/// The mean difference of the red, green and blue of [a] and [b] over a
/// band's rows: the 300 by 110 points top left.
double meanDifferenceInBand(RgbaPixels a, RgbaPixels b) {
  var sum = 0;
  var count = 0;
  for (var y = 0; y < (110 * a.pixelRatio).floor(); y++) {
    for (var x = 0; x < (300 * a.pixelRatio).floor(); x++) {
      final p = a.rgbaAt(x, y);
      final q = b.rgbaAt(x, y);
      sum += (p.r - q.r).abs() + (p.g - q.g).abs() + (p.b - q.b).abs();
      count += 3;
    }
  }
  return sum / count;
}
