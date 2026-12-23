import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/windows.dart';

Widget _app(Widget child) => MediaQuery(
  data: const MediaQueryData(size: Size(402, 874)),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(child: child),
  ),
);

void main() {
  testWidgets('a page control across the foot follows the pages and turns '
      'them', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final shown = <int>[];
    await tester.pumpWidget(
      _app(
        GlassPageView(
          onPageChanged: shown.add,
          children: const [Text('One'), Text('Two'), Text('Three')],
        ),
      ),
    );
    final control = find.byType(GlassPageControl);
    expect(tester.widget<GlassPageControl>(control).page, 0);
    expect(tester.getRect(control).bottom, 874);
    expect(tester.getCenter(control).dx, 201);
    await tester.fling(find.text('One'), const Offset(-200, 0), 1000);
    await tester.settleMotion();
    expect(shown, [1]);
    expect(tester.widget<GlassPageControl>(control).page, 1);
    final rect = tester.getRect(control);
    await tester.tapAt(rect.centerRight - const Offset(8, 0));
    await tester.settleMotion();
    expect(shown, [1, 2]);
    expect(find.text('Three'), findsOneWidget);
  });

  testWidgets('one page hides the control unless it shows always; never '
      'shows none', (tester) async {
    await tester.pumpWidget(_app(const GlassPageView(children: [Text('One')])));
    expect(find.byType(GlassPageControl), findsNothing);
    await tester.pumpWidget(
      _app(
        const GlassPageView(
          indexDisplay: GlassPageIndexDisplay.always,
          children: [Text('One')],
        ),
      ),
    );
    expect(find.byType(GlassPageControl), findsOneWidget);
    await tester.pumpWidget(
      _app(
        const GlassPageView(
          indexDisplay: GlassPageIndexDisplay.never,
          children: [Text('One'), Text('Two')],
        ),
      ),
    );
    expect(find.byType(GlassPageControl), findsNothing);
  });

  testWidgets('a control that comes or goes leaves the pages as they are', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    var built = 0;
    Widget pages(GlassPageIndexDisplay display) => _app(
      GlassPageView(
        indexDisplay: display,
        children: [
          const Text('One'),
          _Counted('Two', onInit: () => built++),
        ],
      ),
    );
    await tester.pumpWidget(pages(GlassPageIndexDisplay.always));
    await tester.fling(find.text('One'), const Offset(-200, 0), 1000);
    await tester.settleMotion();
    expect(find.text('Two').hitTestable(), findsOneWidget);
    for (final display in [
      GlassPageIndexDisplay.never,
      GlassPageIndexDisplay.always,
    ]) {
      await tester.pumpWidget(pages(display));
      expect(find.text('Two').hitTestable(), findsOneWidget);
    }
    expect(built, 1);
    expect(
      tester.widget<GlassPageControl>(find.byType(GlassPageControl)).page,
      1,
    );
  });

  testWidgets('the control stands on the page that shows after pages go and '
      'come back', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final controller = PageController(initialPage: 4);
    addTearDown(controller.dispose);
    Future<void> show(int count) async {
      await tester.pumpWidget(
        _app(
          GlassPageView(
            controller: controller,
            children: [for (var i = 0; i < count; i++) Text('$i')],
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(
        tester.widget<GlassPageControl>(find.byType(GlassPageControl)).page,
        controller.page!.round(),
      );
    }

    await show(5);
    await show(3);
    expect(controller.page, 2);
    await show(5);
    expect(controller.page, 2);
  });

  testWidgets('pages stand the spacing apart, each as wide as the view', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final controller = PageController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageView(
          controller: controller,
          pageSpacing: 20,
          children: const [
            SizedBox.expand(key: Key('one')),
            SizedBox.expand(key: Key('two')),
          ],
        ),
      ),
    );
    expect(tester.getRect(find.byKey(const Key('one'))).width, 402);
    controller.jumpTo(211);
    await tester.pump();
    final one = tester.getRect(find.byKey(const Key('one')));
    final two = tester.getRect(find.byKey(const Key('two')));
    expect(two.left - one.right, 20);
    expect(two.width, 402);
  });

  testWidgets('a drag starts moving the pages 10 points in, then follows '
      'the finger', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      _app(
        const GlassPageView(
          children: [
            SizedBox.expand(key: Key('one')),
            SizedBox.expand(key: Key('two')),
          ],
        ),
      ),
    );
    final gesture = await tester.startGesture(const Offset(300, 400));
    await gesture.moveBy(const Offset(-9, 0));
    await tester.pump();
    expect(tester.getRect(find.byKey(const Key('one'))).left, 0);
    await gesture.moveBy(const Offset(-1.5, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(-20, 0));
    await tester.pump();
    expect(
      tester.getRect(find.byKey(const Key('one'))).left,
      closeTo(-(30.5 - 10), 0.6),
    );
    await gesture.up();
  });

  testWidgets('vertical pages turn up and down and show no page control', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const GlassPageView(
          scrollDirection: Axis.vertical,
          children: [Text('One'), Text('Two')],
        ),
      ),
    );
    expect(find.byType(GlassPageControl), findsNothing);
    await tester.fling(find.text('One'), const Offset(0, -200), 1000);
    await tester.settleMotion();
    expect(find.text('Two'), findsOneWidget);
    expect(find.text('One'), findsNothing);
  });

  testWidgets('the builder form builds pages as they come near and counts '
      'them in its control', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final built = <int>{};
    Widget view(int count) => _app(
      GlassPageView.builder(
        itemCount: count,
        itemBuilder: (context, index) {
          built.add(index);
          return Text('Page $index');
        },
      ),
    );
    await tester.pumpWidget(view(30));
    expect(find.text('Page 0'), findsOneWidget);
    expect(built, isNot(contains(29)));
    expect(built.length, lessThan(4));
    final control = find.byType(GlassPageControl);
    expect(tester.widget<GlassPageControl>(control).count, 30);
    await tester.tapAt(
      tester.getRect(control).centerRight - const Offset(8, 0),
    );
    await tester.settleMotion();
    expect(find.text('Page 1'), findsOneWidget);
    expect(built, isNot(contains(29)));
    await tester.pumpWidget(view(1));
    expect(find.byType(GlassPageControl), findsNothing);
  });
}

class const _Counted(final String text, {required final VoidCallback onInit})
    extends StatefulWidget {
  @override
  State<_Counted> createState() => _CountedState();
}

class _CountedState() extends State<_Counted> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => Text(widget.text);
}
