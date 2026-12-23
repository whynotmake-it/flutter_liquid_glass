@Tags(['macos_pixels'])
library;

// What the widgets' heaviest motions cost the UI thread a frame, as counts:
// the worst frame's widgets rebuilt, render objects laid out and painted,
// layers in the tree and menu silhouettes fused on the UI thread, and the
// frames of each phase. test/work.txt holds them; any change, up or down,
// fails until it is written again with UPDATE_COST=1. Counts, not times, so
// they hold on any host, but they count the framework's work too: they run
// with the cost table, on the pinned Flutter only.
import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_fusion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'motion/fixtures/count_table.dart';
import 'motion/fixtures/work_meter.dart';

final _table = CountTable(
  'test/work.txt',
  header: [
    "What the widgets' heaviest motions cost the UI thread, the worst",
    'frame of each phase: builds layouts paints layers fusions frames',
    '(fusions: menu silhouettes fused on the UI thread, no worker).',
  ],
);

WorkMeter _meter() => WorkMeter(counters: [() => MenuFusion.debugFusedHere]);

final _navigator = GlobalKey<NavigatorState>();

Widget _app(Widget home) => WidgetsApp(
  color: const Color(0xFF000000),
  navigatorKey: _navigator,
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, page) => GlassScope(child: page!),
  home: home,
);

