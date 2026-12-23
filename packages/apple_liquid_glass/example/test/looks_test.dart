import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/hold_button.dart';
import 'package:apple_liquid_glass_example/looks/mode_selector.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => WidgetsApp(
  color: const Color(0xFFFFFFFF),
  builder: (context, _) => GlassTestScope(child: child),
);

void main() {
  group('a hold button', () {
    Future<List<int>> pump(WidgetTester tester, {FocusNode? focus}) async {
      final confirmed = <int>[];
      await tester.pumpWidget(
        _app(
          Center(
            child: HoldButton(
              semanticLabel: 'Empty the pot',
              color: const Color(0xFFFF3B30),
              onConfirmed: () => confirmed.add(confirmed.length),
              child: const SizedBox.square(dimension: 20),
            ),
          ),
        ),
      );
      return confirmed;
    }

    testWidgets('acts once when a finger holds it to the end, and not again '
        'on the release', (tester) async {
      final confirmed = await pump(tester);
      final finger = await tester.startGesture(
        tester.getCenter(find.byType(HoldButton)),
      );
      await tester.pumpMotionFrames(50);
      expect(confirmed, isEmpty);
      await tester.pumpMotionFrames(12);
      expect(confirmed, hasLength(1));
      await finger.up();
      await tester.settleMotion();
      expect(confirmed, hasLength(1));
    });

    testWidgets('does nothing when let go early, and starts over', (
      tester,
    ) async {
      final confirmed = await pump(tester);
      for (var i = 0; i < 3; i++) {
        final finger = await tester.startGesture(
          tester.getCenter(find.byType(HoldButton)),
        );
        await tester.pumpMotionFrames(30);
        await finger.up();
        await tester.pumpMotionFrames(2);
      }
      await tester.settleMotion();
      expect(confirmed, isEmpty);
    });

    testWidgets('acts at once for a key and a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      final confirmed = await pump(tester);
      tester.semantics.tap(find.semantics.byLabel('Empty the pot'));
      await tester.settleMotion();
      expect(confirmed, hasLength(1));
      Focus.of(
        tester.element(
          find.descendant(
            of: find.byType(HoldButton),
            matching: find.byWidgetPredicate(
              (widget) => widget is SizedBox && widget.width == 20,
            ),
          ),
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.settleMotion();
      expect(confirmed, hasLength(2));
      semantics.dispose();
    });
  });

  testWidgets('a mode selector follows a drag, its lens between two colors on '
      'the way', (tester) async {
    const modes = [
      Mode(IconData(0xe000), 'Water', Color(0xFF0000FF)),
      Mode(IconData(0xe001), 'Light', Color(0xFFFF0000)),
    ];
    var selected = 0;
    await tester.pumpWidget(
      _app(
        Center(
          child: SizedBox(
            width: 240,
            child: StatefulBuilder(
              builder: (context, setState) => ModeSelector(
                modes: modes,
                selected: selected,
                semanticLabel: 'Mode',
                onChanged: (index) => setState(() => selected = index),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    Color tint() => tester
        .widgetList<GlassSurface>(find.byType(GlassSurface))
        .firstWhere((surface) => surface.role == GlassRole.lens)
        .frame!
        .value
        .tint!;
    expect(tint(), modes.first.color);
    final at = tester.getRect(find.byType(ModeSelector));
    final finger = await tester.startGesture(
      at.centerLeft + const Offset(60, 0),
    );
    await tester.pumpMotionFrames(20);
    await finger.moveTo(at.center);
    await tester.pumpMotionFrames(40);
    expect(tint().r, inExclusiveRange(0.2, 0.8));
    expect(tint().b, inExclusiveRange(0.2, 0.8));
    await finger.moveTo(at.centerRight - const Offset(40, 0));
    await tester.pumpMotionFrames(40);
    await finger.up();
    await tester.settleMotion();
    expect(selected, 1);
    expect(tint(), modes.last.color);
  });
}
