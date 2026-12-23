import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// A controller follows the newest widget that takes it, a widget lets it go
// only while it holds it, and its listeners move with it.

Future<void> _run(WidgetTester tester, double seconds) async {
  for (var t = 0.0; t < seconds - 1e-9; t += 0.016) {
    await tester.pump(glassPumpStep);
  }
}

Widget _sheetApp(void Function(BuildContext context) onPresent) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => GlassTestScope(child: child!),
  home: Builder(
    builder: (context) => Align(
      alignment: Alignment.topCenter,
      child: GestureDetector(
        onTap: () => onPresent(context),
        child: const Text('present'),
      ),
    ),
  ),
);

Future<void> _show(
  BuildContext context,
  GlassSheetController controller,
  String name, {
  GlassSheetDetent initialDetent = GlassSheetDetent.medium,
  WidgetBuilder? more,
}) => showGlassSheet<void>(
  context: context,
  controller: controller,
  detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
  initialDetent: initialDetent,
  builder: (context) => Column(
    children: [
      Text(name),
      if (more != null) Builder(builder: more),
    ],
  ),
);

Widget _scroll(Widget sliver, {Key? key}) => CustomScrollView(
  key: key,
  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
  slivers: [
    sliver,
    SliverList.builder(
      itemCount: 40,
      itemBuilder: (context, i) => SizedBox(height: 44, child: Text('Row $i')),
    ),
  ],
);

Widget _plain(Widget child) => MediaQuery(
  data: const MediaQueryData(
    size: Size(402, 874),
    padding: EdgeInsets.only(top: 62, bottom: 34),
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(child: child),
  ),
);

Widget _dots(
  GlassPageControlTimer timer,
  List<int> picks, {
  Key? key,
}) => GlassPageControl(
  key: key,
  count: 4,
  page: 0,
  timer: timer,
  onChanged: picks.add,
);

