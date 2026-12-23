// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass is
// drawn as on a device, and fake glass otherwise.
@Tags(['composer'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'shared.dart';

const _centers = [Offset(120, 180), Offset(230, 190), Offset(170, 300)];

Widget _page(double moved, {required double radius}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    fit: StackFit.expand,
    children: [
      Transform.translate(
        offset: Offset(moved / 3, 0),
        child: const ColoredBox(color: Color(0xFF1E88E5)),
      ),
      for (final center in _centers)
        Positioned.fromRect(
          rect: Rect.fromCircle(
            center: center + Offset(moved, moved / 7),
            radius: radius,
          ),
          child: const LiquidGlassLayer(
            child: LiquidGlass(shape: LiquidOval(), child: SizedBox.expand()),
          ),
        ),
    ],
  ),
);

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);

  for (final radius in [30.0, 44.0]) {
    testWidgets('glass of one size shares a read wherever it moves, '
        'radius $radius', (tester) async {
      useView(tester, const Size(400, 500));
      final reports = <LiquidGlassFrameReport>[];
      LiquidGlassFrameReports.addListener(reports.add);
      addTearDown(() => LiquidGlassFrameReports.removeListener(reports.add));

      await tester.pumpWidget(_page(0, radius: radius));
      await tester.pump();
      for (var i = 1; i <= 24; i++) {
        await tester.pumpWidget(_page(i * 0.37, radius: radius));
        expect(
          [for (final read in reports.last.reads) read.glassCount],
          [3],
          reason: 'moved by ${i * 0.37}: ${reports.last.notes}',
        );
      }
    }, skip: skipProperGlassTests);
  }
}
