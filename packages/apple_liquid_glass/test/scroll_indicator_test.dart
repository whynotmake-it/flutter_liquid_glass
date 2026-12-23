import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'motion/fixtures/work_meter.dart';
import 'support/device_time.dart';
import 'support/windows.dart';

Widget _app(Widget child, {BorderRadius? corners}) => MediaQuery(
  data: MediaQueryData(
    size: const Size(402, 874),
    devicePixelRatio: 3,
    padding: const EdgeInsets.only(top: 62, bottom: 34),
    displayCornerRadii: corners,
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(child: child),
  ),
);

PreferredSizeWidget _bar(double height) => PreferredSize(
  preferredSize: Size.fromHeight(height),
  child: SizedBox(height: height),
);

// 6000 points of rows: under the iPhone's 62 and 34 point insets the scroll
// range is the scroll API passport's 5222 ("Vertical track").
Widget _rows({ScrollController? controller, int count = 120}) => ListView(
  controller: controller,
  children: [
    for (var i = 0; i < count; i++) SizedBox(height: 50, child: Text('Row $i')),
  ],
);

Widget _page({
  ScrollController? controller,
  PreferredSizeWidget? navigationBar,
  Object? flashTrigger,
  int count = 120,
}) => GlassPageScaffold(
  navigationBar: navigationBar,
  child: GlassContentScroll(
    indicatorsFlashTrigger: flashTrigger,
    child: _rows(controller: controller, count: count),
  ),
);

RenderGlassScrollIndicator _indicator(WidgetTester tester) =>
    tester.renderObject(find.byType(GlassScrollIndicator).first);

Future<void> _wait(WidgetTester tester, double seconds) async {
  for (var left = seconds; left > 1e-9; left -= 0.016) {
    await tester.pump(glassPumpStep);
  }
}

Future<TestGesture> _scroll(WidgetTester tester, double by) async {
  final gesture = await tester.startGesture(const Offset(200, 500));
  for (var i = 0; i < 10; i++) {
    await gesture.moveBy(Offset(0, -by / 10));
    await tester.pump(glassPumpStep);
  }
  return gesture;
}

double _band(WidgetTester tester, AxisDirection edge) {
  final band = tester
      .widgetList<ScrollEdgeBand>(find.byType(ScrollEdgeBand))
      .firstWhere((band) => band.details.edge == edge);
  return tester.getSize(find.byWidget(band.paint)).height;
}

