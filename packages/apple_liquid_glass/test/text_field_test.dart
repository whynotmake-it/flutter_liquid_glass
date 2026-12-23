import 'dart:ui' show ColorSpace;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/raw/selection_handles.dart';
import 'package:apple_liquid_glass/src/surfaces/highlight.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'presentations/support.dart' show focusedLabel;

const _field = Key('field');

// The tests below measure the rounded rect field unless they name a border.
Widget _app(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  GlassTextFieldBorderStyle border = GlassTextFieldBorderStyle.roundedRect,
}) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => Directionality(
    textDirection: direction,
    child: GlassTestScope(
      theme: GlassThemeData(styles: [GlassTextFieldStyle(borderStyle: border)]),
      child: child!,
    ),
  ),
  home: Center(
    child: SizedBox(
      width: 300,
      child: KeyedSubtree(key: _field, child: child),
    ),
  ),
);

Rect _text(WidgetTester tester) => tester.getRect(find.byType(EditableText));

Rect _box(WidgetTester tester) =>
    tester.getRect(find.byType(DecoratedBox).first);

void main() {
  testWidgets('each border style is as tall as iOS draws it with its text as '
      'far inside, and a field has no border by default', (tester) async {
    for (final (border, height, inset) in [
      (GlassTextFieldBorderStyle.none, 22.0, 0.0),
      (GlassTextFieldBorderStyle.line, 30.0, 2.0),
      (GlassTextFieldBorderStyle.bezel, 32.0, 7.0),
      (GlassTextFieldBorderStyle.roundedRect, 34.0, 7.0),
      (GlassTextFieldBorderStyle.filled, 48.0, 15.0),
    ]) {
      await tester.pumpWidget(
        _app(
          GlassTextField(key: ValueKey(border), placeholder: 'Name'),
          border: border,
        ),
      );
      await tester.pumpAndSettle();
      final field = tester.getRect(find.byKey(_field));
      expect(field.height, height, reason: '$border');
      expect(_text(tester).left - field.left, inset, reason: '$border');
    }
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => const Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            child: Center(
              child: SizedBox(
                width: 300,
                child: GlassTextField(key: _field, placeholder: 'Name'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(_field)).height, 22);
  });

  testWidgets('a line field draws its line in the label color and a bezel '
      'field its two gray lines, neither filled', (tester) async {
    await tester.pumpWidget(
      _app(
        const GlassTextField(placeholder: 'Name'),
        border: GlassTextFieldBorderStyle.line,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find
          .descendant(
            of: find.byKey(_field),
            matching: find.byType(DecoratedBox),
          )
          .first,
      paints..rect(color: const Color(0xFF000000), style: PaintingStyle.stroke),
    );
    await tester.pumpWidget(
      _app(
        const GlassTextField(placeholder: 'Name'),
        border: GlassTextFieldBorderStyle.bezel,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find
          .descendant(
            of: find.byKey(_field),
            matching: find.byType(CustomPaint),
          )
          .first,
      paints
        ..rect(color: const Color(0xFF808080))
        ..rect(color: const Color(0xFFAAAAAA)),
    );
  });

  testWidgets('at large text sizes the field is its line and 9.67 tall: '
      '57.67 at AX3, 34 at the default size', (tester) async {
    Future<double> heightAt(double body) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(body / 17)),
          child: _app(const GlassTextField()),
        ),
      );
      return _box(tester).height;
    }

    expect(await heightAt(17), closeTo(34, 0.01));
    expect(await heightAt(40), closeTo(57.67, 0.01));
    expect(await heightAt(19), closeTo(34, 0.01));
    expect(await heightAt(23), closeTo(27.67 + 9.67, 0.01));
  });

  testWidgets('the selection is (0, 84, 166) at 0.2 with the default tint, '
      'and a cursor color the app sets at 0.2', (tester) async {
    Color selection() =>
        tester.widget<EditableText>(find.byType(EditableText)).selectionColor!;
    await tester.pumpWidget(_app(const GlassTextField()));
    expect(selection().toARGB32(), 0x330054A6);
    await tester.pumpWidget(
      _app(
        const GlassTextField(
          style: GlassTextFieldStyle(
            cursorColor: WidgetStatePropertyAll(Color(0xFFFF383C)),
          ),
        ),
      ),
    );
    expect(selection().toARGB32(), 0x33FF383C);
  });

  testWidgets('in dark the caret keeps its color and the selection is '
      'stronger, 0.35; a search field selects as a text field', (
    tester,
  ) async {
    EditableText editable() =>
        tester.widget<EditableText>(find.byType(EditableText));
    Widget dark(Widget field) => GlassTestScope(
      traits: const GlassTraitsOverrideData(brightness: Brightness.dark),
      child: field,
    );
    await tester.pumpWidget(_app(dark(const GlassTextField())));
    expect(editable().cursorColor.toARGB32(), 0xFF426BF2);
    expect(editable().selectionColor!.toARGB32(), 0x590054A6);
    await tester.pumpWidget(
      _app(
        dark(
          const GlassTextField(
            style: GlassTextFieldStyle(
              cursorColor: WidgetStatePropertyAll(Color(0xFFFF383C)),
            ),
          ),
        ),
      ),
    );
    expect(editable().selectionColor!.toARGB32(), 0x59FF383C);
    await tester.pumpWidget(_app(const GlassSearchField()));
    expect(editable().selectionColor!.toARGB32(), 0x330054A6);
  });

  testWidgets('under Increase Contrast the caret and the selection take the '
      "tint's own variant", (tester) async {
    EditableText editable() =>
        tester.widget<EditableText>(find.byType(EditableText));
    Widget contrast(Widget field, {required Brightness brightness}) =>
        MediaQuery(
          data: const MediaQueryData(highContrast: true),
          child: GlassTestScope(
            traits: GlassTraitsOverrideData(brightness: brightness),
            child: field,
          ),
        );
    await tester.pumpWidget(
      _app(contrast(const GlassTextField(), brightness: Brightness.light)),
    );
    expect(editable().cursorColor.toARGB32(), 0xFF1E6EF4);
    expect(editable().selectionColor!.toARGB32(), 0x331E6EF4);
    await tester.pumpWidget(
      _app(contrast(const GlassTextField(), brightness: Brightness.dark)),
    );
    // The scope animates the theme's change of brightness.
    await tester.settleMotion();
    expect(editable().cursorColor.toARGB32(), 0xFF5CB8FF);
    expect(editable().selectionColor!.toARGB32(), 0x595CB8FF);
  });

  testWidgets('with the default system tint the caret is (66, 107, 242), '
      'the grabbers (20, 111, 225) and the highlight (0, 84, 166) at 0.2 in '
      "light and 0.35 in dark; any other tint, the theme's or the system "
      "blue's Increase Contrast form, is all three, the highlight at 0.2 and "
      '0.35, in a text field, a text view and a search field (text field '
      'passport, caret colours)', (tester) async {
    Future<(int, int, int)> colors(
      Widget field, {
      Brightness brightness = Brightness.light,
      Color? tint,
      bool contrast = false,
    }) async {
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFF000000),
          pageRouteBuilder: <T>(settings, builder) =>
              GlassPageRoute<T>(builder: builder, settings: settings),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(highContrast: contrast),
            child: GlassTestScope(
              theme: GlassThemeData(
                primaryColor: tint,
              ),
              traits: GlassTraitsOverrideData(brightness: brightness),
              child: child!,
            ),
          ),
          home: Center(
            child: SizedBox(width: 300, height: 200, child: field),
          ),
        ),
      );
      await tester.settleMotion();
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      final handles = editable.selectionControls! as LollipopControls;
      return (
        editable.cursorColor.toARGB32(),
        handles.color.toARGB32(),
        editable.selectionColor!.toARGB32(),
      );
    }

    for (final field in [
      const GlassTextField(),
      const GlassTextView(),
      const GlassSearchField(),
      RawGlassTextField(
        builder: (context, details) => details.text(
          style: const TextStyle(fontSize: 17),
          cursorColor: GlassTheme.caretColorOf(context),
          scale: GlassTextScale.of(context),
        ),
      ),
    ]) {
      final name = '${field.runtimeType}';
      expect(
        await colors(field),
        (0xFF426BF2, 0xFF146FE1, 0x330054A6),
        reason: name,
      );
      expect(
        await colors(field, brightness: Brightness.dark),
        (0xFF426BF2, 0xFF146FE1, 0x590054A6),
        reason: name,
      );
      expect(
        await colors(field, tint: GlassColors.systemRed),
        (0xFFFF383C, 0xFFFF383C, 0x33FF383C),
        reason: name,
      );
      expect(
        await colors(field, contrast: true),
        (0xFF1E6EF4, 0xFF1E6EF4, 0x331E6EF4),
        reason: name,
      );
      expect(
        await colors(field, brightness: Brightness.dark, contrast: true),
        (0xFF5CB8FF, 0xFF5CB8FF, 0x595CB8FF),
        reason: name,
      );
    }
  });

  testWidgets('the caret takes a Display P3 accent as it is, and the default '
      'caret holds through every frame of a switch to dark', (tester) async {
    const p3 = Color.from(
      alpha: 1,
      red: 1,
      green: 0.2,
      blue: 0.1,
      colorSpace: ColorSpace.displayP3,
    );
    Widget app(Brightness brightness, {Color? tint}) => WidgetsApp(
      color: const Color(0xFF000000),
      pageRouteBuilder: <T>(settings, builder) =>
          GlassPageRoute<T>(builder: builder, settings: settings),
      builder: (context, child) => GlassTestScope(
        theme: GlassThemeData(
          primaryColor: tint,
        ),
        traits: GlassTraitsOverrideData(brightness: brightness),
        child: child!,
      ),
      home: const Center(child: SizedBox(width: 300, child: GlassTextField())),
    );
    Color cursor() =>
        tester.widget<EditableText>(find.byType(EditableText)).cursorColor;
    await tester.pumpWidget(app(Brightness.light, tint: p3));
    expect(cursor(), p3);
    await tester.pumpWidget(app(Brightness.light));
    await tester.settleMotion();
    expect(cursor().toARGB32(), 0xFF426BF2);
    await tester.pumpWidget(app(Brightness.dark));
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
      expect(cursor().toARGB32(), 0xFF426BF2);
    }
  });

  testWidgets('a field of one line is 34 tall with its text 7 inside its '
      'edges, and its placeholder shows while it is empty', (tester) async {
    final changes = <String>[];
    await tester.pumpWidget(
      _app(GlassTextField(placeholder: 'Name', onChanged: changes.add)),
    );
    final box = _box(tester);
    expect(box.height, 34);
    expect(_text(tester).left, box.left + 7);
    expect(_text(tester).right, box.right - 7);
    expect(_text(tester).center.dy, box.center.dy);
    expect(find.text('Name'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Ann');
    await tester.pump();
    expect(changes, ['Ann']);
    expect(tester.widget<Visibility>(find.byType(Visibility)).visible, false);
  });

  testWidgets('a clear button shows over text, 19.67 across, 5.33 from the '
      'trailing edge and 9.67 after the text; a tap clears the text and '
      'tells onChanged', (tester) async {
    final changes = <String>[];
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassTextField(
          controller: controller,
          clearButtonMode: GlassClearButtonMode.always,
          onChanged: changes.add,
        ),
      ),
    );
    final button = find.byWidgetPredicate(
      (widget) =>
          widget is SizedBox && widget.width == 19.67 && widget.height == 19.67,
    );
    expect(button, findsNothing);
    expect(_text(tester).right, _box(tester).right - 7);
    controller.text = 'Ann';
    await tester.pump();
    final box = _box(tester);
    final rect = tester.getRect(button);
    expect(rect.right, moreOrLessEquals(box.right - 5.33));
    expect(rect.center.dy, box.center.dy);
    expect(_text(tester).right, moreOrLessEquals(rect.left - 9.67));
    expect(find.bySemanticsLabel('Clear text'), findsOneWidget);
    await tester.tapAt(rect.center);
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(changes, ['']);
    expect(button, findsNothing);
  });

  testWidgets('a clear button while editing shows only with the focus, and '
      'a disabled field shows none', (tester) async {
    final controller = TextEditingController(text: 'Ann');
    addTearDown(controller.dispose);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final clear = find.bySemanticsLabel('Clear text');
    await tester.pumpWidget(
      _app(
        GlassTextField(
          controller: controller,
          focusNode: focus,
          clearButtonMode: GlassClearButtonMode.whileEditing,
        ),
      ),
    );
    expect(clear, findsNothing);
    focus.requestFocus();
    await tester.pump();
    expect(clear, findsOneWidget);
    await tester.pumpWidget(
      _app(
        GlassTextField(
          controller: controller,
          enabled: false,
          clearButtonMode: GlassClearButtonMode.always,
        ),
      ),
    );
    expect(clear, findsNothing);
  });

  testWidgets('the clear button is a disc of black at a fifth with the cross '
      'cut out, white at a fifth in dark', (tester) async {
    const screen = Key('screen');
    final controller = TextEditingController(text: 'Ann');
    addTearDown(controller.dispose);
    Future<List<int>> pixel(Offset at) async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(screen),
      );
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData();
        final width = image.width;
        image.dispose();
        final i = (at.dy.floor() * width + at.dx.floor()) * 4;
        return data!.buffer.asUint8List().sublist(i, i + 3);
      });
      return bytes!;
    }

    for (final (brightness, disc, cross) in [
      (Brightness.light, 204, 255),
      (Brightness.dark, 51, 0),
    ]) {
      await tester.pumpWidget(
        RepaintBoundary(
          key: screen,
          child: _app(
            GlassTestScope(
              traits: GlassTraitsOverrideData(brightness: brightness),
              child: GlassTextField(
                controller: controller,
                clearButtonMode: GlassClearButtonMode.always,
              ),
            ),
          ),
        ),
      );
      await tester.settleMotion();
      final rect = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SizedBox &&
              widget.width == 19.67 &&
              widget.height == 19.67,
        ),
      );
      final ring = rect.center + const Offset(0, -6.5);
      expect(await pixel(ring), [disc, disc, disc], reason: '$brightness');
      expect(await pixel(rect.center), [cross, cross, cross]);
    }
  });

  testWidgets('a tap on the field away from its text focuses it', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(_app(GlassTextField(focusNode: focus)));
    await tester.tapAt(_box(tester).centerLeft + const Offset(2, 0));
    await tester.pump();
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('side views stand flush on the edges, the text 7 after the '
      'leading one and up to the trailing one, mirrored right to left', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        _app(
          const GlassTextField(
            prefix: SizedBox(key: Key('prefix'), width: 24, height: 24),
            suffix: SizedBox(key: Key('suffix'), width: 24, height: 24),
          ),
          direction: direction,
        ),
      );
      final box = _box(tester);
      final prefix = tester.getRect(find.byKey(const Key('prefix')));
      final suffix = tester.getRect(find.byKey(const Key('suffix')));
      final text = _text(tester);
      expect(prefix.center.dy, box.center.dy);
      if (direction == TextDirection.ltr) {
        expect(prefix.left, box.left);
        expect(suffix.right, box.right);
        expect(text.left, prefix.right + 7);
        expect(text.right, suffix.left);
      } else {
        expect(prefix.right, box.right);
        expect(suffix.left, box.left);
        expect(text.right, prefix.left - 7);
        expect(text.left, suffix.right);
      }
    }
  });

  testWidgets('obscured text shows as dots on one line', (tester) async {
    await tester.pumpWidget(_app(const GlassTextField(obscureText: true)));
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.obscureText, isTrue);
    expect(editable.maxLines, 1);
  });

  testWidgets('a field of three lines grows by its lines and takes the '
      'multiline keyboard', (tester) async {
    await tester.pumpWidget(
      _app(const GlassTextField(minLines: 3, maxLines: 5)),
    );
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.keyboardType, TextInputType.multiline);
    final box = _box(tester);
    final text = _text(tester);
    expect(text.top, box.top + 6);
    expect(text.bottom, box.bottom - 6);
    expect(box.height, greaterThan(3 * 20));
  });

  testWidgets('an error stands 6 under the field and says error', (
    tester,
  ) async {
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    await tester.pumpWidget(
      _app(
        GlassTextField(
          errorText: 'Enter an email',
          statesController: states,
        ),
      ),
    );
    final box = _box(tester);
    final error = tester.getRect(find.text('Enter an email'));
    expect(error.top, box.bottom + 6);
    expect(error.left, box.left + 7);
    expect(states.value, contains(WidgetState.error));
    await tester.pumpWidget(_app(GlassTextField(statesController: states)));
    expect(find.text('Enter an email'), findsNothing);
    expect(states.value, isNot(contains(WidgetState.error)));
  });

  testWidgets('a label stands 6 above the field and names it, a helper 6 '
      "under it, and an error takes the helper's place", (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        const GlassTextField(
          labelText: 'Email',
          helperText: 'We never share it',
        ),
      ),
    );
    final box = tester.getRect(
      find
          .descendant(
            of: find.byType(GlassTextField),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final label = tester.getRect(find.text('Email'));
    final helper = tester.getRect(find.text('We never share it'));
    expect(label.bottom, box.top - 6);
    expect(label.left, box.left + 7);
    expect(helper.top, box.bottom + 6);
    expect(
      find.semantics.byPredicate(
        (node) =>
            node.label == 'Email\nWe never share it' &&
            node.flagsCollection.isTextField,
      ),
      findsOne,
      reason: 'the label names the field, the helper is read after it',
    );

    await tester.pumpWidget(
      _app(
        const GlassTextField(
          labelText: 'Email',
          helperText: 'We never share it',
          errorText: 'Enter an email',
        ),
      ),
    );
    expect(find.text('We never share it'), findsNothing);
    expect(find.text('Enter an email'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a field takes no more than its maxLength, and a read-only one '
      'keeps its text but takes the focus', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(GlassTextField(controller: controller, maxLength: 3)),
    );
    await tester.enterText(find.byType(EditableText), 'Annabel');
    expect(controller.text, 'Ann');

    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _app(
        GlassTextField(
          controller: controller,
          focusNode: focus,
          readOnly: true,
        ),
      ),
    );
    await tester.tap(find.byKey(_field));
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).readOnly,
      isTrue,
    );
  });

  testWidgets('the text and the placeholder align by textAlign, and the '
      "keyboard's action and a tap outside reach the app", (tester) async {
    var completed = 0;
    var outside = 0;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _app(
        GlassTextField(
          focusNode: focus,
          placeholder: 'Name',
          textAlign: TextAlign.center,
          onEditingComplete: () => completed++,
          onTapOutside: (_) => outside++,
        ),
      ),
    );
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).textAlign,
      TextAlign.center,
    );
    expect(
      tester.getCenter(find.text('Name')).dx,
      moreOrLessEquals(_box(tester).center.dx, epsilon: 1),
    );
    await tester.tap(find.byKey(_field));
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(completed, 1);
    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
    expect(outside, 1);
  });

  testWidgets(
    "a double tap on a word shows UIKit's two lollipop handles "
    'on a touch screen, none to a pointer',
    (tester) async {
      final lollipops = find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint &&
            '${widget.painter.runtimeType}' == '_Lollipop',
      );
      final controller = TextEditingController(text: 'Hello world');
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(GlassTextField(controller: controller)));
      final word =
          tester.getTopLeft(find.byType(EditableText)) + const Offset(15, 11);
      await tester.tapAt(word);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(word);
      await tester.pumpAndSettle();
      expect(
        controller.selection,
        const TextSelection(baseOffset: 0, extentOffset: 5),
      );
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        expect(lollipops, findsNothing);
        return;
      }
      expect(lollipops, findsNWidgets(2));
      final line = tester.getSize(find.byType(EditableText)).height;
      for (final handle in lollipops.evaluate()) {
        final size = (handle.renderObject! as RenderBox).size;
        expect(size, Size(16.5, line + 13.5));
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets(
    'on an unfocused field a tap focuses it, the caret at the end of the '
    'touched word on iOS and at the touch on Android, and a long press '
    'focuses it too, the caret under the finger on iOS and the word '
    'selected on Android',
    (tester) async {
      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final controller = TextEditingController(text: 'Hello world from glass');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(GlassTextField(controller: controller, focusNode: focus)),
      );
      final text = tester
          .state<EditableTextState>(find.byType(EditableText))
          .renderEditable;
      Offset at(int offset) => text.localToGlobal(
        text.getLocalRectForCaret(TextPosition(offset: offset)).center,
      );
      final inWorld = Offset.lerp(at(8), at(9), 0.1)!;
      final touched = text.getPositionForPoint(inWorld).offset;

      await tester.tapAt(inWorld);
      await tester.pump(const Duration(milliseconds: 500));
      expect(focus.hasFocus, isTrue);
      expect(
        controller.selection,
        TextSelection.collapsed(
          offset: ios ? 11 : touched,
          affinity: ios ? TextAffinity.upstream : TextAffinity.downstream,
        ),
      );

      focus.unfocus();
      await tester.pump(const Duration(milliseconds: 500));
      final press = await tester.startGesture(inWorld);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await press.up();
      await tester.pump(const Duration(milliseconds: 500));
      expect(focus.hasFocus, isTrue);
      expect(
        controller.selection,
        ios
            ? TextSelection.collapsed(offset: touched)
            : const TextSelection(baseOffset: 6, extentOffset: 11),
      );
      await tester.pumpAndSettle();
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets("a disabled field's text is read only", (tester) async {
    await tester.pumpWidget(_app(const GlassTextField(enabled: false)));
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).readOnly,
      isTrue,
    );
  });

  testWidgets("Tab stops at the app's own focus node", (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(_app(GlassTextField(focusNode: focus)));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(focus.hasPrimaryFocus, isTrue);
  });

  testWidgets('screen readers read the label, then the placeholder', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(const GlassTextField(semanticLabel: 'Email', placeholder: 'Ann')),
    );
    expect(
      find.semantics.byPredicate(
        (node) =>
            node.label == 'Email' &&
            node.hint == 'Ann' &&
            node.flagsCollection.isTextField,
      ),
      findsOne,
    );
    semantics.dispose();
  });

  testWidgets("a filled field is an alert field's capsule: the tertiary "
      'system fill, corners of half its height, no line', (tester) async {
    await tester.pumpWidget(
      _app(
        const GlassTextField(placeholder: 'Name'),
        border: GlassTextFieldBorderStyle.filled,
      ),
    );
    await tester.pumpAndSettle();
    final fill = GlassColors.tertiarySystemFill.color;
    expect(
      find.byType(DecoratedBox).first,
      paints..rrect(
        rrect: RRect.fromRectAndRadius(
          Offset.zero & const Size(300, 48),
          const Radius.circular(24),
        ),
        color: fill,
      ),
    );
    expect(GlassTextFieldBorderStyle.filled.cornerRadius, 24);
  });

  testWidgets('onTap hears the first tap of a series on the text and on its '
      'inset, focused or not, and no long press', (tester) async {
    var taps = 0;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final controller = TextEditingController(text: 'Ann');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassTextField(
          controller: controller,
          focusNode: focus,
          onTap: () => taps++,
        ),
      ),
    );
    final text = _text(tester).center;
    final inset = _box(tester).centerLeft + const Offset(2, 0);
    Future<void> rest() => tester.pump(const Duration(milliseconds: 500));
    await tester.tapAt(inset);
    await rest();
    expect((taps, focus.hasFocus), (1, true));
    await tester.tapAt(text);
    await rest();
    expect(taps, 2);
    await tester.tapAt(inset);
    await rest();
    expect(taps, 3);
    await tester.tapAt(text);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(text);
    await rest();
    expect(taps, 4);
    focus.unfocus();
    await tester.pump();
    await tester.tapAt(text);
    await rest();
    expect((taps, focus.hasFocus), (5, true));
    await tester.longPressAt(text);
    await rest();
    expect(taps, 5);
  });

  testWidgets('onTap does not hear a press its clear button or a side '
      'button takes', (tester) async {
    var taps = 0;
    var shown = 0;
    final controller = TextEditingController(text: 'Ann');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassTextField(
          controller: controller,
          clearButtonMode: GlassClearButtonMode.always,
          suffix: GlassButton.plain(
            onPressed: () => shown++,
            child: const Text('Show'),
          ),
          onTap: () => taps++,
        ),
      ),
    );
    Future<void> rest() => tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Show'));
    await rest();
    expect((shown, taps), (1, 0));
    await tester.tap(find.byType(GlassClearButton));
    await rest();
    expect((controller.text, taps), ('', 0));
  });

  testWidgets('a passed scroll controller scrolls a field of three lines and '
      'outlives it', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final controller = TextEditingController(
      text: [for (var i = 0; i < 12; i++) 'line $i'].join('\n'),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassTextField(
          controller: controller,
          maxLines: 3,
          scrollController: scroll,
        ),
      ),
    );
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    expect(find.text('line 0', findRichText: true), findsNothing);
    await tester.pumpWidget(_app(const SizedBox()));
    expect(scroll.hasClients, isFalse);
    expect(() => scroll.addListener(() {}), returnsNormally);
  });

  testWidgets('a field that expands fills the height its parent gives, with '
      'or without a label', (tester) async {
    for (final label in [null, 'Notes']) {
      await tester.pumpWidget(
        _app(
          SizedBox(
            key: ValueKey(label),
            height: 200,
            child: GlassTextField(
              labelText: label,
              maxLines: null,
              expands: true,
            ),
          ),
        ),
      );
      final box = _box(tester);
      final inset = GlassTextFieldBorderStyle.roundedRect.lineInset;
      expect(
        box.bottom,
        tester.getRect(find.byType(GlassTextField)).bottom,
        reason: label,
      );
      expect(_text(tester).bottom, moreOrLessEquals(box.bottom - inset));
      expect(_text(tester).top, moreOrLessEquals(box.top + inset));
    }
  });

  testWidgets(
    'passed selection controls replace the handles on a touch screen and '
    'bring them to a pointer',
    (tester) async {
      final handles = LollipopControls(const Color(0xFFFF0000));
      await tester.pumpWidget(
        _app(GlassTextField(selectionControls: handles)),
      );
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .selectionControls,
        same(handles),
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets('a dark keyboard over light traits leaves the field light', (
    tester,
  ) async {
    Future<(Brightness?, Color?)> pump(Brightness? keyboard) async {
      await tester.pumpWidget(
        _app(
          GlassTestScope(
            traits: const GlassTraitsOverrideData(
              brightness: Brightness.light,
            ),
            child: GlassTextField(
              key: ValueKey(keyboard),
              keyboardAppearance: keyboard,
            ),
          ),
        ),
      );
      final decoration =
          tester
                  .widget<DecoratedBox>(find.byType(DecoratedBox).first)
                  .decoration
              as ShapeDecoration;
      return (
        tester
            .widget<EditableText>(find.byType(EditableText))
            .keyboardAppearance,
        decoration.color,
      );
    }

    final (_, light) = await pump(null);
    expect(await pump(null), (Brightness.light, light));
    expect(await pump(Brightness.dark), (Brightness.dark, light));
  });

  testWidgets("the clear button takes the style's focus color in a ring from "
      'the keyboard, and its hover color washes it', (tester) async {
    const ring = Color(0xFFFF0000);
    const hover = Color(0x8000FF00);
    final controller = TextEditingController(text: 'Ann');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        GlassTextField(
          controller: controller,
          clearButtonMode: GlassClearButtonMode.always,
          style: GlassTextField.styleFrom(focusColor: ring, hoverColor: hover),
        ),
      ),
    );
    final paint = find.descendant(
      of: find.byType(GlassClearButton),
      matching: find.byType(GlassHighlightPaint),
    );
    RenderGlassHighlightPaint highlight() =>
        tester.renderObject<RenderGlassHighlightPaint>(paint);
    String? reached;
    for (var i = 0; i < 4 && reached != 'Clear text'; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      reached = focusedLabel(tester);
    }
    expect(reached, 'Clear text');
    await tester.settleMotion();
    expect(highlight().highlight.focused, isTrue);
    expect(highlight().highlight.look.focusColor, isSameColorAs(ring));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: tester.getCenter(paint));
    await tester.settleMotion();
    expect(highlight().highlight.hovered, closeTo(1, 1e-3));
    expect(highlight().highlight.look.hoverColor, isSameColorAs(hover));
  });

  testWidgets("styleFrom's disabled fill takes a disabled field, and its line "
      'color leaves an error red', (tester) async {
    const fill = Color(0xFF0000FF);
    const disabled = Color(0xFF00FF00);
    final style = GlassTextField.styleFrom(
      backgroundColor: fill,
      disabledBackgroundColor: disabled,
      borderColor: const Color(0xFF888888),
    );
    Future<ShapeDecoration> pump({bool enabled = true, String? error}) async {
      await tester.pumpWidget(
        _app(GlassTextField(enabled: enabled, errorText: error, style: style)),
      );
      return tester
              .widget<DecoratedBox>(find.byType(DecoratedBox).first)
              .decoration
          as ShapeDecoration;
    }

    expect((await pump()).color, fill);
    expect((await pump(enabled: false)).color, disabled);
    final line = (await pump()).shape as RoundedRectangleBorder;
    expect(line.side.color, const Color(0xFF888888));
    final red = (await pump(error: 'Wrong')).shape as RoundedRectangleBorder;
    expect(
      red.side.color,
      isSameColorAs(GlassColors.systemRed.color),
    );
  });
}
