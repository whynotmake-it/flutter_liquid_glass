import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'presentations/support.dart' show macWindow;

const _button = Key('button');
const _panel = Key('panel');

Widget _app({GlassTooltipStyle? theme, GlassTooltipStyle? style}) => WidgetsApp(
  color: const Color(0xFF000000),
  builder: (context, _) => GlassTestScope(
    theme: GlassThemeData(styles: [?theme]),
    child: Overlay(
      initialEntries: [
        OverlayEntry(
          builder: (context) => Align(
            alignment: const Alignment(0, -0.5),
            child: DefaultTextStyle(
              style: const TextStyle(fontWeight: FontWeight.w700),
              maxLines: 1,
              child: GlassTooltip(
                message: 'New letter',
                shortcut: const Text('N'),
                style: style,
                child: const SizedBox(
                  key: _button,
                  width: 44,
                  height: 44,
                  child: ColoredBox(color: Color(0xFF3478F6)),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);

Future<void> _rest(WidgetTester tester) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  addTearDown(mouse.removePointer);
  await mouse.moveTo(tester.getCenter(find.byKey(_button)));
}

Finder get _tip => find.text('New letter');

void main() {
  testWidgets("the theme's wait delays the hint", (tester) async {
    macWindow.apply(tester);
    await tester.pumpWidget(
      _app(theme: const GlassTooltipStyle(waitDuration: Duration(seconds: 1))),
    );
    await _rest(tester);
    await tester.pump(const Duration(milliseconds: 900));
    expect(_tip, findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(_tip, findsOneWidget);
  });

  testWidgets("the tooltip's own style wins over the theme's", (
    tester,
  ) async {
    macWindow.apply(tester);
    await tester.pumpWidget(
      _app(
        theme: const GlassTooltipStyle(waitDuration: Duration(seconds: 1)),
        style: const GlassTooltipStyle(
          waitDuration: Duration(milliseconds: 200),
        ),
      ),
    );
    await _rest(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_tip, findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(_tip, findsOneWidget);
  });

  testWidgets("an app's panel shows inside the presentation boundary, placed "
      'by the metrics', (tester) async {
    macWindow.apply(tester);
    GlassTooltipDetails? given;
    DefaultTextStyle? text;
    await tester.pumpWidget(
      _app(
        theme: GlassTooltipStyle(
          metrics: const GlassTooltipMetrics(gap: 10),
          builder: (context, details) {
            given = details;
            text = DefaultTextStyle.of(context);
            return SizedBox(
              key: _panel,
              width: 120,
              height: 30,
              child: Text(details.message),
            );
          },
        ),
      ),
    );
    await tester.showGlassTooltip(find.byKey(_button));
    final panel = find.byKey(_panel);
    expect(panel, findsOneWidget);
    expect(_tip, findsOneWidget);
    expect(find.byType(GlassSurface), findsNothing);
    expect(
      find.ancestor(
        of: panel,
        matching: find.byType(GlassPresentationBoundary),
      ),
      findsOneWidget,
    );
    expect(text!.maxLines, isNull, reason: 'the builder reads the boundary');
    expect(text!.style.fontWeight, isNot(FontWeight.w700));
    expect(given!.message, 'New letter');
    expect(given!.metrics, const GlassTooltipMetrics(gap: 10));
    final button = tester.getRect(find.byKey(_button));
    final rect = tester.getRect(panel);
    expect(rect.top, button.bottom + 10);
    expect(rect.center.dx, closeTo(button.center.dx, 1e-9));
  });

  testWidgets("the style's text and shortcut color draw the default panel", (
    tester,
  ) async {
    macWindow.apply(tester);
    const red = Color(0xFFFF0000);
    await tester.pumpWidget(
      _app(
        theme: const GlassTooltipStyle(
          textStyle: TextStyle(fontWeight: FontWeight.w600),
          shortcutColor: red,
          metrics: GlassTooltipMetrics(radius: 6),
        ),
      ),
    );
    await tester.showGlassTooltip(find.byKey(_button));
    expect(
      DefaultTextStyle.of(tester.element(_tip)).style.fontWeight,
      FontWeight.w600,
    );
    expect(
      DefaultTextStyle.of(tester.element(find.text('N'))).style.color,
      red,
    );
    final body = tester.widget<FlatGlassSurface>(find.byType(FlatGlassSurface));
    expect(
      body.details.frame.value.shape,
      const LiquidRoundedSuperellipse(radius: 6),
    );
  });
}
