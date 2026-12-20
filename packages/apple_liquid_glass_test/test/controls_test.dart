import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    GlassTestApp(
      textDirection: direction,
      home: Center(child: SizedBox(width: 360, child: child)),
    );

// One instance for every segment: debug builds give each const widget
// expression its own instance, as they track where widgets are made.
const _glyph = Icon(IconData(0xe000));

void main() {
  testWidgets('selectGlassSegment taps a segment by its value, an icon '
      'segment too', (tester) async {
    var unit = 'km';
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, set) => GlassSegmentedControl<String>(
            groupValue: unit,
            segments: const [
              GlassSegment(value: 'km', label: Text('km')),
              GlassSegment(value: 'mi', label: Text('mi')),
              GlassSegment(
                value: 'steps',
                label: SizedBox.square(dimension: 16),
                semanticLabel: 'Steps',
              ),
            ],
            onChanged: (value) => set(() => unit = value),
          ),
        ),
      ),
    );
    await tester.selectGlassSegment(
      find.byType(GlassSegmentedControl<String>),
      'mi',
    );
    expect(unit, 'mi');
    await tester.selectGlassSegment(
      find.byType(GlassSegmentedControl<String>),
      'steps',
    );
    expect(unit, 'steps');
  });

  for (final direction in TextDirection.values) {
    testWidgets('selectGlassSegment tells apart two segments of one icon by '
        'value, beside a disabled one and another control, '
        '${direction.name}', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      var view = 'list';
      await tester.pumpWidget(
        _app(
          direction: direction,
          StatefulBuilder(
            builder: (context, set) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassSegmentedControl<String>(
                  groupValue: 'day',
                  segments: const [
                    GlassSegment(value: 'day', label: Text('Day')),
                    GlassSegment(value: 'week', label: Text('Week')),
                  ],
                  onChanged: (value) {},
                ),
                const SizedBox(height: 16),
                GlassSegmentedControl<String>(
                  key: const Key('view'),
                  groupValue: view,
                  segments: const [
                    GlassSegment(value: 'list', label: _glyph),
                    GlassSegment(value: 'grid', label: _glyph),
                    GlassSegment(
                      value: 'map',
                      label: Text('Map'),
                      enabled: false,
                    ),
                  ],
                  onChanged: (value) => set(() => view = value),
                ),
              ],
            ),
          ),
        ),
      );
      final control = find.byKey(const Key('view'));
      await tester.selectGlassSegment(control, 'grid');
      expect(view, 'grid');
      await tester.selectGlassSegment(control, 'list');
      expect(view, 'list');
    });
  }

  testWidgets('selectGlassSegment calls a momentary segment by its value', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final calls = <String>[];
    await tester.pumpWidget(
      _app(
        GlassSegmentedControl<String>.momentary(
          segments: const [
            GlassSegment(value: 'undo', label: Text('Undo')),
            GlassSegment(value: 'redo', label: Text('Redo')),
          ],
          onChanged: calls.add,
        ),
      ),
    );
    await tester.selectGlassSegment(
      find.byType(GlassSegmentedControl<String>),
      'redo',
    );
    expect(calls, ['redo']);
  });

  for (final (name, layout) in [
    ('segmented', const SegmentedSelectorLayout()),
    ('tab bar', const TabBarSelectorLayout()),
  ]) {
    testWidgets('selectGlassSelectorItem taps a raw selector item by index, '
        '$name', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      var selected = 0;
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, set) => RawGlassSelector(
              itemCount: 3,
              selectedIndex: selected,
              layout: layout,
              onChanged: (index) => set(() => selected = index),
              itemBuilder: (context, item) => _glyph,
              builder: (context, details) => Stack(
                children: [
                  Positioned.fill(child: GlassSelectorBody(details: details)),
                  details.items(lens: GlassSelectorLens(details: details)),
                ],
              ),
            ),
          ),
        ),
      );
      final selector = find.byType(RawGlassSelector);
      await tester.selectGlassSelectorItem(selector, 2);
      expect(selected, 2);
      await tester.selectGlassSelectorItem(selector, 1);
      expect(selected, 1);
      await expectLater(
        tester.selectGlassSelectorItem(selector, 3),
        throwsA(
          isA<FlutterError>().having(
            (error) => error.message,
            'message',
            'The selector has no item 3 of 3.',
          ),
        ),
      );
    });
  }

  for (final (name, direction, axis) in [
    ('left to right', TextDirection.ltr, null),
    ('right to left', TextDirection.rtl, null),
    ('on end', TextDirection.ltr, AxisDirection.down),
  ]) {
    testWidgets('selectGlassPage steps a page control there and back, $name', (
      tester,
    ) async {
      var page = 0;
      await tester.pumpWidget(
        _app(
          direction: direction,
          StatefulBuilder(
            builder: (context, set) => Center(
              child: GlassPageControl(
                count: 6,
                page: page,
                direction: axis,
                onChanged: (value) => set(() => page = value),
              ),
            ),
          ),
        ),
      );
      await tester.selectGlassPage(find.byType(GlassPageControl), 4);
      expect(page, 4);
      await tester.selectGlassPage(find.byType(GlassPageControl), 1);
      expect(page, 1);
    });
  }

  Widget refreshing(GlassRefreshCallback onRefresh) => _app(
    SizedBox.expand(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          GlassSliverRefreshControl(onRefresh: onRefresh),
          SliverList.builder(
            itemCount: 30,
            itemBuilder: (context, i) =>
                SizedBox(height: 44, child: Text('Row $i')),
          ),
        ],
      ),
    ),
  );

  testWidgets('pullGlassRefresh pulls the content until it refreshes and '
      'waits for the content to go back', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var refreshes = 0;
    await tester.pumpWidget(refreshing(() async => refreshes++));
    final top = tester.getTopLeft(find.text('Row 0')).dy;
    await tester.pullGlassRefresh(find.byType(CustomScrollView));
    expect(refreshes, 1);
    expect(tester.getTopLeft(find.text('Row 0')).dy, top);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('pullGlassRefresh waits while the refresh runs on the fake '
      'clock', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final done = Completer<void>();
    var finished = false;
    await tester.pumpWidget(
      refreshing(() {
        Timer(const Duration(seconds: 2), done.complete);
        return done.future.then((_) => finished = true);
      }),
    );
    final top = tester.getTopLeft(find.text('Row 0')).dy;
    await tester.pullGlassRefresh(find.byType(CustomScrollView));
    expect(finished, isTrue);
    expect(tester.getTopLeft(find.text('Row 0')).dy, top);
  });

  testWidgets('clearGlassField clears a search field and a text field', (
    tester,
  ) async {
    final search = TextEditingController();
    final name = TextEditingController();
    addTearDown(search.dispose);
    addTearDown(name.dispose);
    await tester.pumpWidget(
      _app(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassSearchField(controller: search),
            GlassTextField(
              controller: name,
              placeholder: 'Name',
              clearButtonMode: GlassClearButtonMode.always,
            ),
          ],
        ),
      ),
    );
    await tester.enterGlassText(find.byType(GlassSearchField), 'fern');
    expect(search.text, 'fern');
    await tester.clearGlassField(find.byType(GlassSearchField));
    expect(search.text, isEmpty);
    await tester.enterGlassText(find.byType(GlassTextField), 'Moss');
    await tester.clearGlassField(find.byType(GlassTextField));
    expect(name.text, isEmpty);
  });

  testWidgets('find.glassListRow finds a row by its value or its title', (
    tester,
  ) async {
    final opened = <String>[];
    await tester.pumpWidget(
      _app(
        GlassListSection(
          children: [
            GlassListRow(
              title: const Text('Wi-Fi'),
              onPressed: () => opened.add('wifi'),
            ),
            GlassListRow(
              id: 'bt',
              title: const Text('Bluetooth'),
              onPressed: () => opened.add('bt'),
            ),
          ],
        ),
      ),
    );
    expect(find.glassListRow('Wi-Fi'), findsOneWidget);
    expect(find.glassListRow('bt'), findsOneWidget);
    expect(find.glassListRow('Bluetooth'), findsOneWidget);
    expect(find.glassListRow('Cellular'), findsNothing);
    await tester.tap(find.glassListRow('bt'));
    await tester.settleMotion();
    expect(opened, ['bt']);
  });

  testWidgets('toggleGlassSwitch and stepGlassStepper act as a finger does', (
    tester,
  ) async {
    var on = false;
    var count = 1.0;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, set) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassSwitch(
                value: on,
                onChanged: (value) => set(() => on = value),
              ),
              GlassStepper(
                value: count,
                onChanged: (value) => set(() => count = value),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.toggleGlassSwitch(find.byType(GlassSwitch));
    expect(on, isTrue);
    await tester.stepGlassStepper(find.byType(GlassStepper));
    expect(count, 2);
    await tester.stepGlassStepper(
      find.byType(GlassStepper),
      half: GlassStepperHalf.decrement,
    );
    expect(count, 1);
  });

  testWidgets("a haptic recorder above the test scope hears a switch's "
      'toggle, over the platform player the scope gives', (tester) async {
    final haptics = MotionHapticRecorder();
    await tester.pumpWidget(
      MotionHapticScope(
        player: haptics,
        child: _app(GlassSwitch(value: false, onChanged: (_) {})),
      ),
    );
    await tester.toggleGlassSwitch(find.byType(GlassSwitch));
    expect(haptics.played, [MotionHaptic.lightImpact]);
  });

  testWidgets('setGlassSlider drags the thumb to a value', (tester) async {
    var volume = 0.2;
    var stops = 0.0;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, set) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassSlider(
                key: const Key('volume'),
                value: volume,
                onChanged: (value) => set(() => volume = value),
              ),
              GlassSlider(
                key: const Key('stops'),
                value: stops,
                ticks: 5,
                onChanged: (value) => set(() => stops = value),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.setGlassSlider(find.byKey(const Key('volume')), 0.7);
    expect(volume, moreOrLessEquals(0.7, epsilon: 0.02));
    await tester.setGlassSlider(find.byKey(const Key('volume')), 0.1);
    expect(volume, moreOrLessEquals(0.1, epsilon: 0.02));
    await tester.setGlassSlider(find.byKey(const Key('stops')), 0.75);
    expect(stops, 0.75);
  });

  testWidgets('selectGlassWheelRow turns a wheel to a row', (tester) async {
    var row = 3;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, set) => SizedBox(
            height: 216,
            child: RawGlassWheel(
              count: 30,
              value: row,
              onChanged: (value) => set(() => row = value),
              cylinder: const GlassPickerCylinder(height: 216, row: 34),
              rowBuilder: (context, row) => Center(child: Text('$row')),
            ),
          ),
        ),
      ),
    );
    await tester.selectGlassWheelRow(find.byType(RawGlassWheel), 9);
    expect(row, 9);
    await tester.selectGlassWheelRow(find.byType(RawGlassWheel), 1);
    expect(row, 1);
  });
}
