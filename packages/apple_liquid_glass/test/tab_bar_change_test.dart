import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'motion_laws/support/onset.dart' show criticalStep;

class const _Tabs() extends StatefulWidget {
  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState() extends State<_Tabs> {
  List<String> ids = const ['a', 'b', 'c'];

  void change(List<String> next) => setState(() => ids = next);

  @override
  Widget build(BuildContext context) => GlassTabBar(
    destinations: [
      for (final id in ids)
        GlassTabDestination(
          id: id,
          icon: const SizedBox.square(dimension: 24),
          label: Text(id),
        ),
    ],
    selectedIndex: 0,
    onDestinationSelected: (_) {},
  );
}

Widget _app(Widget child) => MediaQuery(
  data: const MediaQueryData(),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 402),
          child: child,
        ),
      ),
    ),
  ),
);

// The selector keys a tab's regular look by the destination's id.
Finder _item(String id) => find.byWidgetPredicate(
  (widget) => switch (widget.key) {
    ValueKey(:final value) => value == (0, (id, null)),
    _ => false,
  },
);

// Where the tab is drawn: its layer's offset in the view, not
// where layout put it.
double _drawn(WidgetTester tester, String id) {
  final box = tester.renderObject<RenderBox>(_item(id));
  Layer? layer = box.debugLayer;
  var origin = Offset.zero;
  while (layer != null) {
    if (layer is OffsetLayer) origin += layer.offset;
    layer = layer.parent;
  }
  return origin.dx + box.size.width / 2;
}

double _opacity(WidgetTester tester, String id) {
  Layer? layer = tester.renderObject<RenderBox>(_item(id)).debugLayer;
  var opacity = 1.0;
  while (layer != null) {
    if (layer is OpacityLayer) opacity *= layer.alpha! / 255;
    layer = layer.parent;
  }
  return opacity;
}

void main() {
  testWidgets("tabs change as UIKit's setTabs(animated:) runs: the tabs on "
      'a critically damped 0.3 s spring whatever the caller gave, a new one '
      'fading in out of the place of the tab before it, a removed one fading '
      'on 0.2 s (iOS 27.2 simulator)', (tester) async {
    await tester.pumpWidget(_app(const _Tabs()));
    await tester.pump();
    final tabs = tester.state<_TabsState>(find.byType(_Tabs));
    final b0 = _drawn(tester, 'b');
    final a0 = _drawn(tester, 'a');

    withSpring(
      const Spring.response(0.8),
      () => tabs.change(['a', 'x', 'b', 'c']),
    );
    await tester.pump();
    final xStart = _drawn(tester, 'x');
    await tester.pumpMotionFrames(6);
    final b1 = _drawn(tester, 'b');
    await tester.settleMotion();
    final b2 = _drawn(tester, 'b');
    final share = (b1 - b0) / (b2 - b0);
    expect(share, closeTo(criticalStep(0.3, 0.096), 0.12));
    expect(xStart, closeTo(a0, 6), reason: 'out of the place of a');
    expect(_opacity(tester, 'x'), 1);

    withSpring(const Spring.response(0.8), () => tabs.change(['a', 'b', 'c']));
    await tester.pump();
    await tester.pumpMotionFrames(6);
    expect(_opacity(tester, 'x'), closeTo(1 - criticalStep(0.2, 0.096), 0.12));
  });
}
