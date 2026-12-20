import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _title = Key('title');

Widget _app(GlobalKey<NavigatorState> navigator) => WidgetsApp(
  navigatorKey: navigator,
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(padding: const EdgeInsets.only(top: 62, bottom: 34)),
    child: GlassTestScope(child: child!),
  ),
  home: const GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: Text('Root page with a fairly long title'),
    ),
    child: ColoredBox(color: Color(0xFFFFFFFF)),
  ),
);

// An icon whose glyph is [glyph] wide: two of 23.67 make the probe's 99.33
// point group, three of 23.56 its 152.67 one.
GlassBarItem _icon(int i, double glyph) => GlassBarItem(
  icon: SizedBox(width: glyph, height: 22),
  semanticLabel: 'item $i',
  onPressed: () {},
);

void main() {
  // The probe's titles, as wide as UIKit drew them, by the items on their
  // right: a title past its room is a box wider than the bar.
  for (final (name, width, items, glyph, left, right) in [
    ('very long, 2 items', 600.0, 2, 23.67, 72.0, 274.67),
    ('medium, 2 items', 193.33, 2, 23.67, 72.0, 265.33),
    ('"Settings", no items', 66.67, 0, 0.0, 167.67, 234.33),
    ('23 characters, no items', 207.33, 0, 0.0, 97.33, 304.67),
    ('long, 3 items', 600.0, 3, 23.56, 72.0, 221.33),
    ('"Mid title", 1 item', 64.33, 1, 22.0, 168.67, 233.0),
  ]) {
    testWidgets('next to a back capsule, $name: the title keeps 12 points to '
        'the back capsule and to the items, centered where it fits, else '
        'from the leading slot, then truncated; never behind the capsule '
        '(bars passport, long titles next to the back capsule)', (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_app(navigator));
      await tester.pump();
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(
            builder: (_) => GlassPageScaffold(
              navigationBar: GlassNavigationBar(
                title: SizedBox(key: _title, width: width, height: 20),
                trailing: [for (var i = 0; i < items; i++) _icon(i, glyph)],
              ),
              child: const ColoredBox(color: Color(0xFFFFFFFF)),
            ),
          ),
        ),
      );
      await tester.settleMotion();
      final capsules = [
        for (final surface in tester.widgetList<GlassSurface>(
          find.byType(GlassSurface),
        ))
          if (surface.frame?.value case final frame?
              when frame.rect != null &&
                  frame.rect != Rect.zero &&
                  frame.opacity > 0)
            frame.rect!,
      ]..sort((a, b) => a.left.compareTo(b.left));
      final back = capsules.first;
      expect(back.left, closeTo(16, 0.01));
      expect(back.width, closeTo(44, 0.01));
      if (items >= 2) {
        expect(
          capsules.last.left,
          closeTo(items == 2 ? 286.67 : 233.33, 0.05),
        );
      }
      final title = tester.getRect(find.byKey(_title));
      expect(title.left, closeTo(left, 0.5));
      expect(title.right, closeTo(right, 0.5));
      expect(title.left, greaterThanOrEqualTo(back.right + 12 - 0.01));
      if (items > 0) {
        expect(
          title.right,
          lessThanOrEqualTo(capsules.last.left - 12 + 0.01),
        );
      }
    });
  }
}
