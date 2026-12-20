import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The tab bar's own glass, in global coordinates: the first surface its
/// selector draws, at its frame's rect.
Rect tabBarBody(WidgetTester tester) {
  final body = find
      .descendant(
        of: find.byType(RawGlassSelector),
        matching: find.byType(GlassSurface),
      )
      .first;
  final rect =
      tester.widget<GlassSurface>(body).frame!.value.rect ??
      Offset.zero & tester.getSize(body);
  return rect.shift(tester.getTopLeft(body));
}

/// Drags the content up by [distance] from [from] in 20 frames, holds the
/// finger still for 200 ms so the lift flings nothing, lifts it and waits
/// for the motion to rest.
Future<void> dragContentUp(
  WidgetTester tester,
  double distance, {
  Offset from = const Offset(201, 400),
}) async {
  final gesture = await tester.startGesture(from);
  for (var i = 0; i < 20; i++) {
    await gesture.moveBy(Offset(0, -distance / 20));
    await tester.pump(glassPumpStep);
  }
  await tester.pump(const Duration(milliseconds: 200));
  await gesture.up();
  await tester.settleMotion();
}

/// The tab scaffold's own sidebar button, the one that stands apart from
/// the sidebar, found by its type: its label is also the dimming's and the
/// sidebar toggle's, and it reads none while it leaves.
Finder get scaffoldSidebarButton => find.byWidgetPredicate(
  (widget) => '${widget.runtimeType}' == '_SidebarButton',
  description: "the tab scaffold's sidebar button",
);
