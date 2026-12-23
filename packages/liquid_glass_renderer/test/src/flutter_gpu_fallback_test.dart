import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/widgets/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

const _expectFlutterGpuFallback = bool.fromEnvironment(
  'EXPECT_FLUTTER_GPU_FALLBACK',
);

void main() {
  testWidgets(
    'draws fake glass and logs when Flutter GPU is unavailable',
    (tester) async {
      if (!_expectFlutterGpuFallback) return;

      final messages = <String>[];
      final previousDebugPrint = debugPrint;
      debugPrint = (message, {wrapWidth}) {
        if (message != null) messages.add(message);
      };

      try {
        await tester.pumpWidget(
          const MaterialApp(
            home: RawGlassLayer(
              child: RawGlass(
                shape: LiquidRoundedRectangle(radius: 24),
                child: SizedBox.square(dimension: 160),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ConsolidatedFakeGlassLayer), findsOneWidget);
        expect(
          messages,
          contains(
            contains('LiquidGlassLayer draws fake glass'),
          ),
        );
        expect(tester.takeException(), isNull);
      } finally {
        debugPrint = previousDebugPrint;
      }
    },
  );
}
