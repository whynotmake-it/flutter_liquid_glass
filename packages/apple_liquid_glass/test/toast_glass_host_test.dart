// Glass beside a toast keeps reading a copy of what lies under it, with no
// toast and with one shown. Run with `flutter test --enable-impeller
// --enable-flutter-gpu`: without Impeller there is no glass to read.
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';

import 'support/glass_reads.dart';

const _page = Key('page');

Widget _app() => WidgetsApp(
  color: const Color(0xFF000000),
  builder: (context, _) => GlassScope(
    renderer: const LiquidGlassRenderer(),
    child: GlassToaster(
      child: Overlay(
        initialEntries: [
          OverlayEntry(
            builder: (context) => ColoredBox(
              key: _page,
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
  ),
);

void main() {
  setUp(() {
    debugLiquidGlassReadsCopies = true;
  });
  testWidgets('glass beside no toast and beside a shown one reads a copy', (
    tester,
  ) async {
    await tester.runAsync(precacheGlass);
    glassHostWindow.apply(tester);
    final reads = GlassReadsProbe();

    await tester.pumpWidget(_app());
    await reads.pumpFrames(tester, 3);
    reads.expectReadsCopies();

    showGlassToast(
      context: tester.element(find.byKey(_page)),
      duration: null,
      builder: (context, toast) => const GlassToast(title: Text('Copied')),
    );
    await reads.pumpFrames(tester, 40);
    expect(find.text('Copied'), findsOneWidget);
    reads.expectReadsCopies();
  }, skip: skipWithoutCopies);
}
