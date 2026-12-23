import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

Future<void> _presentCard(
  WidgetTester tester, {
  required WidgetBuilder builder,
  GlassTestKeyboard? keyboardReader,
  ValueChanged<String?>? onResult,
}) async {
  await presentSheet(
    tester,
    (context) => showGlassSheet<String>(
      context: context,
      builder: builder,
      sizing: GlassSheetSizing.form,
    ).then((value) => onResult?.call(value)),
    keyboardReader: keyboardReader,
    settle: false,
  );
  await tester.settleMotion(step: formSheetFrame);
}

void main() {
  testWidgets("a card's content keyboard inset is what the keyboard covers "
      'of the card where it is drawn in each frame, as the keyboard shows '
      'and hides', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    final reader = GlassTestKeyboard();
    var inset = -1.0;
    await _presentCard(
      tester,
      keyboardReader: reader,
      builder: (context) {
        inset = MediaQuery.viewInsetsOf(context).bottom;
        return const SizedBox.expand(key: sheetContentKey);
      },
    );
    final frames = <String>[];
    Future<void> follow(List<double> keyboard) async {
      for (final height in keyboard) {
        tester.view.viewInsets = FakeViewPadding(bottom: height * 2);
        await tester.pump(formSheetFrame);
        final bottom = tester.getRect(find.byKey(sheetContentKey)).bottom;
        final covered = math.max(0, height - (1210 - bottom));
        if ((inset - covered).abs() > 0.01) {
          frames.add(
            'keyboard $height, card bottom $bottom: inset $inset, '
            'covered $covered',
          );
        }
      }
    }

    reader.announce(
      const GlassKeyboard(
        phase: GlassKeyboardPhase.showing,
        restHeight: 400,
        duration: Duration(milliseconds: 250),
      ),
    );
    await follow([
      for (var i = 0; i < 4; i++) 0,
      for (var i = 1; i <= 16; i++) 25.0 * i,
    ]);
    reader.announce(
      const GlassKeyboard(phase: GlassKeyboardPhase.shown, restHeight: 400),
    );
    await follow([for (var i = 0; i < 60; i++) 400]);
    expect(tester.getRect(find.byKey(sheetContentKey)).bottom, lessThan(810));
    expect(inset, 0);
    reader.announce(
      const GlassKeyboard(
        phase: GlassKeyboardPhase.hiding,
        restHeight: 0,
        duration: Duration(milliseconds: 250),
      ),
    );
    await follow([
      for (var i = 0; i < 6; i++) 400,
      for (var i = 1; i <= 16; i++) 400 - 25.0 * i,
      for (var i = 0; i < 30; i++) 0,
    ]);
    expect(frames, isEmpty);
  });

  testWidgets("a fast swipe down on a card's list too short to scroll "
      'dismisses the card: the list takes no drag it has no room for', (
    tester,
  ) async {
    GlassTestWindows.iPadPro11.apply(tester);
    String? result = 'pending';
    await _presentCard(
      tester,
      onResult: (value) => result = value,
      builder: (context) => ListView(
        key: sheetContentKey,
        controller: GlassSheet.scrollControllerOf(context),
        children: const [SizedBox(height: 100, child: Text('one row'))],
      ),
    );
    final card = tester.getRect(find.byKey(sheetContentKey));
    expect(card.size, const Size(580, 660));
    const speed = 1500.0;
    final step = speed * formSheetFrame.inMicroseconds / 1e6;
    final finger = await tester.createGesture();
    var time = Duration.zero;
    await finger.down(card.center, timeStamp: time);
    for (var i = 0; i < 6; i++) {
      time += formSheetFrame;
      await finger.moveBy(Offset(0, step), timeStamp: time);
      await tester.pump(formSheetFrame);
    }
    await finger.up(timeStamp: time);
    await tester.settleMotion(step: formSheetFrame);
    expect(result, isNull);
  });

  testWidgets("a card's keyboard announcement reads, before the keyboard "
      'moves, the part of the card it will cover once the card centres '
      'above it', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    final reader = GlassTestKeyboard();
    late GlassKeyboard keyboard;
    late double height;
    await _presentCard(
      tester,
      keyboardReader: reader,
      builder: (context) {
        keyboard = GlassKeyboard.of(context);
        height = GlassKeyboard.heightOf(context);
        return sheetContent(context);
      },
    );
    reader.announce(
      const GlassKeyboard(
        phase: GlassKeyboardPhase.showing,
        restHeight: 600,
        duration: Duration(milliseconds: 250),
      ),
    );
    await tester.pump();
    // The 660 point card centres in the 610 points above the keyboard as
    // far as the 32 point margin lets it: its bottom at 32 + 660, 82 below
    // the keyboard's top.
    expect(keyboard.restHeight, moreOrLessEquals(82, epsilon: 1e-6));
    expect(height, 0);
  });
}
