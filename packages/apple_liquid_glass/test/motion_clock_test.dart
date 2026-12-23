import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// The conformance check `motion-clock` drives every public widget at phone
// size; these are the motions it does not reach there.

void _screen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
  addTearDown(tester.view.reset);
}

Widget _app(
  ManualMotionClock clock,
  Widget home, {
  GlassThemeData data = const GlassThemeData(),
}) => MotionClockScope(
  clock: clock,
  child: WidgetsApp(
    color: const Color(0xFF000000),
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassTestScope(
      theme: data,
      child: child!,
    ),
    home: home,
  ),
);

Future<void> _tap(
  WidgetTester tester,
  ManualMotionClock clock,
  Offset at,
) async {
  final gesture = await tester.startGesture(at);
  await tester.runMotionClock(clock, const Duration(milliseconds: 200));
  await gesture.up();
  await tester.runMotionClock(clock, const Duration(seconds: 1));
}

void main() {
  testWidgets("a popover on a wide screen fades its glass on its place's "
      'clock', (tester) async {
    _screen(tester, const Size(1024, 1366));
    final clock = ManualMotionClock();
    await tester.pumpWidget(
      _app(
        clock,
        Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 120),
            child: Builder(
              builder: (context) => GlassButton(
                onPressed: () => unawaited(
                  showGlassPopover<void>(
                    context: context,
                    anchor: GlassAnchor.context(context),
                    builder: (context) =>
                        const SizedBox(width: 300, height: 200),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runMotionClock(clock, const Duration(milliseconds: 500));
    await _tap(tester, clock, tester.getCenter(find.text('Open')));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is GlassSurface &&
            widget.role == GlassRole.panel &&
            widget.frame != null,
      ),
      findsOneWidget,
    );
    await tester.expectOnMotionClock(clock, 'presenting');
  });

  testWidgets("a tab bar's accessory travels on its place's clock as the "
      'bar minimizes', (tester) async {
    _screen(tester, const Size(402, 874));
    final clock = ManualMotionClock();
    await tester.pumpWidget(
      _app(
        clock,
        GlassTabScaffold(
          minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown,
          bottomAccessory: const SizedBox.expand(key: Key('accessory')),
          tabs: [
            for (final name in ['One', 'Two'])
              GlassTab(
                id: name,
                icon: const SizedBox.square(dimension: 24),
                label: Text(name),
                builder: (context) => GlassPageScaffold(
                  child: GlassContentScroll(
                    child: ListView(
                      children: [
                        for (var r = 0; r < 60; r++) const SizedBox(height: 50),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    await tester.runMotionClock(clock, const Duration(milliseconds: 500));
    final expanded = tester.getRect(find.byKey(const Key('accessory')));
    final gesture = await tester.startGesture(const Offset(201, 400));
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.runMotionClock(clock, const Duration(milliseconds: 16));
    }
    await tester.expectOnMotionClock(clock, 'minimizing');
    await tester.runMotionClock(clock, const Duration(milliseconds: 200));
    await gesture.up();
    await tester.runMotionClock(clock, const Duration(seconds: 1));
    expect(
      tester.getRect(find.byKey(const Key('accessory'))),
      isNot(expanded),
    );
    await tester.expectOnMotionClock(clock, 'minimized');
  });

  testWidgets("a navigation bar's search field scales its text with its "
      "glass on its place's clock", (tester) async {
    _screen(tester, const Size(402, 874));
    final clock = ManualMotionClock();
    final search = TextEditingController();
    addTearDown(search.dispose);
    await tester.pumpWidget(
      _app(
        clock,
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            largeTitle: const Text('Notes'),
            searchField: GlassSearchField(
              key: const Key('field'),
              controller: search,
            ),
          ),
          child: GlassContentScroll(
            child: ListView(
              children: [
                for (var i = 0; i < 40; i++) const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.runMotionClock(clock, const Duration(milliseconds: 500));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('field'))),
    );
    await tester.runMotionClock(clock, const Duration(milliseconds: 300));
    await tester.expectOnMotionClock(clock, 'under a finger');
    await gesture.up();
    await tester.runMotionClock(clock, const Duration(seconds: 1));
    await tester.expectOnMotionClock(clock, 'searching');
  });

  testWidgets("a theme change fades on its place's clock", (tester) async {
    _screen(tester, const Size(402, 874));
    final clock = ManualMotionClock();
    final seen = <Color?>[];
    final home = Builder(
      builder: (context) {
        seen.add(GlassTheme.of(context).primaryColor);
        return const SizedBox.expand();
      },
    );
    await tester.pumpWidget(_app(clock, home));
    await tester.runMotionClock(clock, const Duration(milliseconds: 500));
    await tester.pumpWidget(
      _app(
        clock,
        home,
        data: const GlassThemeData(primaryColor: Color(0xFF123456)),
      ),
    );
    await tester.runMotionClock(clock, const Duration(seconds: 2));
    await tester.expectOnMotionClock(clock, 'after the change');
    expect(seen.last, const Color(0xFF123456));
  });
}