void main() {
  testWidgets("a sheet shown with a closing sheet's controller takes it, and "
      "the closing sheet's dispose leaves it with the new one", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassSheetController();
    addTearDown(controller.dispose);
    var heard = 0;
    controller.addListener(() => heard++);
    var shown = 0;
    await tester.pumpWidget(
      _sheetApp((context) {
        shown++;
        unawaited(
          _show(
            context,
            controller,
            'sheet $shown',
            initialDetent: shown == 1
                ? GlassSheetDetent.medium
                : GlassSheetDetent.large,
          ),
        );
      }),
    );
    await tester.tap(find.text('present'));
    await _run(tester, 1.5);
    expect(controller.detent, GlassSheetDetent.medium);
    final first = tester.element(find.text('sheet 1'));
    Navigator.of(first).pop();
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    expect(find.text('sheet 1'), findsOneWidget);
    _show(
      tester.element(find.text('present')),
      controller,
      'sheet 2',
      initialDetent: GlassSheetDetent.large,
    ).ignore();
    await tester.pump(glassPumpStep);
    expect(tester.takeException(), isNull);
    expect(controller.detent, GlassSheetDetent.large);
    await _run(tester, 1.5);
    expect(find.text('sheet 1'), findsNothing);
    expect(controller.isAttached, isTrue);
    expect(controller.detent, GlassSheetDetent.large);
    heard = 0;
    controller.animateTo(GlassSheetDetent.medium);
    await _run(tester, 1.5);
    expect(heard, 1);
    expect(
      GlassSheet.of(tester.element(find.text('sheet 2'))).detent,
      GlassSheetDetent.medium,
    );
  });

  testWidgets("a sheet stacked with its parent's controller takes the "
      "listeners: the parent's detent no longer tells them", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassSheetController();
    addTearDown(controller.dispose);
    var heard = 0;
    controller.addListener(() => heard++);
    await tester.pumpWidget(
      _sheetApp(
        (context) => unawaited(
          _show(
            context,
            controller,
            'lower',
            more: (context) => GestureDetector(
              onTap: () => unawaited(
                _show(
                  context,
                  controller,
                  'upper',
                  initialDetent: GlassSheetDetent.large,
                ),
              ),
              child: const Text('more'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('present'));
    await _run(tester, 1.5);
    await tester.tap(find.text('more'));
    await _run(tester, 1.5);
    expect(controller.detent, GlassSheetDetent.large);
    final lower = GlassSheet.of(
      tester.element(find.text('lower', skipOffstage: false)),
    );
    lower.animateTo(GlassSheetDetent.large);
    await _run(tester, 1.5);
    expect(lower.detent, GlassSheetDetent.large);
    expect(heard, 0);
    controller.animateTo(GlassSheetDetent.medium);
    await _run(tester, 1.5);
    expect(heard, 1);
    expect(lower.detent, GlassSheetDetent.large);
  });

  testWidgets('a refresh control swapped for another inside one scroll view '
      'hands its controller to the new one', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassRefreshController();
    addTearDown(controller.dispose);
    Widget control(String key) => GlassSliverRefreshControl(
      key: ValueKey(key),
      controller: controller,
    );
    await tester.pumpWidget(_plain(_scroll(control('a'))));
    await tester.pumpWidget(_plain(_scroll(control('b'))));
    expect(tester.takeException(), isNull);
    var heard = 0;
    controller.addListener(() => heard++);
    controller.beginRefreshing();
    await tester.pump();
    expect(controller.isRefreshing, isTrue);
    expect(heard, 1);
    controller.endRefreshing();
    await _run(tester, 1);
    expect(controller.isRefreshing, isFalse);
  });

  testWidgets('a refresh control that lost its controller no longer tells '
      "the controller's listeners", (tester) async {
    final controller = GlassRefreshController();
    addTearDown(controller.dispose);
    var heard = 0;
    controller.addListener(() => heard++);
    GlassTestWindows.iPhone.apply(tester);
    final refreshes = Completer<void>();
    addTearDown(refreshes.complete);
    var refreshed = false;
    await tester.pumpWidget(
      _plain(
        Row(
          children: [
            Expanded(
              child: _scroll(
                GlassSliverRefreshControl(
                  controller: controller,
                  onRefresh: () {
                    refreshed = true;
                    return refreshes.future;
                  },
                ),
              ),
            ),
            Expanded(
              child: _scroll(
                GlassSliverRefreshControl(controller: controller),
              ),
            ),
          ],
        ),
      ),
    );
    final gesture = await tester.startGesture(const Offset(100, 300));
    for (var moved = 0.0; moved < 500; moved += 20) {
      await gesture.moveBy(const Offset(0, 20));
      await tester.pump(glassPumpStep);
    }
    await gesture.up();
    await _run(tester, 1);
    expect(refreshed, isTrue);
    expect(heard, 0);
    expect(controller.isRefreshing, isFalse);
  });

  testWidgets('a page control swapped for another inside one scroll view '
      'hands its timer to the new one', (tester) async {
    final timer = GlassPageControlTimer(
      duration: 1.5,
    );
    addTearDown(timer.dispose);
    final picks = <int>[];
    Widget list(String key) =>
        _plain(ListView(children: [_dots(timer, picks, key: ValueKey(key))]));
    await tester.pumpWidget(list('a'));
    await tester.pumpWidget(list('b'));
    expect(tester.takeException(), isNull);
    timer.resume();
    await _run(tester, 0.75);
    expect(timer.progress, moreOrLessEquals(0.5, epsilon: 0.03));
    await _run(tester, 0.8);
    expect(picks, [1]);
  });

  testWidgets('a page control that lost its timer stops running it', (
    tester,
  ) async {
    final timer = GlassPageControlTimer(
      duration: 1.5,
    );
    addTearDown(timer.dispose);
    final first = <int>[];
    final second = <int>[];
    var both = false;
    late StateSetter show;
    await tester.pumpWidget(
      _plain(
        StatefulBuilder(
          builder: (context, setState) {
            show = setState;
            return Column(
              children: [
                _dots(timer, first),
                if (both) _dots(timer, second),
              ],
            );
          },
        ),
      ),
    );
    timer.resume();
    await _run(tester, 0.5);
    show(() => both = true);
    await _run(tester, 1.2);
    expect(first, isEmpty);
    expect(second, isEmpty);
    await _run(tester, 0.5);
    expect(second, [1]);
    expect(first, isEmpty);
  });
}
