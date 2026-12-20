@Tags(['macos_pixels'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/capturing_view.dart';

const _boundary = ValueKey('screen');
const _card = Key('card');
const _page = Key('page');

Widget _app(GlobalKey<NavigatorState> navigator, Widget home) => WidgetsApp(
  navigatorKey: navigator,
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => GlassScope(
    renderer: const LiquidGlassRenderer(),
    traits: const GlassTraitsOverrideData(brightness: Brightness.light),
    child: RepaintBoundary(key: _boundary, child: child),
  ),
  home: home,
);

void main() {
  // Navigation passport, "Spec - push zoom" (device film 2026-10-03): the
  // dimming is black at 0.15, a 50 percent grey page below reads 128 -> 109,
  // unchanged while the page is dragged.
  testWidgets('a zoomed page held by a finger dims the grey page below from '
      '128 to 109', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        navigator,
        ColoredBox(
          color: const Color(0xFF808080),
          child: Align(
            alignment: const Alignment(0, -0.3),
            child: GlassZoomSource(
              source: link,
              borderRadius: BorderRadius.circular(16),
              child: const SizedBox(
                key: _card,
                width: 160,
                height: 100,
                child: ColoredBox(color: Color(0xFF3478F6)),
              ),
            ),
          ),
        ),
      ),
    );
    navigator.currentState!.push(
      GlassPageRoute<void>(
        source: link,
        builder: (context) => const ColoredBox(
          key: _page,
          color: Color(0xFFFFFFFF),
          child: Center(child: Text('Detail')),
        ),
      ),
    );
    await tester.settleMotion();
    final gesture = await tester.startGesture(const Offset(200, 400));
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(0, 12));
      await tester.pump(glassPumpStep);
    }
    await tester.pumpMotionFrames(30);
    final page = tester.getRect(find.byKey(_page));
    expect(page.top, greaterThan(150), reason: 'the drag shrinks the page');
    final below = await boundaryPixels(
      tester,
      find.byKey(_boundary),
      pixelRatio: 3,
    );
    final away = Offset(page.center.dx, (40 + page.top - 70) / 2);
    expect(away.dy, greaterThan(40));
    final (:r, :g, :b, a: _) = below.at(away);
    expect([r, g, b], everyElement(inInclusiveRange(107, 111)));
    await gesture.up();
    await tester.settleMotion();
  });
}