void main() {
  testWidgets('a content scroll shows the indicator over its scroll view '
      'while it scrolls and hides it a second after it stops, over half a '
      'second (scroll API passport, "Scroll indicators")', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(_app(_page()));
    final indicator = _indicator(tester);
    expect(indicator.motion.opacity, 0);
    expect(indicator, paintsExactlyCountTimes(#drawRRect, 0));

    final gesture = await _scroll(tester, 200);
    expect(indicator.motion.opacity, greaterThan(0));
    await _wait(tester, 0.5);
    await gesture.up();
    await tester.pump(glassPumpStep);
    expect(indicator.motion.opacity, 1);
    expect(indicator, paints..rrect());

    await _wait(tester, 0.9);
    expect(indicator.motion.opacity, 1);
    await _wait(tester, 0.3);
    expect(indicator.motion.opacity, inExclusiveRange(0, 1));
    await _wait(tester, 0.4);
    expect(indicator.motion.opacity, 0);
    expect(indicator, paintsExactlyCountTimes(#drawRRect, 0));
  });

  testWidgets('a press on the indicator is an ordinary pan until the '
      'indicator shows whole and rests; then a press held 0.115 s grabs it, '
      'and the content follows it point for point', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final now = pinDeviceTime(tester);
    await tester.pumpWidget(_app(_page(controller: controller)));
    final indicator = _indicator(tester);

    final hidden = indicator.thumb!;
    final pan = await tester.createGesture();
    await pan.down(hidden.center, timeStamp: now());
    await _wait(tester, 0.3);
    expect(indicator.motion.isExpanded, isFalse);
    for (var i = 0; i < 6; i++) {
      await pan.moveBy(const Offset(0, -10), timeStamp: now());
      await tester.pump(glassPumpStep);
    }
    expect(controller.offset, inInclusiveRange(30, 60));
    expect(indicator.motion.isExpanded, isFalse);
    await _wait(tester, 0.6);
    await pan.up(timeStamp: now());
    await _wait(tester, 0.3);
    expect(indicator.motion.grabbableAt(indicator.motion.clock.now), isTrue);

    final from = controller.offset;
    final thumb = indicator.thumb!;
    final grab = await tester.createGesture();
    await grab.down(thumb.center, timeStamp: now());
    await _wait(tester, 0.08);
    expect(indicator.motion.isExpanded, isFalse);
    await _wait(tester, 0.2);
    expect(indicator.motion.isExpanded, isTrue);
    expect(indicator.motion.thickness, greaterThan(7));
    expect(controller.offset, from);

    for (var i = 0; i < 5; i++) {
      await grab.moveBy(const Offset(0, 10), timeStamp: now());
      await tester.pump(glassPumpStep);
    }
    expect(indicator.thumb!.top - thumb.top, closeTo(50, 0.01));
    expect(controller.offset - from, closeTo(50 * indicator.scrubRatio, 1 / 6));
    expect(indicator.scrubRatio, closeTo(8.1935, 1e-4));
    await grab.up(timeStamp: now());
    await _wait(tester, 0.5);
    expect(controller.offset - from, closeTo(50 * indicator.scrubRatio, 1 / 6));
    expect(indicator.motion.thickness, closeTo(3, 0.05));
  });

  testWidgets('a page that goes while a finger scrubs its indicator goes '
      'without an error', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final now = pinDeviceTime(tester);
    await tester.pumpWidget(_app(_page(controller: controller)));
    final indicator = _indicator(tester);
    final pan = await _scroll(tester, 60);
    await _wait(tester, 0.6);
    await pan.up();
    await _wait(tester, 0.3);
    expect(indicator.motion.grabbableAt(indicator.motion.clock.now), isTrue);
    final grab = await tester.createGesture();
    await grab.down(indicator.thumb!.center, timeStamp: now());
    await _wait(tester, 0.3);
    for (var i = 0; i < 3; i++) {
      await grab.moveBy(const Offset(0, 10), timeStamp: now());
      await tester.pump(glassPumpStep);
    }
    expect(controller.offset, greaterThan(100));
    await tester.pumpWidget(_app(const SizedBox()));
    expect(tester.takeException(), isNull);
    await grab.up(timeStamp: now());
  });

  testWidgets("a new trigger value flashes the indicator, as SwiftUI's "
      'scrollIndicatorsFlash(trigger:) does, over content that does not fit', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(_app(_page(flashTrigger: 0)));
    final indicator = _indicator(tester);
    await _wait(tester, 0.2);
    expect(indicator.motion.opacity, 0);

    await tester.pumpWidget(_app(_page(flashTrigger: 1)));
    await _wait(tester, 0.6);
    expect(indicator.motion.opacity, 1);
    await _wait(tester, 1);
    expect(indicator.motion.opacity, 0);

    await tester.pumpWidget(_app(_page(flashTrigger: 1)));
    await _wait(tester, 0.3);
    expect(indicator.motion.opacity, 0);

    await tester.pumpWidget(_app(_page(flashTrigger: 2, count: 5)));
    await _wait(tester, 0.3);
    expect(_indicator(tester).motion.opacity, 0);
  });

  testWidgets('the track keeps clear of the bars, the home indicator and the '
      'display corners (scroll API passport, "Vertical track")', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(_page(controller: controller)));
    var thumb = _indicator(tester).thumb!;
    expect(thumb.top, 65);
    expect(thumb.height, closeTo(744 * 874 / 6096, 0.01));
    expect(thumb.right, 399);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    expect(_indicator(tester).thumb!.bottom, closeTo(809, 1e-9));

    await tester.pumpWidget(
      _app(
        _page(controller: controller),
        corners: const BorderRadius.all(Radius.circular(80)),
      ),
    );
    controller.jumpTo(0);
    await tester.pump();
    thumb = _indicator(tester).thumb!;
    expect(thumb.top, 83);

    await tester.pumpWidget(
      _app(_page(controller: controller, navigationBar: _bar(54))),
    );
    controller.jumpTo(0);
    await tester.pump();
    expect(_indicator(tester).thumb!.top, 119);
  });

  testWidgets('a frame of scroll repaints the indicator and rebuilds no '
      'widget', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(_app(_page()));
    final indicator = _indicator(tester);
    final gesture = await _scroll(tester, 100);
    final before = indicator.thumb!.top;
    final meter = await WorkMeter.watch(() async {
      for (var i = 0; i < 5; i++) {
        await gesture.moveBy(const Offset(0, -10));
        await tester.pump(glassPumpStep);
      }
    });
    expect(indicator.thumb!.top, greaterThan(before));
    expect([for (final element in meter.rebuilt) element.widget], isEmpty);
    await gesture.up();
  });

  testWidgets('a nested vertical scroll view gets an indicator of its own, '
      'its track within its own box', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          child: GlassContentScroll(
            child: ListView(
              children: [
                SizedBox(height: 300, child: _rows()),
                for (var i = 0; i < 40; i++) const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      ),
    );
    final indicators = tester
        .renderObjectList<RenderGlassScrollIndicator>(
          find.byType(GlassScrollIndicator),
        )
        .toList();
    expect(indicators, hasLength(2));
    final inner = indicators.last;
    expect(inner.size.height, 300);
    expect(inner.insets, EdgeInsets.zero);
    expect(inner.displayCorners, BorderRadius.zero);
    expect(inner.thumb!.top, 3);
  });

  testWidgets("scroll views that share a controller, as a route's primary "
      'one, each show their own indicator', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final shared = ScrollController();
    addTearDown(shared.dispose);
    await tester.pumpWidget(
      _app(
        PrimaryScrollController(
          controller: shared,
          child: GlassPageScaffold(
            child: GlassContentScroll(
              child: Row(
                children: [
                  for (final side in ['left', 'right'])
                    Expanded(
                      child: ListView(
                        key: Key(side),
                        primary: true,
                        children: [
                          for (var i = 0; i < 120; i++)
                            const SizedBox(height: 50),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(shared.positions, hasLength(2));
    final indicators = tester
        .renderObjectList<RenderGlassScrollIndicator>(
          find.byType(GlassScrollIndicator),
        )
        .toList();
    expect(indicators, hasLength(2));
    expect(indicators.map((indicator) => indicator.position).toSet(), {
      ...shared.positions,
    });

    await tester.drag(find.byKey(const Key('left')), const Offset(0, -200));
    await tester.pump(glassPumpStep);
    expect(indicators.first.motion.opacity, greaterThan(0));
    expect(indicators.last.motion.opacity, 0);
    expect(indicators.first.thumb!.top, greaterThan(65));
    expect(indicators.last.thumb!.top, 65);
  });

  testWidgets('showsIndicators: false puts no indicator over the scroll '
      'view', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          child: GlassContentScroll(showsIndicators: false, child: _rows()),
        ),
      ),
    );
    expect(find.byType(GlassScrollIndicator), findsNothing);
  });

  testWidgets('a soft band dissolves no farther than 120 points past the '
      'system inset: 120 under a toolbar and a tab bar, 156 inline, 182 '
      'under a bar with a prompt (bars passport, "Scroll edge pocket, '
      'measured layer by layer")', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    const soft = GlassScrollEdgeEffects(
      top: GlassScrollEdgeEffect.soft,
      bottom: GlassScrollEdgeEffect.soft,
    );
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          toolbar: GlassToolbar(
            items: [GlassBarItem(label: const Text('Edit'), onPressed: () {})],
          ),
          child: GlassContentScroll(edgeEffects: soft, child: _rows()),
        ),
      ),
    );
    await tester.pump();
    expect(_band(tester, AxisDirection.down), 120);

    await tester.pumpWidget(
      _app(
        GlassTabScaffold(
          tabs: [
            for (final name in ['One', 'Two'])
              GlassTab(
                id: name,
                icon: const SizedBox.square(dimension: 24),
                label: Text(name),
                builder: (context) => GlassPageScaffold(
                  child: GlassContentScroll(edgeEffects: soft, child: _rows()),
                ),
              ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(_band(tester, AxisDirection.down), 120);

    for (final (bar, band) in [(54.0, 156.0), (88.0, 182.0)]) {
      await tester.pumpWidget(
        _app(
          GlassPageScaffold(
            navigationBar: _bar(bar),
            child: GlassContentScroll(edgeEffects: soft, child: _rows()),
          ),
        ),
      );
      await tester.pump();
      expect(_band(tester, AxisDirection.up), band);
    }
  });

  testWidgets("while a large title shows, the top band waits for the title "
      "to collapse: today's band, which the status-bar style it wears on "
      'iOS 27 until then would leave at alpha 0 (bars passport, "Scroll '
      'edge pocket, measured layer by layer")', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          navigationBar: const GlassNavigationBar(largeTitle: Text('Inbox')),
          child: GlassContentScroll(child: _rows()),
        ),
      ),
    );
    ValueListenable<double> presence() => tester
        .widgetList<ScrollEdgeBand>(find.byType(ScrollEdgeBand))
        .firstWhere((band) => band.details.edge == AxisDirection.up)
        .details
        .presence;
    final gesture = await _scroll(tester, 30);
    await _wait(tester, 0.3);
    expect(presence().value, 0);
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump(glassPumpStep);
    }
    await _wait(tester, 0.5);
    expect(presence().value, 1);
    await gesture.up();
  });
}
