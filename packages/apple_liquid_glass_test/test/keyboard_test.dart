import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/media.dart';

const _bar = Key('bar');

void main() {
  testWidgets('raiseGlassKeyboard, dragGlassKeyboard and lowerGlassKeyboard '
      'move a keyboard bar as iOS moves the keyboard', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final keyboard = GlassTestKeyboard();
    late GlassKeyboardPhase phase;
    await tester.pumpWidget(
      MediaQuery.fromView(
        view: tester.view,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            keyboardReader: keyboard,
            child: GlassKeyboardBar(
              bar: const SizedBox(key: _bar, height: 50),
              child: Builder(
                builder: (context) {
                  phase = GlassKeyboard.of(context).phase;
                  return const GlassKeyboardDismissRegion(
                    child: SizedBox.expand(),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    double bottom() => tester.getRect(find.byKey(_bar)).bottom;
    expect(bottom(), 874 - 34);

    await tester.raiseGlassKeyboard(keyboard, height: 336);
    expect(phase, GlassKeyboardPhase.shown);
    expect(bottom(), 874 - 336 - 8);

    await tester.dragGlassKeyboard(keyboard, [300, 240, 200]);
    expect(phase, GlassKeyboardPhase.interactive);
    expect(bottom(), 874 - 200 - 8);
    expect(keyboard.reads.last.height, 200);

    await tester.lowerGlassKeyboard(keyboard);
    expect(phase, GlassKeyboardPhase.hidden);
    expect(bottom(), 874 - 34);
  });

  testWidgets('setGlassKeyboardInset sets the inset and takes it out of the '
      'bottom padding, as the engine does', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var media = await mediaOf(tester);
    expect(media.viewInsets.bottom, 0);
    expect(media.padding.bottom, 34);

    tester.setGlassKeyboardInset(20);
    media = await mediaOf(tester);
    expect(media.viewInsets.bottom, 20);
    expect(media.padding.bottom, 14);
    expect(media.padding.top, 62);
    expect(media.viewPadding.bottom, 34);

    tester.setGlassKeyboardInset(336);
    media = await mediaOf(tester);
    expect(media.viewInsets.bottom, 336);
    expect(media.padding.bottom, 0);

    tester.setGlassKeyboardInset(0);
    media = await mediaOf(tester);
    expect(media.viewInsets.bottom, 0);
    expect(media.padding.bottom, 34);
  });

  final heights = ValueVariant({20.0, 336.0});
  testWidgets('setGlassKeyboardInset resets the inset at the end of each run '
      'of a variant, which reuses one tester', (tester) async {
    addTearDown(() => expect(tester.view.viewInsets.bottom, 0));
    final height = heights.currentValue!;
    tester.setGlassKeyboardInset(height);
    expect(
      tester.view.viewInsets.bottom,
      height * tester.view.devicePixelRatio,
    );
  }, variant: heights);
}
