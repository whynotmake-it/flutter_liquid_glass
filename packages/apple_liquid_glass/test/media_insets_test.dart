import 'package:apple_liquid_glass/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'an overlay keeps the larger of the safe area and the keyboard clear',
    (tester) async {
      late EdgeInsets seen;
      Future<void> pump(double keyboard) => tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            padding: const EdgeInsets.fromLTRB(1, 2, 3, 34),
            viewInsets: EdgeInsets.only(bottom: keyboard),
          ),
          child: Builder(
            builder: (context) {
              seen = GlassInsets.paddingAboveKeyboardOf(context);
              return const SizedBox();
            },
          ),
        ),
      );
      await pump(0);
      expect(seen, const EdgeInsets.fromLTRB(1, 2, 3, 34));
      await pump(300);
      expect(seen, const EdgeInsets.fromLTRB(1, 2, 3, 300));
    },
  );

  testWidgets(
    "an overlay keeps the safe area above the keyboard clear; a window's "
    'buttons are not in it',
    (tester) async {
      final seen = <EdgeInsets>[];
      for (final controls in [
        GlassWindowControls.none,
        const GlassWindowControls(
          left: 62,
          lineCenter: 46,
        ),
      ]) {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              padding: EdgeInsets.fromLTRB(1, 52, 3, 34),
              viewInsets: EdgeInsets.only(bottom: 300),
            ),
            child: GlassEnvironmentOverride(
              windowControls: controls,
              child: Builder(
                builder: (context) {
                  seen.add(GlassInsets.overlayPaddingOf(context));
                  return const SizedBox();
                },
              ),
            ),
          ),
        );
      }
      expect(seen, const [
        EdgeInsets.fromLTRB(1, 52, 3, 300),
        EdgeInsets.fromLTRB(1, 52, 3, 300),
      ]);
    },
  );
}
