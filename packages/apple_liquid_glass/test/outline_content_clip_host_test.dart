import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/capturing_view.dart';

void main() {
  setUp(MotionClock.debugReset);

  for (final renderer in [
    const FlatGlassRenderer(),
    const LiquidGlassRenderer(),
    const FakeGlassRenderer(),
  ]) {
    testWidgets('a body drawn by its outline clips its content to the '
        'outline on $renderer', (tester) async {
      final view = CapturingView(
        tester,
        logicalSize: const Size(120, 120),
        pixelRatio: 1,
      );
      final edge = Path()
        ..moveTo(50, 0)
        ..lineTo(100, 100)
        ..lineTo(0, 100)
        ..close();
      final frame = ValueNotifier(
        GlassFrame(
          outline: GlassOutline(
            edge,
            field: () => LiquidGlassField.fromPath(edge),
          ),
        ),
      );
      addTearDown(frame.dispose);
      await tester.pumpWidget(
        View(
          view: view,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: GlassScope(
              renderer: renderer,
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 100,
                  height: 100,
                  child: GlassSurface.written(
                    frame: frame,
                    child: const ColoredBox(color: Color(0xFFFF0000)),
                  ),
                ),
              ),
            ),
          ),
        ),
        wrapWithView: false,
      );
      await loadGlass(tester);
      await pacedFrame(tester);
      final pixels = await view.pixels();
      bool red(Offset at) {
        final (:r, :g, :b, a: _) = pixels.at(at);
        return r > 200 && g < 60 && b < 60;
      }

      expect(red(const Offset(50, 80)), isTrue, reason: 'inside the outline');
      expect(
        red(const Offset(25, 30)),
        isFalse,
        reason: 'in the box, outside the outline',
      );
      expect(
        red(const Offset(75, 30)),
        isFalse,
        reason: 'in the box, outside the outline',
      );
    });
  }
}
