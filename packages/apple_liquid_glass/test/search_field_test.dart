import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/widgets/controls/search_field.dart'
    show SearchFieldTuning;
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget child, {
  GlassThemeData theme = const GlassThemeData(),
  TextScaler textScaler = TextScaler.noScaling,
}) => MediaQuery(
  data: MediaQueryData(textScaler: textScaler),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      theme: theme,
      child: Center(child: SizedBox(width: 340, child: child)),
    ),
  ),
);

GlassFrame _frameOf(WidgetTester tester) =>
    tester.widget<GlassSurface>(find.byType(GlassSurface)).frame!.value;

void main() {
  testWidgets('typing reports the text; the clear button clears it', (
    tester,
  ) async {
    final changes = <String>[];
    await tester.pumpWidget(_app(GlassSearchField(onChanged: changes.add)));
    expect(find.text('Search'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'glass');
    await tester.pump();
    expect(changes.last, 'glass');
    expect(find.text('Search'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Clear text'));
    await tester.pump();
    expect(changes.last, '');
    expect(find.text('Search'), findsOneWidget);
    expect(find.bySemanticsLabel('Clear text'), findsNothing);
  });

  testWidgets('a press lifts the capsule after its delay; a tap focuses', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(_app(GlassSearchField(focusNode: focus)));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassSearchField)) - const Offset(140, 0),
    );
    await tester.pumpMotionFrames(12);
    expect(_frameOf(tester).scaleX, greaterThan(1));
    expect(_frameOf(tester).scaleX, _frameOf(tester).scaleY);
    await gesture.up();
    await tester.settleMotion();
    expect(focus.hasFocus, isTrue);
    expect(_frameOf(tester).scaleX, 1);
  });

  testWidgets('submitting reports the text', (tester) async {
    final submitted = <String>[];
    await tester.pumpWidget(_app(GlassSearchField(onSubmitted: submitted.add)));
    await tester.enterText(find.byType(EditableText), 'lens');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(submitted, ['lens']);
  });

  testWidgets('the action key is Search unless the app says otherwise, and '
      'formatters filter what the user types', (tester) async {
    await tester.pumpWidget(_app(const GlassSearchField()));
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).textInputAction,
      TextInputAction.search,
    );
    final changes = <String>[];
    await tester.pumpWidget(
      _app(
        GlassSearchField(
          textInputAction: TextInputAction.done,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: changes.add,
        ),
      ),
    );
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).textInputAction,
      TextInputAction.done,
    );
    await tester.enterText(find.byType(EditableText), 'a1b2');
    expect(changes.last, '12');
  });

  testWidgets('disabled it drops its glass for a plain fill and takes no '
      'focus', (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _app(GlassSearchField(focusNode: focus, enabled: false)),
    );
    final surface = tester.widget<GlassSurface>(find.byType(GlassSurface));
    expect(surface.role, GlassRole.track);
    expect(surface.glass.tint, SearchFieldTuning.disabledFill);
    await tester.tap(find.byType(GlassSearchField), warnIfMissed: false);
    await tester.settleMotion();
    expect(focus.hasFocus, isFalse);
  });

  testWidgets('it reads as a search field with its label', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        const GlassSearchField(
          placeholder: 'Find a song',
          semanticLabel: 'Songs',
        ),
      ),
    );
    expect(find.text('Find a song'), findsOneWidget);
    expect(find.bySemanticsLabel('Songs'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the theme styles the text and the placeholder follows the '
      'focus', (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _app(
        GlassSearchField(focusNode: focus),
        theme: const GlassThemeData(
          styles: [
            GlassSearchFieldStyle(
              foregroundColor: WidgetStatePropertyAll(Color(0xFF123456)),
            ),
          ],
        ),
      ),
    );
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.style.color, isSameColorAs(const Color(0xFF123456)));
    Color placeholder() => tester
        .widget<DefaultTextStyle>(
          find
              .ancestor(
                of: find.text('Search'),
                matching: find.byType(DefaultTextStyle),
              )
              .first,
        )
        .style
        .color!;
    expect(placeholder(), isSameColorAs(const Color(0x69000000)));
    focus.requestFocus();
    await tester.pump();
    await tester.pump();
    expect(placeholder(), isSameColorAs(const Color(0x993C3C43)));
  });

  testWidgets('a raw field draws its text at the scale its look gives', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        RawGlassSearchField(
          builder: (context, details) => details.text(
            style: const TextStyle(fontSize: 17),
            cursorColor: const Color(0xFF0000FF),
            backgroundCursorColor: const Color(0xFF808080),
            scale: GlassTextScale.fixed(context),
          ),
        ),
        textScaler: const TextScaler.linear(2),
      ),
    );
    double drawn() => tester.allRenderObjects
        .whereType<RenderEditable>()
        .single
        .textScaler
        .scale(17);
    expect(drawn(), 17);

    await tester.pumpWidget(
      _app(
        const GlassSearchField(),
        textScaler: const TextScaler.linear(2),
      ),
    );
    expect(drawn(), 17 * SearchFieldTuning.maxTextScale);
  });

  testWidgets('a raw field types through its look and clears on request', (
    tester,
  ) async {
    final changes = <String>[];
    final states = <Set<WidgetState>>[];
    late GlassSearchFieldDetails seen;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _app(
        RawGlassSearchField(
          focusNode: focus,
          onChanged: changes.add,
          builder: (context, details) {
            seen = details;
            states.add(details.states);
            return details.text(
              style: const TextStyle(fontSize: 17),
              cursorColor: const Color(0xFF0000FF),
              backgroundCursorColor: const Color(0xFF808080),
              scale: GlassTextScale.of(context),
            );
          },
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(RawGlassSearchField)).height,
      RawGlassSearchField.height,
    );
    focus.requestFocus();
    await tester.pump();
    await tester.pump();
    expect(states.last, contains(WidgetState.focused));
    await tester.enterText(find.byType(EditableText), 'glass');
    await tester.pump();
    expect(seen.controller.text, 'glass');
    seen.clear!();
    await tester.pump();
    expect(changes, ['glass', '']);
    expect(seen.controller.text, isEmpty);
  });

  testWidgets("styleFrom's disabled fill replaces a disabled field's glass "
      'and its tint tints the enabled one', (tester) async {
    const tint = Color(0x330000FF);
    const plain = Color(0xFF00FF00);
    final style = GlassSearchField.styleFrom(
      backgroundColor: tint,
      disabledBackgroundColor: plain,
    );
    for (final (enabled, role, fill) in [
      (true, null, tint),
      (false, GlassRole.track, plain),
    ]) {
      await tester.pumpWidget(
        _app(
          GlassSearchField(
            key: ValueKey(enabled),
            enabled: enabled,
            style: style,
          ),
        ),
      );
      final surface = tester.widget<GlassSurface>(find.byType(GlassSurface));
      expect(surface.glass.tint, fill, reason: '$enabled');
      if (role != null) expect(surface.role, role);
    }
  });

  testWidgets('a string placeholder draws in the style placeholder color and '
      'text style, and leaves with the first character', (tester) async {
    const ink = Color(0xFF123456);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassSearchField(
          controller: controller,
          placeholder: 'Find a song',
          style: GlassSearchField.styleFrom(
            placeholderColor: ink,
            textStyle: const TextStyle(fontStyle: FontStyle.italic),
          ),
        ),
      ),
    );
    final style = tester
        .widget<DefaultTextStyle>(
          find
              .ancestor(
                of: find.text('Find a song'),
                matching: find.byType(DefaultTextStyle),
              )
              .first,
        )
        .style;
    expect(style.color, isSameColorAs(ink));
    expect(style.fontStyle, FontStyle.italic);
    controller.text = 'a';
    await tester.pump();
    expect(find.text('Find a song'), findsNothing);
  });
}
