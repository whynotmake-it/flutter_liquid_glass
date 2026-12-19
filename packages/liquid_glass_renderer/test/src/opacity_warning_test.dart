import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

void main() {
  testWidgets('glass in a blend group under an Opacity is warned about', (
    tester,
  ) async {
    final printed = <String>[];
    final print = debugPrint;
    debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
    // Back before the test ends: Flutter 3.47 checks debugPrint before it
    // runs the tear-downs.
    try {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RawGlassLayer(
              child: LiquidGlassBlendGroup(
                child: Opacity(
                  opacity: 0.5,
                  child: RawGlass(
                    shape: LiquidOval(),
                    child: SizedBox(width: 40, height: 40),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    } finally {
      debugPrint = print;
    }
    expect(printed, contains(contains('only fades the')));
  });
}
