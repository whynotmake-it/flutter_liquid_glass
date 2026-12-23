import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'presentations/support.dart' show macWindow;

const _child = Key('child');

Widget _app({required Alignment at, required Size size}) => WidgetsApp(
  color: const Color(0xFF000000),
  builder: (context, _) => GlassTestScope(
    child: Overlay(
      initialEntries: [
        OverlayEntry(
          builder: (context) => Align(
            alignment: at,
            child: GlassTooltip(
              message: 'New letter',
              shortcut: const Text('N'),
              child: SizedBox.fromSize(
                key: _child,
                size: size,
                child: const ColoredBox(color: Color(0xFF3478F6)),
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);

Future<Rect> _panel(WidgetTester tester) async {
  await tester.showGlassTooltip(find.byKey(_child));
  return tester.getRect(
    find.ancestor(
      of: find.text('New letter'),
      matching: find.byType(GlassSurface),
    ),
  );
}

void main() {
  testWidgets('a child with no room above or below for the hint gets it '
      'below, lifted into the margin of the screen', (tester) async {
    macWindow.apply(tester);
    await tester.pumpWidget(
      _app(at: Alignment.center, size: const Size(44, 560)),
    );
    final child = tester.getRect(find.byKey(_child));
    final panel = await _panel(tester);
    expect(panel.bottom, 600 - 8);
    expect(panel.top, greaterThan(child.top));
  });

  testWidgets('a child at the edge of the screen gets its hint clamped to '
      'the margin, not centered on it', (tester) async {
    macWindow.apply(tester);
    await tester.pumpWidget(
      _app(at: const Alignment(-1, -0.5), size: const Size(44, 44)),
    );
    final child = tester.getRect(find.byKey(_child));
    final panel = await _panel(tester);
    expect(panel.left, 8);
    expect(panel.top, child.bottom + 6);
  });
}
