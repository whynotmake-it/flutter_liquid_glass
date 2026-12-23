import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/text_caret.dart';

final _ios = TargetPlatformVariant.only(TargetPlatform.iOS);

Widget _app(Widget child, {MotionHapticRecorder? haptics}) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: MotionHapticScope(
        player: haptics ?? MotionHapticRecorder(),
        child: child!,
      ),
    ),
  ),
  home: Center(child: SizedBox(width: 300, child: child)),
);

final _lens = find.byWidgetPredicate(
  (widget) => widget is GlassSurface && widget.role == GlassRole.lens,
);

EditableTextState _text(WidgetTester tester) =>
    tester.state<EditableTextState>(find.byType(EditableText));

int _offsetAt(WidgetTester tester, Offset global) =>
    _text(tester).renderEditable.getPositionForPoint(global).offset;

// Focuses the field with the caret under [at], and waits out the double tap.
Future<void> _caretAt(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 1));
}

// Touches [at] and runs the frame the touch wakes the motion clock for, so
// later pumps count from the touch.
Future<TestGesture> _touch(WidgetTester tester, Offset at) async {
  final gesture = await tester.startGesture(at);
  await tester.pump();
  return gesture;
}

Future<TextEditingController> _field(
  WidgetTester tester, {
  MotionHapticRecorder? haptics,
  String text = 'Hello wide world',
}) async {
  final controller = TextEditingController(text: text);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    _app(GlassTextField(controller: controller), haptics: haptics),
  );
  return controller;
}

