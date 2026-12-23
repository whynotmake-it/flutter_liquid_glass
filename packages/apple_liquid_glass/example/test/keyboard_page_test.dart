import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/app.dart';
import 'package:apple_liquid_glass_example/components/components_page.dart';
import 'package:apple_liquid_glass_example/components/keyboard_page.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _frame = Duration(milliseconds: 16);

Future<void> _frames(WidgetTester tester, [int count = 60]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(_frame);
  }
}

final _composer = find.byType(GlassTextField);

// The composer's field stands on the bar's bottom edge.
double _barBottom(WidgetTester tester) => tester.getRect(_composer).bottom;

// The gallery on an iPhone 17 Pro in portrait, its home indicator's band 34
// points tall, under a scope that reads [keyboard]: the outermost scope,
// which the gallery's own defers to. Opens the keyboard page from the
// catalog, then its conversation.
Future<void> _openConversation(
  WidgetTester tester,
  GlassTestKeyboard keyboard,
) async {
  tester.view
    ..physicalSize = const Size(402, 874) * 3
    ..devicePixelRatio = 3
    ..viewPadding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3)
    ..padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    GlassTestScope(keyboardReader: keyboard, child: const GalleryApp()),
  );
  await _frames(tester, 30);
  final row = find.descendant(
    of: find.byType(ComponentsPage),
    matching: find.text('Keyboard'),
  );
  final catalog = find
      .descendant(
        of: find.byType(ComponentsPage),
        matching: find.byType(Scrollable),
      )
      .first;
  for (var i = 0; i < 40; i++) {
    if (row.evaluate().isNotEmpty && tester.getCenter(row).dy < 640) break;
    await tester.drag(catalog, const Offset(0, -140));
    await _frames(tester, 20);
  }
  await tester.tap(row);
  await _frames(tester, 90);
  expect(find.byType(KeyboardPage), findsOneWidget);
  await tester.tap(find.text('Open the conversation'));
  await _frames(tester, 90);
}

void main() {
  setUp(MotionClock.debugReset);

  testWidgets('the catalog opens the keyboard page, whose conversation '
      'focuses its composer and sends what it holds', (tester) async {
    await _openConversation(tester, GlassTestKeyboard());
    await tester.tap(_composer);
    await _frames(tester, 10);
    final field = tester.widget<EditableText>(
      find.descendant(of: _composer, matching: find.byType(EditableText)),
    );
    expect(field.focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.enterText(_composer, 'Pots on Friday?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await _frames(tester, 10);
    expect(find.text('Pots on Friday?'), findsOneWidget);
    expect(field.controller.text, isEmpty);
  });

  testWidgets('the composer rides on the keyboard, a touch on the list lets '
      'the keyboard be dragged down, and the composer follows the drag', (
    tester,
  ) async {
    final keyboard = GlassTestKeyboard();
    await _openConversation(tester, keyboard);
    expect(_barBottom(tester), 874 - 34);

    await tester.tap(_composer);
    await tester.raiseGlassKeyboard(keyboard, height: 336);
    expect(_barBottom(tester), 874 - 336 - 8);

    const touch = Offset(201, 300);
    final finger = await tester.startGesture(touch);
    await tester.pump(_frame);
    expect(keyboard.armed, [
      [touch],
    ]);

    for (final height in [300.0, 240.0, 200.0]) {
      await tester.dragGlassKeyboard(keyboard, [height]);
      expect(_barBottom(tester), 874 - height - 8, reason: '$height');
    }
    await finger.up();
    await tester.lowerGlassKeyboard(keyboard);
    expect(_barBottom(tester), 874 - 34);
  });
}
