import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/surfaces/scroll_edge.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/pinned_headers.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/windows.dart';

const _header = 30.0;
const _row = 50.0;
const _rows = 20;

Widget _app(Widget child) => MediaQuery(
  data: const MediaQueryData(
    size: Size(402, 874),
    devicePixelRatio: 3,
    padding: EdgeInsets.only(top: 62, bottom: 34),
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(child: child),
  ),
);

Widget _section() => GlassPinnedSection(
  header: const SizedBox(height: _header, child: Text('Header')),
  slivers: [
    SliverList.builder(
      itemCount: _rows,
      itemBuilder: (context, i) => SizedBox(height: _row, child: Text('$i')),
    ),
  ],
);

void main() {
  Future<void> phone(WidgetTester tester) async {
    iPhoneWithoutSafeArea.apply(tester);
  }

  testWidgets("an app's pinned section grows the bar's edge effect by its "
      'header while the header is pinned, and lets it go once the section '
      'has scrolled past the bar', (tester) async {
    await phone(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: const PreferredSize(
            preferredSize: Size.fromHeight(54),
            child: SizedBox(height: 54),
          ),
          child: GlassContentScroll(
            child: Builder(
              builder: (context) => CustomScrollView(
                controller: controller,
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.only(
                      top: MediaQuery.paddingOf(context).top,
                    ),
                  ),
                  _section(),
                  const SliverToBoxAdapter(child: SizedBox(height: 2000)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    const line = 62.0 + 54;
    const end = _header + _rows * _row;
    double header() => tester.getTopLeft(find.text('Header')).dy;
    double reach() => tester
        .widgetList<ScrollEdgeBand>(find.byType(ScrollEdgeBand))
        .map((band) => band.details)
        .firstWhere((edge) => edge.edge == AxisDirection.up)
        .reach!
        .value;
    expect(header(), line);
    expect(reach(), 0, reason: 'a header at rest on the bar is not pinned');

    controller.jumpTo(100);
    await tester.pump();
    expect(header(), line);
    expect(reach(), _header);
    expect(
      find.byType(FlatScrollEdge).first,
      paints..rect(rect: const Rect.fromLTWH(0, 0, 402, line + 40 + _header)),
      reason: 'the soft band, 40 past the bar, grows by the header',
    );

    controller.jumpTo(end - _header + 10);
    await tester.pump();
    expect(header(), moreOrLessEquals(line - 10), reason: 'pushed up');
    expect(reach(), _header);

    controller.jumpTo(end - 1);
    await tester.pump();
    expect(reach(), _header, reason: "the section's end is past the bar");

    controller.jumpTo(end);
    await tester.pump();
    expect(reach(), 0, reason: "the section's end is at the bar");

    controller.jumpTo(end + 200);
    await tester.pump();
    expect(reach(), 0);

    controller.jumpTo(100);
    await tester.pump();
    expect(reach(), _header);
  });

  testWidgets('outside a content scroll the header pins at the scroll '
      "view's top and grows no edge effect", (tester) async {
    await phone(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        CustomScrollView(
          controller: controller,
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
            _section(),
            const SliverToBoxAdapter(child: SizedBox(height: 2000)),
          ],
        ),
      ),
    );
    expect(tester.getTopLeft(find.text('Header')).dy, 100);
    expect(
      find.ancestor(
        of: find.byType(GlassPinnedSection),
        matching: find.byType(PinnedHeaderScope),
      ),
      findsNothing,
    );

    controller.jumpTo(300);
    await tester.pump();
    expect(tester.getTopLeft(find.text('Header')).dy, 0);
    expect(find.byType(ScrollEdgeBand), findsNothing);

    controller.jumpTo(100 + _rows * _row + 10);
    await tester.pump();
    expect(tester.getTopLeft(find.text('Header')).dy, moreOrLessEquals(-10));
    expect(tester.takeException(), isNull);
  });
}
