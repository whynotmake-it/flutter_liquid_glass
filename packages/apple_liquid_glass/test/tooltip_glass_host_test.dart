// Glass beside a tooltip keeps reading a copy of what lies under it, with
// the tooltip closed and open. Run with `flutter test --enable-impeller
// --enable-flutter-gpu`: without Impeller there is no glass to read.
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';

import 'support/glass_reads.dart';

Widget _page() => WidgetsApp(
  color: const Color(0xFF000000),
  builder: (context, _) => GlassScope(
    renderer: const LiquidGlassRenderer(),
    child: Overlay(
      initialEntries: [
        OverlayEntry(
          builder: (context) => ColoredBox(
            color: const Color(0xFF204060),
            child: Stack(
              children: [
                for (var i = 0; i < 8; i++)
                  Positioned(
                    left: 20,
                    top: 40.0 + i * 60,
                    child: const Text('Under the bar'),
                  ),
                const Positioned(
                  left: 40,
                  top: 40,
                  child: GlassTooltip(
                    message: 'New letter',
                    child: SizedBox(
                      key: Key('button'),
                      width: 44,
                      height: 44,
                      child: ColoredBox(color: Color(0xFFF0A030)),
                    ),
                  ),
                ),
                const Positioned(
                  left: 21,
                  right: 21,
                  bottom: 21,
                  height: 62,
                  child: GlassSurface(
                    role: GlassRole.bar,
                    child: SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  ),
);

void main() {
  setUp(() {
    debugLiquidGlassReadsCopies = true;
  });
  testWidgets('glass beside a closed and an open tooltip reads a copy', (
    tester,
  ) async {
    await tester.runAsync(precacheGlass);
    glassHostWindow.apply(tester);
    final reads = GlassReadsProbe();

    await tester.pumpWidget(_page());
    await reads.pumpFrames(tester, 3);
    reads.expectReadsCopies();

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byKey(const Key('button'))));
    await reads.pumpFrames(tester, 40);
    expect(find.text('New letter'), findsOneWidget);
    reads.expectReadsCopies();
  }, skip: skipWithoutCopies);
}
