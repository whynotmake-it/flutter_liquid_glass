@Tags(['composer'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../shared.dart';

Widget _page({required bool empties}) => Directionality(
  textDirection: TextDirection.ltr,
  child: ColoredBox(
    color: const Color(0xFF204060),
    child: Stack(
      children: [
        for (var i = 0; i < 8; i++)
          Positioned(
            left: 20,
            top: 20.0 + i * 80,
            width: 300,
            height: 30,
            child: ColoredBox(color: Color(0xFF000000 | (i * 0x151515))),
          ),
        const Positioned(
          left: 20,
          top: 600,
          child: LiquidGlassLayer(
            child: LiquidGlass(
              shape: LiquidRoundedSuperellipse(radius: 22),
              child: SizedBox(width: 120, height: 44),
            ),
          ),
        ),
        if (empties) ...[
          const Positioned(
            left: 20,
            top: 100,
            child: LiquidGlassLayer(child: SizedBox(width: 200, height: 60)),
          ),
          const Positioned(
            left: 20,
            top: 300,
            child: LiquidGlassLayer(
              child: LiquidGlassBlendGroup(
                child: SizedBox(width: 200, height: 60),
              ),
            ),
          ),
        ],
      ],
    ),
  ),
);

Future<LiquidGlassFrameReport> _report(WidgetTester tester, Widget page) async {
  LiquidGlassFrameReport? seen;
  void note(LiquidGlassFrameReport report) => seen = report;
  LiquidGlassFrameReports.addListener(note);
  addTearDown(() => LiquidGlassFrameReports.removeListener(note));
  await tester.pumpWidget(page);
  tester.binding.scheduleFrame();
  await tester.pump();
  return seen!;
}

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);

  testWidgets('a layer or group with no glass in it plans no read', (
    tester,
  ) async {
    useView(tester, const Size(400, 800));
    final alone = await _report(tester, _page(empties: false));
    expect(alone.reads, isNotEmpty);
    await tester.pumpWidget(const SizedBox());
    final beside = await _report(tester, _page(empties: true));
    expect(beside.reads.length, alone.reads.length, reason: '$beside');
    expect(beside.passes, alone.passes, reason: '$beside');
  }, skip: skipProperGlassTests);
}
