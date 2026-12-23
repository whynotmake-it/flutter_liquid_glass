import 'dart:ui' show Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'presentations/support.dart' show focusedLabel;
import 'support/tap_extension.dart';

Widget _app(Widget child) => GlassTestApp(
  home: Center(child: SizedBox(width: 340, child: child)),
);

void main() {
  testWidgets('the clear button reads as enabled, and a tap at the edge '
      'of its target clears', (tester) async {
    final semantics = tester.ensureSemantics();
    final controller = TextEditingController(text: 'glass');
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(GlassSearchField(controller: controller)));
    final clear = find.bySemanticsLabel('Clear text');
    expect(
      tester.getSemantics(clear).getSemanticsData().flagsCollection.isEnabled,
      Tristate.isTrue,
    );
    await expectTapExtension(
      tester,
      clear,
      () => controller.text.isEmpty ? 1 : 0,
      beyond: false,
    );
    semantics.dispose();
  });

  testWidgets('Space and Enter on the clear button report the cleared '
      'text', (tester) async {
    for (final key in [LogicalKeyboardKey.space, LogicalKeyboardKey.enter]) {
      final controller = TextEditingController(text: 'glass');
      addTearDown(controller.dispose);
      final changes = <String>[];
      await tester.pumpWidget(
        _app(
          GlassSearchField(
            key: ValueKey(key),
            controller: controller,
            onChanged: changes.add,
          ),
        ),
      );
      String? reached;
      for (var i = 0; i < 4 && reached != 'Clear text'; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        reached = focusedLabel(tester);
      }
      await tester.sendKeyEvent(key);
      await tester.settleMotion();
      expect(controller.text, isEmpty, reason: '$key');
      expect(changes, [''], reason: '$key');
    }
  });

  testWidgets('the app passes the states the field writes to', (
    tester,
  ) async {
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _app(GlassSearchField(statesController: states, focusNode: focus)),
    );
    expect(states.value, isNot(contains(WidgetState.focused)));
    focus.requestFocus();
    await tester.pump();
    expect(states.value, contains(WidgetState.focused));
    await tester.pumpWidget(
      _app(
        GlassSearchField(
          statesController: states,
          focusNode: focus,
          enabled: false,
        ),
      ),
    );
    expect(states.value, contains(WidgetState.disabled));
  });

  testWidgets('the keyboard, read only and the taps reach the editable text '
      'as a text field passes them', (tester) async {
    final controller = TextEditingController(text: 'glass');
    addTearDown(controller.dispose);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    var taps = 0;
    var cleared = 0;
    await tester.pumpWidget(
      _app(
        GlassSearchField(
          controller: controller,
          keyboardType: TextInputType.url,
          readOnly: true,
          maxLength: 8,
          textCapitalization: TextCapitalization.none,
          keyboardAppearance: Brightness.dark,
          scrollController: scroll,
          onTap: () => taps++,
          onChanged: (_) => cleared++,
        ),
      ),
    );
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.keyboardType, TextInputType.url);
    expect(editable.readOnly, isTrue);
    expect(editable.textCapitalization, TextCapitalization.none);
    expect(editable.keyboardAppearance, Brightness.dark);
    expect(editable.scrollController, same(scroll));
    expect(
      editable.inputFormatters!.whereType<LengthLimitingTextInputFormatter>(),
      [isA<LengthLimitingTextInputFormatter>()],
    );
    expect(editable.autocorrect, isFalse);
    await tester.tapAt(tester.getCenter(find.byType(EditableText)));
    await tester.settleMotion();
    await tester.tapAt(tester.getCenter(find.byType(GlassSearchIcon)));
    await tester.settleMotion();
    expect(taps, 2);
    await tester.tap(find.bySemanticsLabel('Clear text'), warnIfMissed: false);
    await tester.settleMotion();
    expect((controller.text, cleared), ('glass', 0));
  });
}
