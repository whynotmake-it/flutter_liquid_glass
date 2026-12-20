import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FocusNode focus;
  late ScrollController controller;
  ScrollViewKeyboardDismissBehavior? read;

  setUp(() {
    focus = FocusNode();
    controller = ScrollController();
    read = null;
  });
  tearDown(() {
    focus.dispose();
    controller.dispose();
  });

  Widget page(
    GlassKeyboardDismissBehavior behavior, {
    GlassKeyboardReader? keyboard,
  }) => GlassTestApp(
    keyboardReader: keyboard,
    home: GlassContentScroll(
      keyboardDismissBehavior: behavior,
      child: Builder(
        builder: (context) {
          read = ScrollConfiguration.of(
            context,
          ).getKeyboardDismissBehavior(context);
          return ListView(
            controller: controller,
            children: [
              GlassTextField(focusNode: focus, placeholder: 'Type'),
              for (var i = 0; i < 40; i++)
                SizedBox(height: 44, child: Text('Row $i')),
            ],
          );
        },
      ),
    ),
  );

  Future<void> focused(WidgetTester tester, Widget app) async {
    tester.setGlassKeyboardInset(0);
    await tester.pumpWidget(app);
    focus.requestFocus();
    await tester.pump();
    expect(focus.hasFocus, isTrue);
  }

  testWidgets("onDrag is the scroll behavior's: a drag lets the keyboard go, "
      'a scroll from code leaves it', (tester) async {
    await focused(tester, page(GlassKeyboardDismissBehavior.onDrag));
    expect(read, ScrollViewKeyboardDismissBehavior.onDrag);
    controller.jumpTo(300);
    await tester.pump();
    unawaited(
      controller.animateTo(
        100,
        duration: const Duration(milliseconds: 200),
        curve: Curves.linear,
      ),
    );
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue, reason: 'no drag, no dismissal');
    await tester.drag(find.text('Row 10'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isFalse);
  });

  testWidgets('a change of the behavior reaches the scroll views', (
    tester,
  ) async {
    await tester.pumpWidget(page(GlassKeyboardDismissBehavior.onDrag));
    expect(read, ScrollViewKeyboardDismissBehavior.onDrag);
    await tester.pumpWidget(page(GlassKeyboardDismissBehavior.manual));
    expect(read, ScrollViewKeyboardDismissBehavior.manual);
  });

  testWidgets('interactive without tracking lets the keyboard go on a drag', (
    tester,
  ) async {
    await focused(tester, page(GlassKeyboardDismissBehavior.interactive));
    expect(read, ScrollViewKeyboardDismissBehavior.onDrag);
    await tester.drag(find.text('Row 10'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isFalse);
  });

  testWidgets('interactive under a platform that cannot track the keyboard '
      'lets it go on a drag once the platform says so', (tester) async {
    final keyboard = GlassTestKeyboard(tracks: false);
    await focused(
      tester,
      page(GlassKeyboardDismissBehavior.interactive, keyboard: keyboard),
    );
    await tester.pump();
    expect(read, ScrollViewKeyboardDismissBehavior.onDrag);
    await tester.drag(find.text('Row 10'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isFalse);
  });

  testWidgets('interactive with tracking leaves the keyboard to the finger', (
    tester,
  ) async {
    final keyboard = GlassTestKeyboard();
    await focused(
      tester,
      page(GlassKeyboardDismissBehavior.interactive, keyboard: keyboard),
    );
    expect(read, ScrollViewKeyboardDismissBehavior.manual);
    await tester.drag(find.text('Row 10'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    expect(keyboard.armed, isNotEmpty);
  });
}