void main() {
  setUp(() => MenuFusion.debugPrefetch = false);
  tearDown(() => MenuFusion.debugPrefetch = null);

  testWidgets('a menu of five rows opened from its button, the fusion on '
      'the UI thread', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassMenuController();
    await tester.pumpWidget(
      _app(
        Align(
          alignment: const Alignment(0, -0.6),
          child: GlassMenuAnchor(
            controller: controller,
            menuChildren: [
              for (final title in ['Copy', 'Paste', 'Rename', 'Move', 'Share'])
                GlassMenuItem(title: title, onPressed: () {}),
            ],
            builder: (context, controller, child) => GlassButton(
              onPressed: controller.open,
              child: const Text('More'),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final meter = _meter()..start();
    try {
      await meter.pump(tester);
      _table['GlassMenuAnchor open rest'] = meter.take();
      controller.open();
      await meter.pump(tester);
      _table['GlassMenuAnchor open change'] = meter.take();
      await meter.untilRest(tester);
      _table['GlassMenuAnchor open moving'] = meter.take();
    } finally {
      meter.stop();
    }
  });

  testWidgets('a sheet of thirty rows dragged up from medium and let go', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(const SizedBox.expand()));
    unawaited(
      showGlassSheet<void>(
        context: _navigator.currentContext!,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        builder: (context) => ListView(
          children: [
            for (var i = 0; i < 30; i++)
              SizedBox(height: 44, child: Text('Row $i')),
          ],
        ),
      ),
    );
    await tester.settleMotion();
    final dragHandle = tester.getRect(find.bySemanticsLabel('Sheet grabber'));
    final meter = _meter()..start();
    try {
      await meter.pump(tester);
      _table['showGlassSheet drag rest'] = meter.take();
      var time = Duration.zero;
      final finger = await tester.createGesture();
      await finger.down(dragHandle.center, timeStamp: time);
      for (var i = 0; i < 30; i++) {
        time += WorkMeter.frame;
        await finger.moveBy(const Offset(0, -8), timeStamp: time);
        await meter.pump(tester);
      }
      _table['showGlassSheet drag dragging'] = meter.take();
      await finger.up(timeStamp: time);
      await meter.untilRest(tester);
      _table['showGlassSheet drag settle'] = meter.take();
    } finally {
      meter.stop();
    }
  });

  testWidgets('a sheet of thirty rows zoomed out of a card and back', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassZoomSource(
            source: link,
            borderRadius: BorderRadius.circular(16),
            child: const SizedBox(
              width: 160,
              height: 100,
              child: ColoredBox(color: Color(0xFF3478F6)),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final meter = _meter()..start();
    try {
      unawaited(
        showGlassSheet<void>(
          context: _navigator.currentContext!,
          source: link,
          detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
          builder: (context) => ListView(
            children: [
              for (var i = 0; i < 30; i++)
                SizedBox(height: 44, child: Text('Row $i')),
            ],
          ),
        ),
      );
      await meter.untilRest(tester);
      _table['showGlassSheet zoom open'] = meter.take();
      final dragHandle = tester.getRect(find.bySemanticsLabel('Sheet grabber'));
      var time = Duration.zero;
      final finger = await tester.createGesture();
      await finger.down(dragHandle.center, timeStamp: time);
      for (var i = 0; i < 12; i++) {
        time += WorkMeter.frame;
        await finger.moveBy(const Offset(0, 8), timeStamp: time);
        await meter.pump(tester);
      }
      _table['showGlassSheet zoom scrub'] = meter.take();
      for (var i = 0; i < 8; i++) {
        time += WorkMeter.frame;
        await finger.moveBy(Offset.zero, timeStamp: time);
        await meter.pump(tester);
      }
      await finger.up(timeStamp: time);
      await meter.untilRest(tester);
      _table['showGlassSheet zoom scrub return'] = meter.take();
      expect(find.text('Row 0'), findsOneWidget);
      _navigator.currentState!.pop();
      await meter.untilRest(tester);
      _table['showGlassSheet zoom close'] = meter.take();
    } finally {
      meter.stop();
    }
  });

  testWidgets("a sheet of thirty rows grown out of a glass button's glass "
      'and back into it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        Align(
          alignment: const Alignment(0.8, 0.9),
          child: SizedBox.square(
            dimension: 44,
            child: GlassZoomSource(
              source: link,
              child: GlassButton(
                onPressed: () {},
                child: const SizedBox.square(dimension: 20),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final meter = _meter()..start();
    try {
      Future<void> show([GlassSheetDetent? initialDetent]) =>
          showGlassSheet<void>(
            context: _navigator.currentContext!,
            source: link,
            initialDetent: initialDetent,
            detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
            builder: (context) => ListView(
              children: [
                for (var i = 0; i < 30; i++)
                  SizedBox(height: 44, child: Text('Row $i')),
              ],
            ),
          );

      unawaited(show());
      await meter.untilRest(tester);
      _table['showGlassSheet liquid open'] = meter.take();
      expect(find.text('Row 0'), findsOneWidget);
      _navigator.currentState!.pop();
      await meter.untilRest(tester);
      _table['showGlassSheet liquid close'] = meter.take();
      unawaited(show(GlassSheetDetent.large));
      await meter.untilRest(tester);
      meter.take();
      _navigator.currentState!.pop();
      await meter.untilRest(tester);
      _table['showGlassSheet liquid close docked'] = meter.take();
    } finally {
      meter.stop();
    }
  });

  testWidgets('a full-screen list of thirty rows zoomed out of a card, '
      'shrunk under a finger and back', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        Center(
          child: GlassZoomSource(
            source: link,
            borderRadius: BorderRadius.circular(16),
            child: const SizedBox(
              width: 160,
              height: 100,
              child: ColoredBox(color: Color(0xFF3478F6)),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final meter = _meter()..start();
    try {
      unawaited(
        showGlassFullScreen<void>(
          context: _navigator.currentContext!,
          source: link,
          builder: (context) => ListView(
            children: [
              for (var i = 0; i < 30; i++)
                SizedBox(height: 44, child: Text('Row $i')),
            ],
          ),
        ),
      );
      await meter.untilRest(tester);
      _table['showGlassFullScreen zoom open'] = meter.take();
      var time = Duration.zero;
      final finger = await tester.createGesture();
      await finger.down(const Offset(201, 437), timeStamp: time);
      for (var i = 0; i < 12; i++) {
        time += WorkMeter.frame;
        await finger.moveBy(const Offset(0, 8), timeStamp: time);
        await meter.pump(tester);
      }
      _table['showGlassFullScreen zoom drag'] = meter.take();
      for (var i = 0; i < 8; i++) {
        time += WorkMeter.frame;
        await finger.moveBy(Offset.zero, timeStamp: time);
        await meter.pump(tester);
      }
      await finger.up(timeStamp: time);
      await meter.untilRest(tester);
      _table['showGlassFullScreen zoom drag return'] = meter.take();
      expect(find.text('Row 0'), findsOneWidget);
      _navigator.currentState!.pop();
      await meter.untilRest(tester);
      _table['showGlassFullScreen zoom close'] = meter.take();
    } finally {
      meter.stop();
    }
  });

  testWidgets("a scope's accent and label color changed under a button, a "
      'switch and a label, and sprung to the new ones', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final theme = ValueNotifier(
      const GlassThemeData(
        primaryColor: Color(0xFFFF2D55),
        colorScheme: GlassColorScheme(label: Color(0xFF000000)),
      ),
    );
    addTearDown(theme.dispose);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => ValueListenableBuilder(
          valueListenable: theme,
          builder: (context, data, child) =>
              GlassScope(theme: data, child: child!),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassButton(onPressed: () {}, child: const Text('Button')),
                GlassSwitch(value: true, onChanged: (_) {}),
                const Text('Label'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final meter = _meter()..start();
    try {
      await meter.pump(tester);
      _table['GlassScope theme rest'] = meter.take();
      theme.value = const GlassThemeData(
        primaryColor: Color(0xFF34C759),
        colorScheme: GlassColorScheme(label: Color(0xFF3478F6)),
      );
      await meter.pump(tester);
      _table['GlassScope theme change'] = meter.take();
      await meter.untilRest(tester);
      _table['GlassScope theme moving'] = meter.take();
    } finally {
      meter.stop();
    }
  });

  testWidgets('a picker wheel flung up and let go', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var value = 4;
    await tester.pumpWidget(
      _app(
        Center(
          child: SizedBox(
            width: 320,
            child: StatefulBuilder(
              builder: (context, setState) => GlassPicker(
                columns: [
                  GlassPickerColumn(
                    titles: [for (var i = 0; i < 30; i++) 'Row $i'],
                    value: value,
                    semanticLabel: 'Size',
                    onChanged: (next) => setState(() => value = next),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final meter = _meter()..start();
    try {
      var time = Duration.zero;
      final finger = await tester.createGesture();
      await finger.down(
        tester.getCenter(find.byType(GlassPicker)),
        timeStamp: time,
      );
      for (var i = 0; i < 6; i++) {
        time += WorkMeter.frame;
        await finger.moveBy(const Offset(0, -24), timeStamp: time);
        await meter.pump(tester);
      }
      _table['GlassPicker fling drag'] = meter.take();
      await finger.up(timeStamp: time);
      await meter.untilRest(tester);
      _table['GlassPicker fling settle'] = meter.take();
      expect(value, greaterThan(4));
    } finally {
      meter.stop();
    }
  });

  testWidgets('a page view of three pages turned by a drag', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassPageView(
          children: [
            for (final color in const [
              Color(0xFF3478F6),
              Color(0xFF34C759),
              Color(0xFFFF9500),
            ])
              ColoredBox(color: color),
          ],
        ),
      ),
    );
    await tester.settleMotion();
    final meter = _meter()..start();
    try {
      var time = Duration.zero;
      final finger = await tester.createGesture();
      await finger.down(const Offset(300, 437), timeStamp: time);
      for (var i = 0; i < 8; i++) {
        time += WorkMeter.frame;
        await finger.moveBy(const Offset(-24, 0), timeStamp: time);
        await meter.pump(tester);
      }
      _table['GlassPageView page turn drag'] = meter.take();
      await finger.up(timeStamp: time);
      await meter.untilRest(tester);
      _table['GlassPageView page turn settle'] = meter.take();
    } finally {
      meter.stop();
    }
  });

  testWidgets('an activity indicator spinning for a second, counted in the '
      'frames it asks for', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(const Center(child: GlassActivityIndicator())),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(WorkMeter.frame);
    }
    final meter = _meter()..start();
    try {
      for (var i = 0; i < 60; i++) {
        await meter.pumpIfAsked(tester);
      }
      _table['GlassActivityIndicator spinning'] = meter.take();
    } finally {
      meter.stop();
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets("a list row's trailing actions swiped open", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 402,
            child: GlassSwipeActions(
              trailing: [
                GlassSwipeAction(title: 'Flag', onPressed: () {}),
                GlassSwipeAction(
                  title: 'Delete',
                  destructive: true,
                  onPressed: () {},
                ),
              ],
              child: GlassListRow(
                title: const Text('Message'),
                onPressed: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final meter = _meter()..start();
    try {
      var time = Duration.zero;
      final finger = await tester.createGesture();
      await finger.down(
        tester.getCenter(find.byType(GlassListRow)),
        timeStamp: time,
      );
      for (var i = 0; i < 12; i++) {
        time += WorkMeter.frame;
        await finger.moveBy(const Offset(-12, 0), timeStamp: time);
        await meter.pump(tester);
      }
      _table['GlassSwipeActions swipe drag'] = meter.take();
      await finger.up(timeStamp: time);
      await meter.untilRest(tester);
      _table['GlassSwipeActions swipe settle'] = meter.take();
      expect(find.text('Delete'), findsOneWidget);
    } finally {
      meter.stop();
    }
  });

  testWidgets('a row of a list of twelve dragged down by its grip and '
      'dropped', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final ids = [for (var i = 0; i < 12; i++) 'Row $i'];
    await tester.pumpWidget(
      _app(
        GlassListEditing(
          editing: true,
          child: StatefulBuilder(
            builder: (context, setState) => CustomScrollView(
              slivers: [
                GlassSliverListSection(
                  ids: ids,
                  itemCount: ids.length,
                  onReorderItem: (from, to) =>
                      setState(() => ids.insert(to, ids.removeAt(from))),
                  itemBuilder: (context, i) => GlassListRow(
                    key: ValueKey(ids[i]),
                    id: ids[i],
                    title: Text(ids[i]),
                    accessories: const [GlassListAccessory.reorder()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final grip = find.descendant(
      of: find.byKey(const ValueKey('Row 1')),
      matching: find.byType(RawGlassReorderHandle),
    );
    final meter = _meter()..start();
    try {
      var time = Duration.zero;
      final finger = await tester.createGesture();
      await finger.down(tester.getCenter(grip), timeStamp: time);
      for (var i = 0; i < 15; i++) {
        time += WorkMeter.frame;
        await finger.moveBy(const Offset(0, 8), timeStamp: time);
        await meter.pump(tester);
      }
      _table['GlassSliverListSection reorder drag'] = meter.take();
      await finger.up(timeStamp: time);
      await meter.untilRest(tester);
      _table['GlassSliverListSection reorder drop'] = meter.take();
      expect(ids.indexOf('Row 1'), greaterThan(1));
    } finally {
      meter.stop();
    }
  });

  testWidgets('a list of twelve rows put into editing', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final editing = ValueNotifier(false);
    addTearDown(editing.dispose);
    final ids = [for (var i = 0; i < 12; i++) 'Row $i'];
    await tester.pumpWidget(
      _app(
        ValueListenableBuilder(
          valueListenable: editing,
          builder: (context, on, child) =>
              GlassListEditing(editing: on, child: child!),
          child: CustomScrollView(
            slivers: [
              GlassSliverListSection(
                ids: ids,
                itemCount: ids.length,
                onReorderItem: (from, to) {},
                itemBuilder: (context, i) => GlassListRow(
                  key: ValueKey(ids[i]),
                  id: ids[i],
                  title: Text(ids[i]),
                  accessories: [
                    GlassListAccessory.delete(onPressed: () {}),
                    const GlassListAccessory.reorder(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final meter = _meter()..start();
    try {
      editing.value = true;
      await meter.pump(tester);
      _table['GlassListEditing editing on change'] = meter.take();
      await meter.untilRest(tester);
      _table['GlassListEditing editing on moving'] = meter.take();
    } finally {
      meter.stop();
    }
  });

  tearDownAll(_table.check);
}