void main() {
  testWidgets(
    'a press within 40 of the caret grabs it after 0.07 s without a haptic, '
    'and the caret keeps the finger offset from it',
    (tester) async {
      final haptics = MotionHapticRecorder();
      final controller = await _field(tester, haptics: haptics);
      final text = tester.getRect(find.byType(EditableText));
      await _caretAt(tester, text.centerLeft + const Offset(40, 0));
      final caret = caretRect(tester).center;
      final gesture = await _touch(tester, caret + const Offset(12, 0));
      await tester.pump(const Duration(milliseconds: 60));
      expect(_lens, findsNothing);
      await tester.pump(const Duration(milliseconds: 20));
      expect(_lens, findsOneWidget);
      expect(haptics.played, isEmpty);

      await gesture.moveBy(const Offset(30, 0));
      await tester.pump();
      final aligned = _offsetAt(tester, caret + const Offset(30, 0));
      expect(controller.selection.baseOffset, aligned);
      expect(aligned, isNot(_offsetAt(tester, caret + const Offset(42, 0))));

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(_text(tester).selectionOverlay?.toolbarIsVisible, isFalse);
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.selection.baseOffset, aligned);
      expect(controller.selection.isCollapsed, isTrue);
      expect(_text(tester).selectionOverlay?.toolbarIsVisible, isTrue);
      await tester.pumpAndSettle();
      expect(_lens, findsNothing);
    },
    variant: _ios,
  );

  testWidgets(
    'a still press by the caret, as short as a slow tap, leaves the caret '
    'where it was, shows the edit menu 0.2 s after the release and is no '
    'tap of the field',
    (tester) async {
      var taps = 0;
      final controller = TextEditingController(text: 'Hello wide world');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(GlassTextField(controller: controller, onTap: () => taps++)),
      );
      final text = tester.getRect(find.byType(EditableText));
      await _caretAt(tester, text.centerLeft + const Offset(40, 0));
      final caret = controller.selection;
      taps = 0;
      final gesture = await _touch(
        tester,
        caretRect(tester).center + const Offset(20, 0),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pump();
      expect(controller.selection.baseOffset, caret.baseOffset);
      await tester.pump(const Duration(milliseconds: 150));
      expect(_text(tester).selectionOverlay?.toolbarIsVisible, isFalse);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_text(tester).selectionOverlay?.toolbarIsVisible, isTrue);
      await tester.pumpAndSettle();
      expect(controller.selection.baseOffset, caret.baseOffset);
      expect(taps, 0);
    },
    variant: _ios,
  );

  testWidgets(
    'a press within 40 of the caret rect but not of its center waits 0.5 s, '
    'grabs the caret and plays a selection haptic',
    (tester) async {
      final haptics = MotionHapticRecorder();
      final controller = TextEditingController(
        text: 'First line\nSecond line\nThird line',
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          SizedBox(height: 160, child: GlassTextView(controller: controller)),
          haptics: haptics,
        ),
      );
      final text = tester.getRect(find.byType(EditableText));
      await _caretAt(tester, text.topLeft + const Offset(40, 55));
      final caret = caretRect(tester);
      final start = Offset(caret.center.dx + 30, caret.top - 20);
      expect((start - caret.center).distance, greaterThan(40));
      final gesture = await _touch(tester, start);
      await tester.pump(const Duration(milliseconds: 450));
      expect(_lens, findsNothing);
      await tester.pump(const Duration(milliseconds: 60));
      expect(_lens, findsOneWidget);
      expect(haptics.played, [MotionHaptic.selection]);
      await gesture.moveBy(const Offset(10, 0));
      await tester.pump();
      expect(
        controller.selection.baseOffset,
        _offsetAt(tester, caret.center + const Offset(10, 0)),
      );
      await gesture.up();
      await tester.pumpAndSettle();
    },
    variant: _ios,
  );

  testWidgets(
    'a press away from the caret waits 0.5 s, plays a selection haptic and '
    'takes the caret under the finger',
    (tester) async {
      final haptics = MotionHapticRecorder();
      final controller = await _field(tester, haptics: haptics);
      final text = tester.getRect(find.byType(EditableText));
      await _caretAt(tester, text.centerRight - const Offset(2, 0));
      final finger = text.centerLeft + const Offset(30, 0);
      final gesture = await _touch(tester, finger);
      await tester.pump(const Duration(milliseconds: 450));
      expect(_lens, findsNothing);
      expect(haptics.played, isEmpty);
      await tester.pump(const Duration(milliseconds: 60));
      expect(_lens, findsOneWidget);
      expect(haptics.played, [MotionHaptic.selection]);
      expect(controller.selection.baseOffset, _offsetAt(tester, finger));
      expect(controller.selection.isCollapsed, isTrue);

      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(
        controller.selection.baseOffset,
        _offsetAt(tester, finger + const Offset(40, 0)),
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_lens, findsNothing);
      expect(haptics.played, hasLength(1));
    },
    variant: _ios,
  );

  testWidgets(
    'an unfocused field takes a press after 0.5 s, focused and with the '
    'caret under the finger',
    (tester) async {
      final controller = await _field(tester);
      final text = tester.getRect(find.byType(EditableText));
      final finger = text.centerLeft + const Offset(30, 0);
      final gesture = await _touch(tester, finger);
      await tester.pump(const Duration(milliseconds: 450));
      expect(_lens, findsNothing);
      await tester.pump(const Duration(milliseconds: 60));
      expect(_lens, findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_text(tester).widget.focusNode.hasFocus, isTrue);
      expect(controller.selection.baseOffset, _offsetAt(tester, finger));
      expect(controller.selection.isCollapsed, isTrue);
    },
    variant: _ios,
  );

  for (final (travel, raises) in const [(7.0, true), (9.0, false)]) {
    testWidgets(
      'a finger that travels $travel before the delay '
      '${raises ? 'still raises' : 'raises no'} loupe',
      (tester) async {
        await _field(tester);
        final text = tester.getRect(find.byType(EditableText));
        await _caretAt(tester, text.centerRight - const Offset(2, 0));
        final gesture = await _touch(
          tester,
          text.centerLeft + const Offset(30, 0),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await gesture.moveBy(Offset(travel, 0));
        await tester.pump(const Duration(milliseconds: 400));
        expect(_lens, raises ? findsOneWidget : findsNothing);
        await gesture.up();
        await tester.pumpAndSettle();
      },
      variant: _ios,
    );
  }

  testWidgets(
    'the second tap of a double tap by the caret waits the long delay',
    (tester) async {
      await _field(tester);
      final text = tester.getRect(find.byType(EditableText));
      await _caretAt(tester, text.centerLeft + const Offset(40, 0));
      final caret = caretRect(tester).center;
      await tester.tapAt(caret);
      await tester.pump(const Duration(milliseconds: 100));
      final gesture = await _touch(tester, caret);
      await tester.pump(const Duration(milliseconds: 150));
      expect(_lens, findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
    },
    variant: _ios,
  );

  testWidgets(
    'the caret stays on its line until the finger is 39 below where it '
    'pressed, then follows 39 above it',
    (tester) async {
      final controller = TextEditingController(
        text: 'First line\nSecond line\nThird line\nFourth line',
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          SizedBox(height: 160, child: GlassTextView(controller: controller)),
        ),
      );
      final text = tester.getRect(find.byType(EditableText));
      await _caretAt(tester, text.topRight + const Offset(-2, 11));
      final finger = text.topLeft + const Offset(30, 11);
      final gesture = await _touch(tester, finger);
      await tester.pump(const Duration(milliseconds: 520));
      final firstLine = caretRect(tester);
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump();
      expect(caretRect(tester).center.dy, closeTo(firstLine.center.dy, 0.01));
      await gesture.moveBy(Offset(0, 9 + firstLine.height + 4));
      await tester.pump();
      expect(
        caretRect(tester).center.dy,
        greaterThan(firstLine.center.dy + firstLine.height / 2),
      );
      expect(
        controller.selection.baseOffset,
        _offsetAt(tester, finger + Offset(0, firstLine.height + 4)),
      );
      await gesture.up();
      await tester.pumpAndSettle();
    },
    variant: _ios,
  );

  testWidgets(
    'the real caret hides while the press moves it and is back once the '
    'floating cursor has glided onto it',
    (tester) async {
      await _field(tester);
      final text = tester.getRect(find.byType(EditableText));
      await _caretAt(tester, text.centerLeft + const Offset(40, 0));
      final shown = _text(tester).renderEditable.backgroundCursorColor;
      final gesture = await _touch(tester, caretRect(tester).center);
      await tester.pump(const Duration(milliseconds: 80));
      expect(_text(tester).renderEditable.backgroundCursorColor?.a, 0);
      await gesture.up();
      await tester.pump();
      expect(_text(tester).renderEditable.backgroundCursorColor?.a, 0);
      await tester.pump(const Duration(milliseconds: 200));
      expect(_text(tester).renderEditable.backgroundCursorColor, shown);
      await tester.pumpAndSettle();
    },
    variant: _ios,
  );

  testWidgets(
    'a press on a ranged selection raises no loupe',
    (tester) async {
      final controller = await _field(tester);
      final text = tester.getRect(find.byType(EditableText));
      await _caretAt(tester, text.centerLeft + const Offset(40, 0));
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 10,
      );
      await tester.pump();
      final gesture = await _touch(
        tester,
        text.centerLeft + const Offset(20, 0),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(_lens, findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
    },
    variant: _ios,
  );
}
